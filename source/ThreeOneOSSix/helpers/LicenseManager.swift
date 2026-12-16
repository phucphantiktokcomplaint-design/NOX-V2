import Combine
import Foundation
import Security
import UIKit

@MainActor
final class LicenseManager: ObservableObject {
    private let endpoint = URL(string: "https://6a1e0052bcc4f20d5ca543e1.mockapi.io/api/v1/key")!
    private let keychain = Keychain(service: "com.phucphan.nox.activation")
    private let keyAccount = "license-key"
    private var activeLicenseKey: String?
    private var checkTask: Task<Void, Never>?
    private var foregroundObserver: NSObjectProtocol?
    private var lastAttemptAt: Date?

    @Published private(set) var expirationDate: Date?
    @Published private(set) var isActive = false
    @Published private(set) var isBusy = false
    @Published private(set) var message: String?
    @Published private(set) var announcement: Announcement?
    @Published private(set) var isUnderMaintenance = false
    @Published var rememberKey = true
    @Published var forceLogout = false

    var hasRememberedKey: Bool {
        !(keychain.string(keyAccount) ?? "").isEmpty
    }

    func rememberedKey() -> String? {
        keychain.string(keyAccount)
    }

    func beginLaunchSession() async {
        guard let savedKey = keychain.string(keyAccount), !savedKey.isEmpty else {
            isActive = false
            message = "Nhập key để xác minh trực tuyến."
            return
        }

        isBusy = true
        message = "Đang xác minh key đã lưu trực tuyến…"
        defer { isBusy = false }
        await verify(key: savedKey, saveKey: false)
    }

    func activate(key: String) {
        let trimmed = key.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, !isBusy else { return }

        if let lastAttemptAt, Date().timeIntervalSince(lastAttemptAt) < 1 {
            message = "Vui lòng chờ một chút rồi thử lại."
            return
        }

        lastAttemptAt = Date()
        isBusy = true
        message = "Đang xác minh key với máy chủ…"
        Task {
            defer { isBusy = false }
            await verify(key: trimmed, saveKey: true)
        }
    }

    func deactivate() {
        stopPeriodicCheck()
        keychain.delete(keyAccount)
        activeLicenseKey = nil
        expirationDate = nil
        announcement = nil
        isUnderMaintenance = false
        isActive = false
        forceLogout = false
        message = "Đã xoá key khỏi thiết bị."
    }

    private func verify(key: String, saveKey: Bool) async {
        do {
            var records = try await fetchRecords()

            if maintenanceIsEnabled(in: records) {
                isUnderMaintenance = true
                isActive = false
                message = "Ứng dụng NOX đang được bảo trì. Hãy đợi chút nhé!"
                return
            }
            isUnderMaintenance = false

            guard let index = records.firstIndex(where: {
                string($0["key"])?.caseInsensitiveCompare(key) == .orderedSame
            }) else {
                reject("key không tồn tại.")
                return
            }

            let record = records[index]
            guard let recordID = string(record["id"]), !recordID.isEmpty else {
                throw LicenseAPIError.invalidResponse("Bản ghi thiếu ID để cập nhật.")
            }

            let status = (string(record["status"]) ?? "").lowercased()
            let revokedAt = string(record["revokedAt"])
            guard status != "revoked", revokedAt == nil || revokedAt?.isEmpty == true else {
                reject("key này đã bị thu hồi. Vui lòng liên hệ hỗ trợ.")
                return
            }

            if let expiry = try expiration(for: record), expiry <= Date() {
                expirationDate = expiry
                reject(" key đã hết hạn.")
                return
            }

            let deviceID = DeviceID.current
            let boundDeviceID = string(record["deviceId"])
            if let boundDeviceID, !boundDeviceID.isEmpty, boundDeviceID != deviceID {
                reject(" key đã được kích hoạt trên thiết bị khác.")
                return
            }

            if boundDeviceID == nil || boundDeviceID?.isEmpty == true {
                message = "Đang kích hoạt key trên thiết bị này…"
                let activatedAt = Date()
                var updatedRecord = record
                updatedRecord["deviceId"] = deviceID
                updatedRecord["activatedAt"] = Self.isoFormatter.string(from: activatedAt)
                updatedRecord["status"] = "active"
                if let duration = number(record["durationSeconds"]), duration > 0 {
                    updatedRecord["expiresAt"] = Self.isoFormatter.string(
                        from: activatedAt.addingTimeInterval(duration)
                    )
                } else {
                    updatedRecord["expiresAt"] = NSNull()
                }
                try await updateRecord(updatedRecord, id: recordID)
                records[index] = updatedRecord
            } else {
                guard boundDeviceID == deviceID else {
                    reject(" key đã được kích hoạt trên thiết bị khác.")
                    return
                }
            }

            let validRecord = records[index]
            if let expiry = try expiration(for: validRecord), expiry <= Date() {
                expirationDate = expiry
                reject("key đã hết hạn.")
                return
            }

            if saveKey {
                if rememberKey {
                    if !keychain.save(key, account: keyAccount) {
                        log("license: keychain could not persist the verified license key")
                        isActive = false
                        message = "key đã được gắn với thiết bị này nhưng không lưu được key. Tắt tùy chọn ghi nhớ rồi xác minh lại."
                        return
                    }
                } else {
                    keychain.delete(keyAccount)
                }
            }
            activeLicenseKey = key
            expirationDate = try expiration(for: validRecord)
            announcement = nil
            isUnderMaintenance = false
            isActive = true
            forceLogout = false
            message = expirationDate.map {
                "Kích hoạt thành công — hết hạn \(Self.displayFormatter.string(from: $0))."
            } ?? "Kích hoạt key thành công."
            startPeriodicCheck()
        } catch {
            isActive = false
            let detail = (error as? LicenseAPIError)?.localizedDescription ?? error.localizedDescription
            message = "Không thể xác minh key trực tuyến: \(detail)"
            log("license: MockAPI verification failed — \(detail)")
        }
    }

    private func reject(_ reason: String) {
        isActive = false
        forceLogout = true
        message = reason
        stopPeriodicCheck()
    }

    private func refreshFromServer() async {
        guard let key = activeLicenseKey else { return }
        await verify(key: key, saveKey: false)
    }

    private func startPeriodicCheck() {
        stopPeriodicCheck()
        checkTask = Task { [weak self] in
            while !Task.isCancelled {
                try? await Task.sleep(nanoseconds: 60_000_000_000)
                guard !Task.isCancelled else { return }
                await self?.refreshFromServer()
            }
        }
        foregroundObserver = NotificationCenter.default.addObserver(
            forName: UIApplication.willEnterForegroundNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor in
                await self?.refreshFromServer()
            }
        }
    }

    private func stopPeriodicCheck() {
        checkTask?.cancel()
        checkTask = nil
        if let foregroundObserver {
            NotificationCenter.default.removeObserver(foregroundObserver)
            self.foregroundObserver = nil
        }
    }

    private func fetchRecords() async throws -> [[String: Any]] {
        var request = URLRequest(url: endpoint)
        request.httpMethod = "GET"
        request.timeoutInterval = 18
        request.cachePolicy = .reloadIgnoringLocalCacheData
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        let (data, response) = try await URLSession.shared.data(for: request)
        try validate(response)

        let json = try JSONSerialization.jsonObject(with: data)
        if let records = json as? [[String: Any]] {
            return records
        }
        if let record = json as? [String: Any] {
            return [record]
        }
        throw LicenseAPIError.invalidResponse("Máy chủ trả về JSON không đúng định dạng.")
    }

    private func updateRecord(_ record: [String: Any], id: String) async throws {
        guard let url = URL(string: endpoint.absoluteString + "/" + id.addingPercentEncoding(
            withAllowedCharacters: .urlPathAllowed
        )!) else {
            throw LicenseAPIError.invalidResponse("ID key không hợp lệ.")
        }
        var request = URLRequest(url: url)
        request.httpMethod = "PUT"
        request.timeoutInterval = 18
        request.cachePolicy = .reloadIgnoringLocalCacheData
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try JSONSerialization.data(withJSONObject: record)
        let (_, response) = try await URLSession.shared.data(for: request)
        try validate(response)
    }

    private func validate(_ response: URLResponse) throws {
        guard let http = response as? HTTPURLResponse else {
            throw LicenseAPIError.invalidResponse("Không nhận được phản hồi HTTP.")
        }
        guard (200..<300).contains(http.statusCode) else {
            throw LicenseAPIError.httpStatus(http.statusCode)
        }
    }

    private func maintenanceIsEnabled(in records: [[String: Any]]) -> Bool {
        guard let configuration = records.first(where: {
            string($0["key"]) == "NOX_SYSTEM_CONFIG"
        }) else { return false }
        return (configuration["maintenance"] as? Bool) == true
    }

    private func expiration(for record: [String: Any]) throws -> Date? {
        if let rawExpiry = string(record["expiresAt"]), !rawExpiry.isEmpty {
            guard let expiry = Self.parseDate(rawExpiry) else {
                throw LicenseAPIError.invalidResponse("Ngày hết hạn của key không hợp lệ.")
            }
            return expiry
        }
        guard let rawActivation = string(record["activatedAt"]),
              let rawDuration = record["durationSeconds"],
              !(rawDuration is NSNull) else { return nil }
        guard let activatedAt = Self.parseDate(rawActivation) else {
            throw LicenseAPIError.invalidResponse("Ngày kích hoạt của key không hợp lệ.")
        }
        guard let duration = number(rawDuration) else {
            throw LicenseAPIError.invalidResponse("Thời hạn key không hợp lệ.")
        }
        guard duration > 0 else { return nil }
        return activatedAt.addingTimeInterval(duration)
    }

    private func string(_ value: Any?) -> String? {
        guard let value, !(value is NSNull) else { return nil }
        return value as? String
    }

    private func number(_ value: Any?) -> TimeInterval? {
        if let number = value as? NSNumber {
            return number.doubleValue
        }
        if let string = value as? String {
            return TimeInterval(string)
        }
        return nil
    }

    private static let isoFormatter: ISO8601DateFormatter = {
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        return formatter
    }()

    private static let displayFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "vi_VN")
        formatter.dateStyle = .medium
        formatter.timeStyle = .none
        return formatter
    }()

    private static func parseDate(_ value: String) -> Date? {
        let iso = ISO8601DateFormatter()
        if let date = iso.date(from: value) { return date }
        iso.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        if let date = iso.date(from: value) { return date }
        let date = DateFormatter()
        date.locale = Locale(identifier: "en_US_POSIX")
        date.timeZone = TimeZone(secondsFromGMT: 0)
        for format in ["yyyy-MM-dd", "yyyy-MM-dd HH:mm:ss"] {
            date.dateFormat = format
            if let parsed = date.date(from: value) { return parsed }
        }
        return nil
    }
}

private enum LicenseAPIError: LocalizedError {
    case httpStatus(Int)
    case invalidResponse(String)

    var errorDescription: String? {
        switch self {
        case .httpStatus(let code):
            return "Máy chủ trả về HTTP \(code)."
        case .invalidResponse(let message):
            return message
        }
    }
}

struct Announcement: Codable, Identifiable {
    var id: String { date + title }
    let title: String
    let message: String
    let date: String
    let isUrgent: Bool
}

struct Keychain {
    let service: String

    private func base(_ account: String) -> [String: Any] {
        [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account
        ]
    }

    func string(_ account: String) -> String? {
        var query = base(account)
        query[kSecReturnData as String] = true
        query[kSecMatchLimit as String] = kSecMatchLimitOne
        var output: CFTypeRef?
        guard SecItemCopyMatching(query as CFDictionary, &output) == errSecSuccess,
              let data = output as? Data else { return nil }
        return String(data: data, encoding: .utf8)
    }

    @discardableResult
    func save(_ value: String, account: String) -> Bool {
        let data = Data(value.utf8)
        let status = SecItemUpdate(
            base(account) as CFDictionary,
            [kSecValueData as String: data] as CFDictionary
        )
        if status == errSecSuccess {
            return true
        }
        guard status == errSecItemNotFound else { return false }

        var item = base(account)
        item[kSecValueData as String] = data
        item[kSecAttrAccessible as String] = kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly
        return SecItemAdd(item as CFDictionary, nil) == errSecSuccess
    }

    func delete(_ account: String) {
        SecItemDelete(base(account) as CFDictionary)
    }
}

enum DeviceID {
    private static let keychain = Keychain(service: "com.phucphan.nox.device")
    private static let account = "device-id"

    static var current: String {
        if let stored = keychain.string(account) { return stored }
        let id = UIDevice.current.identifierForVendor?.uuidString ?? UUID().uuidString
        keychain.save(id, account: account)
        return id
    }
}

import Foundation
import UIKit
import Combine

@MainActor final class LicenseService: ObservableObject {
    @Published var maintenance = false
    @Published var message: String?
    @Published var verified = false
    @Published var busy = false
    @Published var key = UserDefaults.standard.string(forKey: "NOX_SAVED_KEY") ?? ""
    @Published var remember = UserDefaults.standard.bool(forKey: "NOX_REMEMBER_KEY")
    private let mockURL = URL(string: Bundle.main.object(forInfoDictionaryKey: "NOX_MOCKAPI_URL") as? String ?? "")!
    private let serverBase = (Bundle.main.object(forInfoDictionaryKey: "NOX_LICENSE_SERVER_URL") as? String ?? "")
    private let deviceID: String = {
        if let existing = UserDefaults.standard.string(forKey: "NOX_DEVICE_ID") { return existing }
        let id = UUID().uuidString; UserDefaults.standard.set(id, forKey: "NOX_DEVICE_ID"); return id
    }()
    private var timer: Timer?
    init() { Task { await refreshMaintenance() }; timer = Timer.scheduledTimer(withTimeInterval: 20, repeats: true) { [weak self] _ in Task { await self?.refreshMaintenance() } } }
    deinit { timer?.invalidate() }
    func refreshMaintenance() async {
        var active = false
        do {
            let (data, response) = try await request(mockURL)
            guard (200...299).contains(response.statusCode) else { throw httpError(response.statusCode, data) }
            if let arr = try JSONSerialization.jsonObject(with:data) as? [[String:Any]], let config = arr.first(where: { ($0["key"] as? String) == "NOX_SYSTEM_CONFIG" }) { active = config["maintenance"] as? Bool ?? false }
        } catch { message = "MockAPI status: \(error.localizedDescription)" }
        if let base = URL(string: serverBase), base.host != "YOUR-NETLIFY-SITE.netlify.app" {
            do { let (d,r)=try await request(base.appendingPathComponent("api/v1/status")); guard (200...299).contains(r.statusCode) else { throw httpError(r.statusCode,d) }; if let obj=try JSONSerialization.jsonObject(with:d) as? [String:Any] { active = active || (obj["maintenance"] as? Bool ?? false) } }
            catch { message = "Status endpoint: \(error.localizedDescription)" }
        }
        maintenance = active
        if active { verified = false; message = "The NOX APP is under maintenance. Please wait!" }
    }
    func verify() async {
        guard !maintenance else { message="The NOX APP is under maintenance. Please wait!"; return }
        busy=true; defer { busy=false }
        guard !key.trimmingCharacters(in:.whitespacesAndNewlines).isEmpty else { message="Please enter your License Key."; return }
        do {
            let (data,response)=try await request(mockURL)
            guard (200...299).contains(response.statusCode) else { throw httpError(response.statusCode,data) }
            guard let rows=try JSONSerialization.jsonObject(with:data) as? [[String:Any]], let record=rows.first(where: { ($0["key"] as? String) == key }) else { message="License key not found."; return }
            let status=(record["status"] as? String ?? "").lowercased()
            if status == "revoked" || record["revokedAt"] is String { message="This license has been revoked."; return }
            if let bound=record["deviceId"] as? String, !bound.isEmpty, bound != deviceID { message="This key is linked to another device."; return }
            if let exp=record["expiresAt"] as? String, let date=ISO8601DateFormatter().date(from:exp), date <= Date() { message="This license has expired."; return }
            // Safe-shell performs online read-only verification; activation writes require a trusted backend.
            if status != "active" { message="Key found. Activation must be completed by the trusted license backend."; return }
            verified=true; message="License verified online."
            if remember { UserDefaults.standard.set(key,forKey:"NOX_SAVED_KEY") } else { UserDefaults.standard.removeObject(forKey:"NOX_SAVED_KEY") }
            UserDefaults.standard.set(remember,forKey:"NOX_REMEMBER_KEY")
        } catch { verified=false; message="Verification failed: \(error.localizedDescription)" }
    }
    private func request(_ url:URL) async throws -> (Data,HTTPURLResponse) {
        var req=URLRequest(url:url,timeoutInterval:18); req.httpMethod="GET"; req.setValue("application/json",forHTTPHeaderField:"Accept")
        let (data,response)=try await URLSession.shared.data(for:req)
        guard let http=response as? HTTPURLResponse else { throw URLError(.badServerResponse) }; return (data,http)
    }
    private func httpError(_ code:Int,_ data:Data)->NSError { NSError(domain:"NOX.HTTP",code:code,userInfo:[NSLocalizedDescriptionKey:"HTTP \(code): \(String(data:data,encoding:.utf8) ?? "(empty response)")"] ) }
}

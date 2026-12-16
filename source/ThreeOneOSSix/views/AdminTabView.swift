import SwiftUI

private enum AdminSheet: String, Identifiable {
    case license, activation
    var id: String { rawValue }
}

private extension LicenseManager {
    var daysRemaining: Int? {
        guard let expirationDate else { return nil }
        return max(0, Int(ceil((expirationDate.addingTimeInterval(86_400).timeIntervalSinceNow) / 86_400)))
    }
}

struct AdminTabView: View {
    @EnvironmentObject private var licenseManager: LicenseManager
    @State private var sheet: AdminSheet?
    @State private var showDeactivateAlert = false

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 16) {
                profileCard
                if let announcement = licenseManager.announcement {
                    announcementCard(announcement)
                }
                licenseCard
                controlCard
                Spacer(minLength: 24)
            }
            .padding(.horizontal, 20)
            .padding(.top, 12)
            .padding(.bottom, 20)
            .frame(maxWidth: 540)
            .frame(maxWidth: .infinity)
        }
        .sheet(item: $sheet) { item in
            switch item {
            case .license:
                LicenseInfoView()
                    .environmentObject(licenseManager)
            case .activation:
                LicenseActivationView()
                    .environmentObject(licenseManager)
            }
        }
        .alert("Xoá kích hoạt?", isPresented: $showDeactivateAlert) {
            Button("Huỷ", role: .cancel) {}
            Button("Xoá", role: .destructive) {
                licenseManager.deactivate()
            }
        } message: {
            Text("Bạn sẽ cần xác minh lại license key để vào ứng dụng.")
        }
    }

    private var profileCard: some View {
        HStack(spacing: 15) {
            AppLogo(size: 62)
            VStack(alignment: .leading, spacing: 5) {
                Text("NOX ERIK")
                    .font(.system(size: 19, weight: .black, design: .rounded))
                    .tracking(1.2)
                    .foregroundStyle(Color.primary)
                Text("PHUC PHAN · CONTROL PANEL")
                    .font(.system(size: 9, weight: .bold, design: .rounded))
                    .tracking(0.7)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            Circle()
                .fill(licenseManager.isActive ? Color.green : Color.orange)
                .frame(width: 9, height: 9)
        }
        .padding(18)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 22).stroke(.white.opacity(0.9), lineWidth: 1))
        .shadow(color: AppTheme.accent.opacity(0.06), radius: 16, y: 7)
    }

    private var licenseCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            sectionHeader("LICENSE STATUS", icon: "checkmark.shield.fill")
            HStack(spacing: 12) {
                statusTile(
                    label: "STATUS",
                    value: licenseManager.isActive ? "ACTIVE" : "INACTIVE",
                    tint: licenseManager.isActive ? .green : .orange,
                    icon: licenseManager.isActive ? "checkmark.circle.fill" : "exclamationmark.circle.fill"
                )
                statusTile(
                    label: "VALIDITY",
                    value: licenseManager.daysRemaining.map { "\($0) DAYS" } ?? (licenseManager.isActive ? "UNLIMITED" : "—"),
                    tint: AppTheme.accent,
                    icon: "clock.fill"
                )
            }
            Button {
                sheet = .license
            } label: {
                actionRow("License details", subtitle: "Xem trạng thái xác minh", icon: "info.circle")
            }
            .buttonStyle(.plain)
            Button {
                sheet = .activation
            } label: {
                actionRow("Nhập / đổi license", subtitle: "Xác minh với máy chủ", icon: "key.horizontal")
            }
            .buttonStyle(.plain)
        }
        .padding(17)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 22).stroke(.white.opacity(0.9), lineWidth: 1))
        .shadow(color: AppTheme.accent.opacity(0.06), radius: 16, y: 7)
    }

    private var controlCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            sectionHeader("QUẢN LÝ", icon: "slider.horizontal.3")
            Button {
                showDeactivateAlert = true
            } label: {
                actionRow("Xoá kích hoạt", subtitle: "Gỡ phiên license khỏi thiết bị", icon: "rectangle.portrait.and.arrow.right", tint: .orange)
            }
            .buttonStyle(.plain)
        }
        .padding(17)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 22).stroke(.white.opacity(0.9), lineWidth: 1))
        .shadow(color: AppTheme.accent.opacity(0.06), radius: 16, y: 7)
    }

    private func sectionHeader(_ title: String, icon: String) -> some View {
        Label(title, systemImage: icon)
            .font(.system(size: 11, weight: .bold, design: .rounded))
            .tracking(0.8)
            .foregroundStyle(AppTheme.accent)
    }

    private func statusTile(label: String, value: String, tint: Color, icon: String) -> some View {
        VStack(alignment: .leading, spacing: 9) {
            Image(systemName: icon).foregroundStyle(tint)
            Text(label)
                .font(.system(size: 9, weight: .bold, design: .rounded))
                .tracking(0.8)
                .foregroundStyle(.secondary)
            Text(value)
                .font(.system(size: 13, weight: .bold, design: .rounded))
                .foregroundStyle(Color.primary)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
        }
        .frame(maxWidth: .infinity, minHeight: 82, alignment: .leading)
        .padding(12)
        .background(tint.opacity(0.07), in: RoundedRectangle(cornerRadius: 15))
    }

    private func actionRow(_ title: String, subtitle: String, icon: String, tint: Color = AppTheme.accent) -> some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(tint)
                .frame(width: 38, height: 38)
                .background(tint.opacity(0.09), in: RoundedRectangle(cornerRadius: 12))
            VStack(alignment: .leading, spacing: 3) {
                Text(title).font(.system(size: 13, weight: .semibold)).foregroundStyle(Color.primary)
                Text(subtitle).font(.system(size: 10)).foregroundStyle(.secondary)
            }
            Spacer()
            Image(systemName: "chevron.right").font(.system(size: 11, weight: .bold)).foregroundStyle(.tertiary)
        }
        .padding(10)
        .background(.white.opacity(0.46), in: RoundedRectangle(cornerRadius: 15))
    }

    private func announcementCard(_ announcement: Announcement) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(announcement.title).font(.system(size: 14, weight: .bold))
            Text(announcement.message).font(.system(size: 12)).foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(15)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 18))
    }
}

struct LicenseInfoView: View {
    @EnvironmentObject private var licenseManager: LicenseManager
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List {
                LabeledContent("Trạng thái", value: licenseManager.isActive ? "Đang hoạt động" : "Chưa kích hoạt")
                LabeledContent("Ngày hết hạn", value: licenseManager.expirationDate?.formatted(date: .long, time: .omitted) ?? "Không giới hạn")
                if let message = licenseManager.message {
                    LabeledContent("Xác minh", value: message)
                }
            }
            .navigationTitle("License")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Đóng") { dismiss() }
                }
            }
        }
        .preferredColorScheme(.light)
    }
}

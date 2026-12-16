import SwiftUI
import UIKit

struct MainTabView: View {
    @EnvironmentObject private var licenseManager: LicenseManager
    @State private var selectedTab: MainTab = .home
    @StateObject private var scanCoordinator = ScanCoordinator()

    var body: some View {
        ZStack(alignment: .top) {
            NOXBackgroundView()
            VStack(spacing: 0) {
                appHeader
                Group {
                    switch selectedTab {
                    case .home:
                        HomeTabView()
                    case .patch:
                        PatchTabView()
                    case .admin:
                        AdminTabView()
                    case .info:
                        InfoTabView()
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .environmentObject(scanCoordinator)
                tabBar
            }
            if let announcement = licenseManager.announcement {
                AnnouncementBanner(announcement: announcement)
                    .padding(.top, 62)
                    .zIndex(2)
                    .transition(.move(edge: .top).combined(with: .opacity))
            }
        }
        .preferredColorScheme(.light)
        .animation(.easeInOut(duration: 0.22), value: selectedTab)
        .animation(.easeInOut(duration: 0.25), value: licenseManager.announcement != nil)
    }

    private var appHeader: some View {
        HStack(spacing: 12) {
            if selectedTab != .info {
                AppLogo(size: 42)
            }
            VStack(alignment: .leading, spacing: 2) {
                Text(selectedTab == .info ? "INFO" : "NOX ERIK")
                    .font(.system(size: 17, weight: .black, design: .rounded))
                    .tracking(2.2)
                    .foregroundStyle(Color.primary)
                Text(selectedTab.subtitle)
                    .font(.system(size: 9, weight: .semibold, design: .rounded))
                    .tracking(1.3)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            Circle()
                .fill(licenseManager.isActive ? Color.green : Color.orange)
                .frame(width: 8, height: 8)
                .accessibilityLabel(licenseManager.isActive ? "Online" : "Verifying")
        }
        .padding(.horizontal, 20)
        .padding(.top, 8)
        .padding(.bottom, 12)
    }

    private var tabBar: some View {
        HStack(spacing: 2) {
            ForEach(MainTab.allCases) { tab in
                Button {
                    withAnimation(.spring(response: 0.32, dampingFraction: 0.78)) {
                        selectedTab = tab
                    }
                    UIImpactFeedbackGenerator(style: .light).impactOccurred()
                } label: {
                    VStack(spacing: 5) {
                        Image(systemName: selectedTab == tab ? tab.iconFilled : tab.icon)
                            .font(.system(size: 17, weight: .semibold))
                        Text(tab.title)
                            .font(.system(size: 8, weight: .bold, design: .rounded))
                            .tracking(0.8)
                    }
                    .foregroundStyle(selectedTab == tab ? AppTheme.accent : Color.secondary)
                    .frame(maxWidth: .infinity)
                    .frame(height: 54)
                    .background {
                        if selectedTab == tab {
                            Capsule().fill(AppTheme.accent.opacity(0.10))
                                .padding(.horizontal, 4)
                        }
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(selectedTab == tab ? .isSelected : [])
            }
        }
        .padding(6)
        .background(.regularMaterial, in: Capsule())
        .overlay(Capsule().stroke(.white.opacity(0.9), lineWidth: 1))
        .shadow(color: .black.opacity(0.09), radius: 16, y: 7)
        .padding(.horizontal, 22)
        .padding(.top, 6)
        .padding(.bottom, 8)
    }
}

enum MainTab: String, CaseIterable, Identifiable {
    case home, patch, admin, info

    var id: String { rawValue }

    var title: String {
        switch self {
        case .home: return "HOME"
        case .patch: return "PATCH"
        case .admin: return "ADMIN"
        case .info: return "INFO"
        }
    }

    var subtitle: String {
        switch self {
        case .home: return "HOME"
        case .patch: return "PATCH"
        case .admin: return "DASHBOARD"
        case .info: return "APPLICATION INFORMATION"
        }
    }

    var icon: String {
        switch self {
        case .home: return "house"
        case .patch: return "square.grid.2x2"
        case .admin: return "slider.horizontal.3"
        case .info: return "info.circle"
        }
    }

    var iconFilled: String {
        switch self {
        case .home: return "house.fill"
        case .patch: return "square.grid.2x2.fill"
        case .admin: return "slider.horizontal.3"
        case .info: return "info.circle.fill"
        }
    }
}

private struct InfoTabView: View {
    @StateObject private var musicPlayer = InfoMusicPlayer.shared

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 18) {
                infoCard(icon: "number", title: "PHIÊN BẢN", detail: "2.1/0")
                infoCard(icon: "checkmark.shield", title: "TRẠNG THÁI", detail: "Đã Xác Minh Key Thành Công")
                musicCard
                Text("© \(Calendar.current.component(.year, from: Date()))")
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(.secondary)
                    .padding(.top, 4)
            }
            .padding(.horizontal, 20)
            .padding(.top, 28)
            .padding(.bottom, 24)
            .frame(maxWidth: 520)
            .frame(maxWidth: .infinity)
        }
    }

    private var musicCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 13) {
                Image(systemName: "music.note")
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(AppTheme.accent)
                    .frame(width: 38, height: 38)
                    .background(AppTheme.accent.opacity(0.09), in: RoundedRectangle(cornerRadius: 12))
                VStack(alignment: .leading, spacing: 4) {
                    Text("Bật nhạc")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(Color.primary)
                    Text("Phát nhac.mp4")
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Toggle("Bật nhạc", isOn: Binding(
                    get: { musicPlayer.isPlaying },
                    set: { musicPlayer.setEnabled($0) }
                ))
                .labelsHidden()
                .tint(AppTheme.accent)
            }

            if let message = musicPlayer.message {
                Text(message)
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .accessibilityAddTraits(.updatesFrequently)
            }
        }
        .padding(15)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 18).stroke(.white.opacity(0.9), lineWidth: 1))
    }

    private func infoCard(icon: String, title: String, detail: String) -> some View {
        HStack(spacing: 13) {
            Image(systemName: icon)
                .font(.system(size: 17, weight: .semibold))
                .foregroundStyle(AppTheme.accent)
                .frame(width: 38, height: 38)
                .background(AppTheme.accent.opacity(0.09), in: RoundedRectangle(cornerRadius: 12))
            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.system(size: 10, weight: .bold, design: .rounded))
                    .tracking(0.7)
                    .foregroundStyle(.secondary)
                Text(detail)
                    .font(.system(size: 14, weight: .medium))
                    .foregroundStyle(Color.primary)
            }
            Spacer()
        }
        .padding(15)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 18).stroke(.white.opacity(0.9), lineWidth: 1))
    }
}

struct AnnouncementBanner: View {
    let announcement: Announcement
    @State private var isDismissed = false

    var body: some View {
        if !isDismissed {
            HStack(alignment: .top, spacing: 10) {
                Image(systemName: announcement.isUrgent ? "exclamationmark.triangle.fill" : "bell.badge.fill")
                    .foregroundStyle(announcement.isUrgent ? Color.orange : AppTheme.accent)
                VStack(alignment: .leading, spacing: 4) {
                    Text(announcement.title).font(.system(size: 13, weight: .bold))
                    Text(announcement.message).font(.system(size: 12)).foregroundStyle(.secondary)
                    Text(announcement.date).font(.system(size: 10)).foregroundStyle(.tertiary)
                }
                Spacer(minLength: 4)
                Button {
                    withAnimation { isDismissed = true }
                } label: {
                    Image(systemName: "xmark.circle.fill").foregroundStyle(.tertiary)
                }
                .buttonStyle(.plain)
            }
            .padding(14)
            .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 18).stroke(.white.opacity(0.9), lineWidth: 1))
            .padding(.horizontal, 18)
        }
    }
}

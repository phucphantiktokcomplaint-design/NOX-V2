import SwiftUI
import UIKit

// MARK: - GAME TARGET
enum GameTarget: String, CaseIterable, Identifiable {
    case freeFireTH = "Free Fire TH"
    case freeFireVN = "Free Fire VN"

    var id: String { rawValue }
    var bundleID: String {
        switch self {
        case .freeFireTH: return "com.dts.freefireth"
        case .freeFireVN: return "com.garena.ffvn"
        }
    }
    var schemes: [String] {
        switch self {
        case .freeFireTH: return ["freefireth://"]
        case .freeFireVN: return ["freefirevn://", "freefire://"]
        }
    }
    var accentColor: Color {
        self == .freeFireTH
            ? Color(red: 0.0, green: 0.9, blue: 1.0)
            : Color(red: 1.0, green: 0.2, blue: 0.4)
    }
    var subtitle: String {
        self == .freeFireTH ? "GLOBAL_SEVER // TH" : "VIETNAM_SERVER // VN"
    }
}

// MARK: - PATCH CATEGORY
enum PatchCategory: String, CaseIterable, Identifiable {
    case aimBody = "AimBody"
    case aimLock = "AimLock"
    case aimBot = "AimBot"
    case antiban = "Antiban"
    case nheTam = "Nhẹ Tâm"
    case other = "Khác"

    var id: String { rawValue }
    var displayName: String { rawValue.uppercased() }
    func displayName(for game: GameTarget) -> String {
        guard game == .freeFireTH else { return displayName }
        switch self {
        case .aimBot, .nheTam:
            return "NHẸ TÂM"
        case .other:
            return "SENSI ĐỊNH VỊ"
        default:
            return displayName
        }
    }

    var icon: String {
        switch self {
        case .aimBody: return "figure.walk.motion"
        case .aimLock: return "scope"
        case .aimBot: return "target"
        case .antiban: return "shield.checkerboard"
        case .nheTam: return "battery.100.bolt"
        case .other: return "shippingbox"
        }
    }
    var color: Color {
        switch self {
        case .aimBody: return Color(red: 0.6, green: 0.2, blue: 1.0)
        case .aimLock: return Color(red: 1.0, green: 0.8, blue: 0.0)
        case .aimBot: return Color(red: 1.0, green: 0.35, blue: 0.15)
        case .antiban: return Color(red: 0.2, green: 1.0, blue: 0.4)
        case .nheTam: return Color(red: 0.0, green: 0.9, blue: 1.0)
        case .other: return Color(red: 0.6, green: 0.6, blue: 0.7)
        }
    }
    var detail: String {
        switch self {
        case .aimBody: return "AIMBODY MODULE"
        case .aimLock: return "AIMLOCK MODULE"
        case .aimBot: return "AIMBOT MODULE"
        case .antiban: return "ANTIBAN MODULE"
        case .nheTam: return "NHE TAM MODULE"
        case .other: return "OTHER PATCH FILES"
        }
    }

    func detail(for game: GameTarget) -> String {
        guard game == .freeFireTH else { return detail }
        switch self {
        case .aimBot, .nheTam:
            return "NHẸ TÂM"
        case .other:
            return "NHẸ TÂM + ĐỊNH VỊ MODULE"
        default:
            return detail
        }
    }
}

private enum RobotTheme {
    static let bg = Color.clear
    static let panel = Color.white.opacity(0.84)
    static let border = Color(red: 0.42, green: 0.24, blue: 0.72).opacity(0.13)
    static let neonCyan = Color(red: 0.49, green: 0.20, blue: 0.86)
    static let neonRed = Color(red: 0.84, green: 0.30, blue: 0.35)
    static let neonGreen = Color(red: 0.16, green: 0.58, blue: 0.38)
    static let textSub = Color.secondary
    static func mono(_ size: CGFloat, weight: Font.Weight = .regular) -> Font {
        .system(size: size, weight: weight, design: .monospaced)
    }
}

private enum StatusKind {
    case info, success, warning, error
    var color: Color {
        switch self {
        case .info: return RobotTheme.neonCyan
        case .success: return RobotTheme.neonGreen
        case .warning: return .yellow
        case .error: return RobotTheme.neonRed
        }
    }
    var icon: String {
        switch self {
        case .info: return "info.square.fill"
        case .success: return "checkmark.shield.fill"
        case .warning: return "exclamationmark.shield.fill"
        case .error: return "xmark.shield.fill"
        }
    }
}

private struct StatusMessage {
    let text: String
    let kind: StatusKind
}

// MARK: - PATCH TAB VIEW
struct PatchTabView: View {
    @Environment(\.scenePhase) private var scenePhase
    @StateObject private var patchStore = PatchProjectStore()

    @State private var selectedGame: GameTarget?
    @State private var selectedCategory: PatchCategory?
    @State private var busy = false
    @State private var appliedIDs = Set<UUID>()
    @State private var status = StatusMessage(text: "READY", kind: .info)
    @State private var showFiles = false
    @State private var showLogs = false
    @State private var showDisableAllAlert = false
    @State private var logs = ["PATCH ENGINE READY"]

    private var accent: Color { selectedGame?.accentColor ?? RobotTheme.neonCyan }

    private var gameItems: [PatchLibraryItem] {
        guard let game = selectedGame else { return [] }
        return patchStore.items.filter { item in
            item.project?.allBundleIdentifiers.contains(game.bundleID) == true
        }
    }

    private var visibleItems: [PatchLibraryItem] {
        guard let selected = selectedCategory else { return gameItems }
        return gameItems.filter { category(for: $0) == selected }
    }

    private var activeCount: Int { gameItems.filter { appliedIDs.contains($0.id) }.count }

    var body: some View {
        ZStack {
            RobotTheme.bg.ignoresSafeArea()
            CyberGrid()
            VStack(spacing: 0) {
                topHUD
                    .padding(.horizontal, 16)
                    .padding(.top, 10)
                    .padding(.bottom, 8)

                ScrollViewReader { proxy in
                    ScrollView(showsIndicators: false) {
                        VStack(spacing: 18) {
                            Color.clear.frame(height: 1).id("PATCH_TOP")
                            if selectedGame == nil {
                                gameSelectionModule
                            } else if let game = selectedGame, selectedCategory == nil {
                                categorySelectionModule(for: game)
                            } else if let game = selectedGame, let category = selectedCategory {
                                patchListModule(game: game, category: category)
                            }
                            Spacer().frame(height: 24)
                        }
                        .padding(.horizontal, 16)
                    }
                    .onChange(of: selectedGame) { _ in
                        withAnimation(.snappy) { proxy.scrollTo("PATCH_TOP", anchor: .top) }
                    }
                    .onChange(of: selectedCategory) { _ in
                        withAnimation(.snappy) { proxy.scrollTo("PATCH_TOP", anchor: .top) }
                    }
                }
                bottomActionBar
            }
        }
        .preferredColorScheme(.light)
        .sheet(isPresented: $showLogs) { logsSheet }
        .sheet(isPresented: $showFiles) { filesSheet }
        .alert("KHÔI PHỤC TẤT CẢ PATCH?", isPresented: $showDisableAllAlert) {
            Button("HỦY", role: .cancel) { }
            Button("KHÔI PHỤC", role: .destructive) { restoreAll() }
        } message: {
            Text("Các patch đang áp dụng của game đã chọn sẽ được khôi phục từ bản sao lưu.")
        }
        .onAppear {
            patchStore.reload()
            syncAppliedStates()
        }
        .onChange(of: patchStore.items.count) { _ in syncAppliedStates() }
        .onChange(of: scenePhase) { phase in
            if phase == .active && !busy {
                patchStore.reload()
                syncAppliedStates()
            }
        }
    }

    // MARK: HUD
    private var topHUD: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 8) {
                    AppLogo(size: 28)
                    Text("NOX ERIK")
                        .font(RobotTheme.mono(16, weight: .black))
                        .foregroundStyle(Color.primary)
                }
                if let game = selectedGame {
                    Text(game.subtitle)
                        .font(RobotTheme.mono(10, weight: .bold))
                        .foregroundStyle(RobotTheme.textSub)
                }
            }
            Spacer()
            HStack(spacing: 6) {
                Circle().fill(busy ? .yellow : RobotTheme.neonGreen).frame(width: 8, height: 8)
                Text(busy ? "BUSY" : "READY")
                    .font(RobotTheme.mono(10, weight: .bold))
                    .foregroundStyle(busy ? .yellow : RobotTheme.neonGreen)
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .background(RobotTheme.panel)
            .clipShape(Capsule())
            .overlay(Capsule().stroke(RobotTheme.border, lineWidth: 1))
        }
    }

    // MARK: BOTTOM ACTION BAR
    private var bottomActionBar: some View {
        VStack(spacing: 8) {
            HStack(spacing: 8) {
                Image(systemName: status.kind.icon)
                    .font(.system(size: 12, weight: .bold))
                    .foregroundStyle(status.kind.color)
                Text(status.text)
                    .font(RobotTheme.mono(10, weight: .bold))
                    .foregroundStyle(status.kind.color)
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
                Spacer()
                if activeCount > 0 {
                    Text("\(activeCount) ON")
                        .font(RobotTheme.mono(9, weight: .black))
                        .foregroundStyle(RobotTheme.neonGreen)
                }
            }
            .padding(.horizontal, 12)

            HStack(spacing: 10) {
                if selectedGame == nil {
                    infoPill("Chọn game để bắt đầu", icon: "hand.tap.fill")
                } else if selectedCategory == nil {
                    infoPill("Chọn module bên trên", icon: "square.grid.2x2.fill")
                } else if let game = selectedGame {
                    Button { launchGame(game) } label: {
                        HStack(spacing: 8) {
                            Image(systemName: "play.circle.fill").font(.system(size: 20, weight: .bold))
                            Text("OPEN FREE FIRE").font(RobotTheme.mono(13, weight: .black))
                        }
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .frame(height: 50)
                        .background(accent)
                        .clipShape(CutCornerShape(cut: 10))
                    }
                    .buttonStyle(RobotButtonStyle())
                }

                if activeCount > 0 {
                    Button { showDisableAllAlert = true } label: {
                        Image(systemName: "power")
                            .font(.system(size: 18, weight: .bold))
                            .foregroundStyle(RobotTheme.neonRed)
                            .frame(width: 50, height: 50)
                            .background(RobotTheme.neonRed.opacity(0.15))
                            .clipShape(CutCornerShape(cut: 10))
                            .overlay(CutCornerShape(cut: 10).stroke(RobotTheme.neonRed, lineWidth: 1))
                    }
                    .buttonStyle(RobotButtonStyle())
                }
            }
            .padding(.horizontal, 12)

            HStack(spacing: 10) {
                toolButton("FILES", icon: "folder", color: RobotTheme.neonCyan) { showFiles = true }
                toolButton("LOGS", icon: "bell", color: .yellow) { showLogs = true }
            }
            .padding(.horizontal, 12)
            .padding(.bottom, 8)
        }
        .padding(.top, 8)
        .background(RobotTheme.bg.overlay(alignment: .top) {
            Rectangle().fill(RobotTheme.border).frame(height: 1)
        })
    }

    private func infoPill(_ title: String, icon: String) -> some View {
        HStack(spacing: 8) {
            Image(systemName: icon)
            Text(title).font(RobotTheme.mono(12, weight: .bold))
        }
        .foregroundStyle(RobotTheme.textSub)
        .frame(maxWidth: .infinity)
        .frame(height: 50)
        .background(RobotTheme.panel)
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).stroke(RobotTheme.border, lineWidth: 1))
        .shadow(color: .black.opacity(0.045), radius: 14, y: 6)
    }

    private func toolButton(_ title: String, icon: String, color: Color, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 6) {
                Image(systemName: icon).foregroundStyle(color)
                Text(title).font(RobotTheme.mono(10, weight: .bold)).foregroundStyle(Color.primary)
            }
            .frame(maxWidth: .infinity)
            .frame(height: 40)
            .background(RobotTheme.panel)
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).stroke(color.opacity(0.24), lineWidth: 1))
            .shadow(color: .black.opacity(0.035), radius: 10, y: 4)
        }
        .buttonStyle(RobotButtonStyle())
    }

    // MARK: GAME SELECTION
    private var gameSelectionModule: some View {
        VStack(alignment: .leading, spacing: 14) {
            moduleHeader("CHỌN GAME", icon: "target")
            ForEach(GameTarget.allCases) { game in
                Button {
                    withAnimation(.snappy) {
                        selectedGame = game
                        selectedCategory = nil
                    }
                    haptic(.success)
                } label: {
                    gameCard(game)
                }
                .buttonStyle(RobotButtonStyle())
            }
        }
    }

    private func gameCard(_ game: GameTarget) -> some View {
        let count = patchStore.items.filter { $0.project?.allBundleIdentifiers.contains(game.bundleID) == true }.count
        return HStack(spacing: 16) {
            Image("NOXERIKRound")
                .resizable()
                .scaledToFit()
            .frame(width: 68, height: 68)
            .clipShape(Circle())
            .overlay(Circle().stroke(game.accentColor.opacity(0.7), lineWidth: 1.5))

            VStack(alignment: .leading, spacing: 6) {
                Text(game.rawValue.uppercased()).font(RobotTheme.mono(17, weight: .black)).foregroundStyle(Color.primary)
                Text(game.bundleID).font(RobotTheme.mono(10)).foregroundStyle(RobotTheme.textSub)
                Text("\(count) PATCH PACKAGES")
                    .font(RobotTheme.mono(9, weight: .bold))
                    .foregroundStyle(game.accentColor)
            }
            Spacer()
            Image(systemName: "chevron.right.2").foregroundStyle(game.accentColor)
        }
        .padding(16)
        .frame(minHeight: 100)
        .background(RobotTheme.panel)
        .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 24, style: .continuous).stroke(game.accentColor.opacity(0.22), lineWidth: 1))
        .shadow(color: game.accentColor.opacity(0.08), radius: 16, y: 7)
    }

    // MARK: CATEGORY SELECTION
    private func categorySelectionModule(for game: GameTarget) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            breadcrumbBar(game: game, category: nil)
            LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)], spacing: 12) {
                ForEach(categories(for: game)) { category in
                    Button {
                        withAnimation(.snappy) { selectedCategory = category }
                        haptic(.success)
                    } label: {
                        categoryCard(category, game: game)
                    }
                    .buttonStyle(RobotButtonStyle())
                }
            }
            if gameItems.isEmpty {
                emptyPackagesMessage
            }
        }
    }

    private func categories(for game: GameTarget) -> [PatchCategory] {
        let available = Set(gameItems.map { category(for: $0) })
        return PatchCategory.allCases.filter { available.contains($0) }
    }

    private func categoryCard(_ category: PatchCategory, game: GameTarget) -> some View {
        let items = gameItems.filter { self.category(for: $0) == category }
        let isActive = items.contains { appliedIDs.contains($0.id) }
        return VStack(alignment: .leading, spacing: 14) {
            HStack {
                Image(systemName: category.icon).font(.system(size: 25, weight: .bold)).foregroundStyle(category.color)
                Spacer()
                if isActive { Circle().fill(RobotTheme.neonGreen).frame(width: 9, height: 9) }
            }
            VStack(alignment: .leading, spacing: 5) {
                Text(category.displayName(for: game)).font(RobotTheme.mono(14, weight: .black)).foregroundStyle(Color.primary)
                Text(category.detail(for: game)).font(RobotTheme.mono(9)).foregroundStyle(RobotTheme.textSub).lineLimit(1)
            }
            HStack {
                Text("\(items.count) PATCHES").font(RobotTheme.mono(10, weight: .bold)).foregroundStyle(category.color)
                Spacer()
                Image(systemName: "arrow.up.right").foregroundStyle(category.color)
            }
        }
        .padding(15)
        .frame(minHeight: 135)
        .background(isActive ? category.color.opacity(0.08) : RobotTheme.panel)
        .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 22, style: .continuous).stroke(category.color.opacity(isActive ? 0.55 : 0.20), lineWidth: isActive ? 1.5 : 1))
        .shadow(color: category.color.opacity(isActive ? 0.12 : 0.045), radius: 14, y: 6)
    }

    // MARK: PATCH LIST
    private func patchListModule(game: GameTarget, category: PatchCategory) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            breadcrumbBar(game: game, category: category)
            if visibleItems.isEmpty {
                emptyPackagesMessage
            } else {
                LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)], spacing: 12) {
                    ForEach(visibleItems) { item in
                        patchCard(item)
                    }
                }
            }
        }
    }

    private var emptyPackagesMessage: some View {
        VStack(spacing: 10) {
            Image(systemName: "tray").font(.system(size: 32, weight: .bold)).foregroundStyle(RobotTheme.textSub)
            Text("KHÔNG TÌM THẤY PATCH PACKAGE")
                .font(RobotTheme.mono(12, weight: .bold)).foregroundStyle(RobotTheme.textSub)
            Text("Kiểm tra thư mục Patches trong Copy Bundle Resources và định dạng .3105.")
                .font(RobotTheme.mono(10)).foregroundStyle(RobotTheme.textSub.opacity(0.7))
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(24)
        .background(RobotTheme.panel)
        .clipShape(CutCornerShape(cut: 10))
    }

    private func patchCard(_ item: PatchLibraryItem) -> some View {
        let category = self.category(for: item)
        let isApplied = appliedIDs.contains(item.id)
        let title = patchDisplayName(item, game: selectedGame ?? .freeFireTH)
        return VStack(alignment: .leading, spacing: 12) {
            HStack {
                Circle().fill(isApplied ? RobotTheme.neonGreen : RobotTheme.textSub).frame(width: 9, height: 9)
                Text(isApplied ? "APPLIED" : (item.isLocked ? "LOCKED" : "READY"))
                    .font(RobotTheme.mono(10, weight: .black))
                    .foregroundStyle(isApplied ? RobotTheme.neonGreen : RobotTheme.textSub)
                Spacer()
                Toggle("", isOn: Binding(
                    get: { appliedIDs.contains(item.id) },
                    set: { setPatchApplied($0, item: item) }
                ))
                .labelsHidden()
                .tint(RobotTheme.neonGreen)
                .scaleEffect(0.82)
                .disabled(busy || item.project == nil)
            }
            Text(title)
                .font(RobotTheme.mono(11, weight: .bold))
                .foregroundStyle(Color.primary)
                .lineLimit(2)
                .minimumScaleFactor(0.8)
            if busy {
                ProgressView().tint(category.color).scaleEffect(0.75).frame(height: 10)
            } else {
                Text(isApplied ? "TAP TO RESTORE" : "TAP TO APPLY")
                    .font(RobotTheme.mono(8, weight: .bold))
                    .foregroundStyle(category.color)
            }
        }
        .padding(13)
        .frame(maxWidth: .infinity, minHeight: 125, alignment: .leading)
        .background(isApplied ? category.color.opacity(0.08) : RobotTheme.panel)
        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous).stroke(isApplied ? category.color.opacity(0.55) : RobotTheme.border, lineWidth: isApplied ? 1.5 : 1))
        .shadow(color: category.color.opacity(isApplied ? 0.12 : 0.035), radius: 12, y: 5)
    }

    // MARK: NAVIGATION
    private func breadcrumbBar(game: GameTarget?, category: PatchCategory?) -> some View {
        HStack(spacing: 10) {
            Button {
                withAnimation(.snappy) {
                    if selectedCategory != nil { selectedCategory = nil }
                    else { selectedGame = nil }
                }
                haptic(.success)
            } label: {
                Image(systemName: "chevron.left")
                    .font(.system(size: 18, weight: .bold))
                    .foregroundStyle(RobotTheme.neonCyan)
                    .frame(width: 44, height: 44)
                    .background(RobotTheme.panel)
                    .clipShape(Circle())
                    .overlay(Circle().stroke(RobotTheme.border, lineWidth: 1))
            }
            .buttonStyle(RobotButtonStyle())
            VStack(alignment: .leading, spacing: 2) {
                if let game { Text(game.rawValue.uppercased()).font(RobotTheme.mono(9, weight: .bold)).foregroundStyle(RobotTheme.textSub) }
                Text(category.map { value in
                    if let game { return value.displayName(for: game) }
                    return value.displayName
                } ?? "MODULES")
                    .font(RobotTheme.mono(15, weight: .black))
                    .foregroundStyle(Color.primary)
            }
            Spacer()
            Text("[ ONLINE ]").font(RobotTheme.mono(9, weight: .bold)).foregroundStyle(RobotTheme.neonGreen)
        }
    }

    private func moduleHeader(_ title: String, icon: String) -> some View {
        HStack(spacing: 8) {
            Image(systemName: icon).foregroundStyle(accent)
            Text(title).font(RobotTheme.mono(14, weight: .black)).foregroundStyle(Color.primary)
            Spacer()
            Text("[ ONLINE ]").font(RobotTheme.mono(9, weight: .bold)).foregroundStyle(RobotTheme.neonGreen)
        }
    }

    // MARK: PATCH ENGINE CONNECTION
    private func category(for item: PatchLibraryItem) -> PatchCategory {
        let name = (item.project?.name ?? item.packageURL.lastPathComponent).lowercased()
        if name.contains("aimbody") || name.contains("body") { return .aimBody }
        if name.contains("aimlock") { return .aimLock }
        if name.contains("aimbot") { return .aimBot }
        if name.contains("antiban") { return .antiban }
        if name.contains("nhẹ tâm") || name.contains("nhe tam") || name.contains("nhetam") { return .nheTam }
        return .other
    }

    private func brandedPatchName(_ name: String) -> String {
        name.replacingOccurrences(
            of: "(?i)minh\\s*duc",
            with: "Phuc Phan",
            options: .regularExpression
        )
    }

    private func isNheTamDinhViPatch(_ item: PatchLibraryItem) -> Bool {
        let name = item.project?.name ?? item.packageURL.deletingPathExtension().lastPathComponent
        return name.localizedCaseInsensitiveContains("OGIOS File (24)")
    }

    private func patchDisplayName(_ item: PatchLibraryItem, game: GameTarget) -> String {
        let category = self.category(for: item)
        if game == .freeFireTH {
            switch category {
            case .aimBot, .nheTam:
                return "NHẸ TÂM"
            case .other where isNheTamDinhViPatch(item):
                return "Sensi Định Vị"
            default:
                break
            }
        }
        return brandedPatchName(item.project?.name ?? item.packageURL.deletingPathExtension().lastPathComponent)
    }

    private func filesDisplayName(_ item: PatchLibraryItem, game: GameTarget) -> String {
        if game == .freeFireTH && isNheTamDinhViPatch(item) {
            return "Nhẹ Tâm Định Vị"
        }
        return patchDisplayName(item, game: game)
    }

    private func setPatchApplied(_ enabled: Bool, item: PatchLibraryItem) {
        guard !busy else { return }
        guard let project = item.project else {
            setStatus("PATCH PACKAGE BỊ KHÓA", .warning)
            return
        }
        busy = true
        let statusName = patchStatusName(project.name)
        setStatus(enabled ? "APPLYING: \(statusName)" : "RESTORING: \(statusName)", .info)

        DispatchQueue.global(qos: .userInitiated).async {
            do {
                if enabled {
                    _ = try DevicePatchService.apply(project: project)
                } else if let receipt = DevicePatchService.latestReceipt(projectID: item.id) {
                    try DevicePatchService.restore(receipt: receipt)
                }
                DispatchQueue.main.async {
                    busy = false
                    setStatus(enabled ? "PATCH APPLIED: \(statusName)" : "PATCH RESTORED: \(statusName)", .success)
                    logs.insert("\(enabled ? "APPLY" : "RESTORE") // \(statusName)", at: 0)
                    syncAppliedStates()
                    haptic(.success)
                }
            } catch {
                let detail = error.localizedDescription
                DispatchQueue.main.async {
                    busy = false
                    setStatus("PATCH ERROR: \(detail)", .error)
                    logs.insert("ERROR // \(statusName): \(detail)", at: 0)
                    syncAppliedStates()
                    haptic(.error)
                }
            }
        }
    }

    private func patchStatusName(_ name: String) -> String {
        let withoutLegacyAuthor = name.replacingOccurrences(
            of: "(?i)\\s*minh\\s*duc\\b",
            with: "",
            options: .regularExpression
        )
        return "\(withoutLegacyAuthor) + PHUC PHAN"
    }

    private func syncAppliedStates() {
        let ids = patchStore.items.map(\.id)
        DispatchQueue.global(qos: .utility).async {
            let applied = Set(ids.filter { DevicePatchService.latestReceipt(projectID: $0) != nil })
            DispatchQueue.main.async { appliedIDs = applied }
        }
    }

    private func restoreAll() {
        guard !busy else { return }
        let items = gameItems
        busy = true
        setStatus("RESTORING ALL PATCHES...", .info)
        DispatchQueue.global(qos: .userInitiated).async {
            var restored = 0
            var failed = 0
            for item in items {
                guard let receipt = DevicePatchService.latestReceipt(projectID: item.id) else { continue }
                do {
                    try DevicePatchService.restore(receipt: receipt)
                    restored += 1
                } catch {
                    failed += 1
                }
            }
            DispatchQueue.main.async {
                busy = false
                syncAppliedStates()
                if failed == 0 {
                    setStatus("RESTORED PATCHES: \(restored)", .success)
                    logs.insert("RESTORE ALL // \(restored)", at: 0)
                    haptic(.success)
                } else {
                    setStatus("RESTORE FAILED: \(failed)", .error)
                    haptic(.error)
                }
            }
        }
    }

    private func launchGame(_ game: GameTarget) {
        openScheme(game.schemes, index: 0)
    }

    private func openScheme(_ schemes: [String], index: Int) {
        guard index < schemes.count else {
            setStatus("GAME NOT FOUND / URL SCHEME FAILED", .error)
            return
        }
        guard let url = URL(string: schemes[index]) else {
            openScheme(schemes, index: index + 1)
            return
        }
        UIApplication.shared.open(url, options: [:]) { success in
            DispatchQueue.main.async {
                if success { setStatus("GAME LAUNCH REQUEST SENT", .success) }
                else { openScheme(schemes, index: index + 1) }
            }
        }
    }

    private func setStatus(_ text: String, _ kind: StatusKind) {
        status = StatusMessage(text: text, kind: kind)
    }

    private func haptic(_ type: UINotificationFeedbackGenerator.FeedbackType) {
        UINotificationFeedbackGenerator().notificationOccurred(type)
    }

    private var logsSheet: some View {
        NavigationStack {
            List {
                ForEach(Array(logs.enumerated()), id: \.offset) { _, entry in
                    Text(entry).font(RobotTheme.mono(12))
                }
            }
            .navigationTitle("SYSTEM LOGS")
            .preferredColorScheme(.light)
        }
    }

    private var filesSheet: some View {
        NavigationStack {
            List {
                Section("FREE FIRE TH") {
                    ForEach(patchStore.items.filter { $0.project?.allBundleIdentifiers.contains(GameTarget.freeFireTH.bundleID) == true }) { item in
                        Text(filesDisplayName(item, game: .freeFireTH)).font(RobotTheme.mono(11))
                    }
                }
                Section("FREE FIRE VN") {
                    ForEach(patchStore.items.filter { $0.project?.allBundleIdentifiers.contains(GameTarget.freeFireVN.bundleID) == true }) { item in
                        Text(patchDisplayName(item, game: .freeFireVN)).font(RobotTheme.mono(11))
                    }
                }
            }
            .navigationTitle("PATCH LIBRARY")
            .preferredColorScheme(.light)
        }
    }
}

// MARK: - ROBOT UI COMPONENTS
struct CutCornerShape: Shape {
    var cut: CGFloat
    func path(in rect: CGRect) -> Path {
        RoundedRectangle(cornerRadius: max(14, cut * 1.6), style: .continuous).path(in: rect)
    }
}

struct CyberGrid: View {
    var body: some View {
        GeometryReader { geo in
            Path { path in
                let step: CGFloat = 40
                for x in stride(from: 0, to: geo.size.width, by: step) {
                    path.move(to: CGPoint(x: x, y: 0))
                    path.addLine(to: CGPoint(x: x, y: geo.size.height))
                }
                for y in stride(from: 0, to: geo.size.height, by: step) {
                    path.move(to: CGPoint(x: 0, y: y))
                    path.addLine(to: CGPoint(x: geo.size.width, y: y))
                }
            }
            .stroke(RobotTheme.neonCyan.opacity(0.05), lineWidth: 1)
        }
        .ignoresSafeArea()
        .allowsHitTesting(false)
    }
}

struct RobotButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .brightness(configuration.isPressed ? 0.08 : 0)
            .animation(.easeOut(duration: 0.12), value: configuration.isPressed)
    }
}

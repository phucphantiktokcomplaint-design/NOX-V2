import SwiftUI
import UIKit

struct LicenseActivationView: View {
    @EnvironmentObject private var manager: LicenseManager
    @Environment(\.openURL) private var openURL
    @State private var key = ""
    @FocusState private var keyFocused: Bool

    private let supportNumber = "0964943392"
    private let buyKeyURL = URL(string: "https://phuc-phan-store.vercel.app/")!

    var body: some View {
        ZStack {
            NOXBackgroundView()
            ScrollView(showsIndicators: false) {
                VStack(spacing: 24) {
                    Spacer(minLength: 48)
                    AppLogo(size: 88)
                    VStack(spacing: 5) {
                        Text("NOX ERIK")
                            .font(.system(size: 34, weight: .black, design: .rounded))
                            .tracking(5)
                            .foregroundStyle(Color.primary)
                        Text("ACTIVATE NOX ERIK KEY")
                            .font(.system(size: 10, weight: .bold, design: .rounded))
                            .tracking(2.5)
                            .foregroundStyle(.secondary)
                    }

                    VStack(alignment: .leading, spacing: 18) {
                        HStack(spacing: 10) {
                            Image(systemName: "key.horizontal.fill")
                                .foregroundStyle(AppTheme.accent)
                            TextField("Please Enter Key", text: $key)
                                .textInputAutocapitalization(.characters)
                                .autocorrectionDisabled()
                                .submitLabel(.done)
                                .focused($keyFocused)
                                .onSubmit(activate)
                                .font(.system(size: 15, weight: .medium, design: .monospaced))
                        }
                        .padding(.horizontal, 15)
                        .frame(height: 54)
                        .background(.white.opacity(0.8), in: RoundedRectangle(cornerRadius: 15))
                        .overlay {
                            RoundedRectangle(cornerRadius: 15)
                                .stroke(Color.black.opacity(0.08), lineWidth: 1)
                        }

                        Toggle(isOn: $manager.rememberKey) {
                            Label("Ghi nhớ key trên thiết bị này", systemImage: "lock.shield")
                                .font(.system(size: 13, weight: .medium))
                                .foregroundStyle(Color.primary)
                        }
                        .tint(AppTheme.accent)

                        Button(action: activate) {
                            HStack(spacing: 9) {
                                if manager.isBusy {
                                    ProgressView().tint(.white)
                                } else {
                                    Image(systemName: "checkmark.shield.fill")
                                }
                                Text(manager.isBusy ? "ĐANG XÁC MINH…" : "XÁC MINH / KÍCH HOẠT")
                            }
                            .font(.system(size: 14, weight: .bold, design: .rounded))
                            .foregroundStyle(.white)
                            .frame(maxWidth: .infinity, minHeight: 52)
                            .background(AppTheme.accent, in: RoundedRectangle(cornerRadius: 15))
                        }
                        .buttonStyle(.plain)
                        .disabled(key.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || manager.isBusy)
                        .opacity(key.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? 0.55 : 1)

                        if let message = manager.message {
                            statusView(message)
                        }
                    }
                    .padding(22)
                    .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 26, style: .continuous))
                    .overlay {
                        RoundedRectangle(cornerRadius: 26, style: .continuous)
                            .stroke(.white.opacity(0.9), lineWidth: 1)
                    }
                    .shadow(color: .black.opacity(0.07), radius: 24, y: 12)

                    Button {
                        guard let url = URL(string: "https://zalo.me/\(supportNumber)") else { return }
                        openURL(url)
                    } label: {
                        Label("CONTACT ZALO SUPPORT · \(supportNumber)", systemImage: "message.fill")
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundStyle(Color.primary)
                            .padding(.horizontal, 18)
                            .padding(.vertical, 12)
                            .background(.regularMaterial, in: Capsule())
                            .overlay(Capsule().stroke(.white.opacity(0.9), lineWidth: 1))
                    }
                    .buttonStyle(.plain)
                    Button {
                        openURL(buyKeyURL)
                    } label: {
                        Label("BUY NOX APP KEY", systemImage: "key.fill")
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundStyle(Color.primary)
                            .padding(.horizontal, 18)
                            .padding(.vertical, 12)
                            .background(.regularMaterial, in: Capsule())
                            .overlay(Capsule().stroke(.white.opacity(0.9), lineWidth: 1))
                    }
                    .buttonStyle(.plain)
                    Spacer(minLength: 34)
                }
                .padding(.horizontal, 22)
                .frame(maxWidth: 520)
                .frame(maxWidth: .infinity)
            }
        }
        .scrollDismissesKeyboard(.interactively)
        .onAppear {
            key = manager.rememberedKey() ?? ""
        }
    }

    @ViewBuilder
    private func statusView(_ message: String) -> some View {
        let isError = !manager.isActive && !manager.isBusy
        HStack(alignment: .top, spacing: 9) {
            Image(systemName: manager.isBusy
                  ? "arrow.triangle.2.circlepath"
                  : (isError ? "exclamationmark.triangle.fill" : "checkmark.circle.fill"))
                .foregroundStyle(manager.isBusy ? AppTheme.accent : (isError ? Color.orange : Color.green))
            Text(message)
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(Color.primary)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(12)
        .background((isError ? Color.orange : Color.green).opacity(0.09), in: RoundedRectangle(cornerRadius: 13))
    }

    private func activate() {
        keyFocused = false
        manager.activate(key: key)
    }
}

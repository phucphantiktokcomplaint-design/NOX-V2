import SwiftUI

@main struct NOXApp: App {
    @StateObject private var license = LicenseService()
    var body: some Scene { WindowGroup { RootView().environmentObject(license) } }
}

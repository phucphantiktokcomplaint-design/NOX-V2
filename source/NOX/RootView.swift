import SwiftUI

struct RootView: View {
 @EnvironmentObject var license: LicenseService
 @State private var splash=true
 @State private var progress=0.0
 @State private var tab="HOME"
 var body: some View {
  ZStack { Image("NOXBackground").resizable().scaledToFill().ignoresSafeArea()
   if splash { VStack(spacing:22) { Image("AppIcon").resizable().scaledToFit().frame(width:150,height:150).clipShape(RoundedRectangle(cornerRadius:28)); Text("NOX").font(.system(size:38,weight:.black,design:.rounded)); Text("FELIX PHAN").font(.headline).tracking(5); ProgressView(value:progress).tint(.cyan).frame(width:240); Text("INITIALIZING NOX  \(Int(progress*100))%").font(.caption.monospaced()).foregroundStyle(.secondary) }.glass(padding:28).task { for i in 0...50 { progress=Double(i)/50; try? await Task.sleep(for:.milliseconds(100)) }; splash=false }
   } else if license.maintenance { VStack(spacing:14){ Image(systemName:"wrench.and.screwdriver.fill").font(.largeTitle); Text("The NOX APP is under maintenance. Please wait!").multilineTextAlignment(.center).font(.headline) }.glass(padding:28) }
   else if !license.verified { LicenseView().environmentObject(license) }
   else { VStack { Text("NOX").font(.largeTitle.bold()); TabView(selection:$tab){ HomeView().tag("HOME").tabItem{Label("HOME",systemImage:"house")}; PatchView().tag("PATCH").tabItem{Label("PATCH",systemImage:"slider.horizontal.3")}; AdminView().tag("ADMIN").tabItem{Label("ADMIN",systemImage:"person.crop.circle")}; InfoView().tag("INFO").tabItem{Label("INFO",systemImage:"info.circle")} }.tint(.cyan} }
  }.task { await license.refreshMaintenance() }.onReceive(NotificationCenter.default.publisher(for:UIApplication.willEnterForegroundNotification)){ _ in Task { await license.refreshMaintenance() } }
 }
}
struct LicenseView:View { @EnvironmentObject var license:LicenseService
 var body:some View { VStack(spacing:16){ Text("NOX").font(.largeTitle.bold()); Text("LICENSE ACCESS").font(.headline); TextField("Enter License Key",text:$license.key).textInputAutocapitalization(.characters).autocorrectionDisabled().padding().background(.white.opacity(0.7),in:RoundedRectangle(cornerRadius:14)); Toggle("Remember key on this device",isOn:$license.remember).tint(.cyan); Button { Task { await license.refreshMaintenance(); await license.verify() } } label:{ if license.busy { ProgressView() } else { Text("VERIFY LICENSE").bold().frame(maxWidth:.infinity) } }.buttonStyle(.borderedProminent).tint(.cyan).disabled(license.busy); if let msg=license.message { Text(msg).font(.footnote).multilineTextAlignment(.center) }; Button("Contact Zalo: 0964943392") { if let url=URL(string:"https://zalo.me/0964943392") { UIApplication.shared.open(url) } }.buttonStyle(.bordered); Text("Support Telegram: @noxvippro").font(.footnote) }.glass(padding:22).padding() }
}
struct HomeView:View { var body:some View { VStack(spacing:16){ Text("HOME").font(.title.bold()); Button { let u=URL(string:"freefireth://")!; UIApplication.shared.open(u,options:[:]) { ok in if !ok { print("NOX: Free Fire launch failed; URL scheme unavailable") } } } label:{ Text("FF NORMAL").bold().frame(maxWidth:.infinity).padding() }.buttonStyle(.borderedProminent).tint(.cyan); Text("Launch installed app, if available.").font(.caption) }.glass(padding:20).padding() } }
struct PatchView:View { var body:some View { VStack(spacing:12){Text("PATCH").font(.title.bold()); Text("Safe-shell build: patch payload execution is disabled."); Text("Use this area for non-invasive configuration and test files.").font(.footnote).multilineTextAlignment(.center) }.glass(padding:22).padding() } }
struct AdminView:View { var body:some View { VStack(spacing:10){Text("ADMIN").font(.title.bold()); Text("Maintenance status is read from configured services."); Text("Admin writes must be performed by the authenticated backend.").font(.footnote) }.glass(padding:22).padding() } }
struct InfoView:View { var body:some View { VStack(spacing:10){Text("INFO").font(.title.bold()); Text("NOX / PHUC PHAN"); Text("Zalo: 0964943392"); Text("Telegram: @noxvippro"); Text("License and maintenance services are online-only.").font(.footnote) }.glass(padding:22).padding() } }
extension View { func glass(padding:CGFloat)->some View { self.padding(padding).background(.ultraThinMaterial,in:RoundedRectangle(cornerRadius:24)).overlay(RoundedRectangle(cornerRadius:24).stroke(.white.opacity(0.8),lineWidth:1)).shadow(color:.black.opacity(0.08),radius:12,y:5) } }

import SwiftUI

@main
struct UebitiAppleApp: App {
    @UIApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    @StateObject private var gameCenter = GameCenterManager()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(gameCenter)
                .task {
                    await gameCenter.authenticate()
                }
        }
    }
}

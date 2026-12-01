import SwiftUI

@main
struct UebitiAppleApp: App {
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

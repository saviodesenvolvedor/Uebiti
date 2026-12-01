import SpriteKit
import SwiftUI

struct ContentView: View {
    @EnvironmentObject private var gameCenter: GameCenterManager

    var body: some View {
        ZStack {
            SpriteView(scene: makeScene())
                .ignoresSafeArea()

            VStack {
                HStack {
                    Text("Uebiti")
                        .font(.headline.weight(.bold))
                        .foregroundStyle(.white)
                        .shadow(radius: 2)
                    Spacer()
                    Text(gameCenter.isAuthenticated ? "Game Center OK" : "Game Center…")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.white.opacity(0.9))
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .background(.black.opacity(0.35), in: Capsule())
                }
                .padding(.horizontal, 16)
                .padding(.top, 8)

                Spacer()

                Text("Touch left/right to move · tap jump")
                    .font(.footnote)
                    .foregroundStyle(.white.opacity(0.85))
                    .padding(.bottom, 12)
            }
        }
        .statusBarHidden(true)
    }

    private func makeScene() -> SKScene {
        let scene = GameScene(size: CGSize(width: 750, height: 1334))
        scene.scaleMode = .aspectFill
        scene.gameCenter = gameCenter
        return scene
    }
}

#Preview {
    ContentView()
        .environmentObject(GameCenterManager())
}

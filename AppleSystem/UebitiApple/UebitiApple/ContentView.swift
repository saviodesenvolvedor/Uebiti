import SpriteKit
import SwiftUI
import UIKit

struct ContentView: View {
    @EnvironmentObject private var gameCenter: GameCenterManager
    @Environment(\.scenePhase) private var scenePhase
    @StateObject private var session = GameSession()
    @State private var scene = makeBaseScene()
    /// True while SpriteKit is paused due to app inactive/background during play.
    @State private var isLifecyclePaused = false

    var body: some View {
        GeometryReader { geo in
            let landscapeSize = Self.landscapeSize(from: geo.size)

            ZStack {
                SpriteView(scene: scene)
                    .ignoresSafeArea()
                    .onAppear {
                        forceLandscape()
                        syncSceneSize(landscapeSize)
                        bindScene()
                    }
                    .onChange(of: geo.size) { _, newSize in
                        syncSceneSize(Self.landscapeSize(from: newSize))
                    }
                    .onChange(of: session.levelSeed) { _, _ in
                        bindScene()
                    }

                switch session.phase {
                case .menu:
                    menuOverlay
                case .playing:
                    if isLifecyclePaused {
                        pauseOverlay
                    } else {
                        playingHUD
                    }
                case .gameOver:
                    endOverlay(
                        title: "Game Over",
                        subtitle: "Score \(session.score) · Maçãs \(session.applesCollected)",
                        primary: "Tentar de novo",
                        primaryHint: "Reinicia a fase com score zerado",
                        secondary: "Menu",
                        secondaryHint: "Volta ao menu principal"
                    )
                case .levelComplete:
                    endOverlay(
                        title: "Fase completa!",
                        subtitle: "Score \(session.score) · Maçãs \(session.applesCollected)",
                        primary: "Jogar de novo",
                        primaryHint: "Reinicia a fase com score zerado",
                        secondary: "Menu",
                        secondaryHint: "Volta ao menu principal"
                    )
                }
            }
        }
        .statusBarHidden(true)
        .persistentSystemOverlays(.hidden)
        .onChange(of: scenePhase) { _, newPhase in
            handleScenePhase(newPhase)
        }
    }

    /// Always width ≥ height so physics/layout stay landscape even during rotation transitions.
    private static func landscapeSize(from size: CGSize) -> CGSize {
        let width = max(size.width, size.height)
        let height = min(size.width, size.height)
        if width < 2 || height < 2 {
            return CGSize(width: 844, height: 390)
        }
        return CGSize(width: width, height: height)
    }

    private func syncSceneSize(_ size: CGSize) {
        guard size.width > 1, size.height > 1 else { return }
        if abs(scene.size.width - size.width) > 0.5 || abs(scene.size.height - size.height) > 0.5 {
            scene.size = size
        }
        scene.scaleMode = .aspectFill
    }

    /// Asks the window scene to present in landscape as soon as the game UI appears.
    private func forceLandscape() {
        guard let windowScene = UIApplication.shared.connectedScenes
            .compactMap({ $0 as? UIWindowScene })
            .first
        else { return }

        windowScene.requestGeometryUpdate(.iOS(interfaceOrientations: .landscape)) { _ in }
        windowScene.windows.first?.rootViewController?.setNeedsUpdateOfSupportedInterfaceOrientations()
    }

    private func handleScenePhase(_ phase: ScenePhase) {
        switch phase {
        case .active:
            // Keep paused until the player taps Continuar (avoids surprise input).
            break
        case .inactive, .background:
            pauseForLifecycleIfPlaying()
        @unknown default:
            pauseForLifecycleIfPlaying()
        }
    }

    private func pauseForLifecycleIfPlaying() {
        guard session.phase == .playing else { return }
        session.moveAxis = 0
        session.jumpRequested = false
        scene.isPaused = true
        isLifecyclePaused = true
    }

    private func resumeFromLifecyclePause() {
        isLifecyclePaused = false
        scene.isPaused = false
    }

    private var menuOverlay: some View {
        VStack(spacing: 20) {
            Spacer()
            Text("Uebiti")
                .font(.system(size: 48, weight: .black, design: .rounded))
                .foregroundStyle(.white)
                .shadow(radius: 6)
            Text("MVP SpriteKit · assets Pixel Adventure")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.white.opacity(0.9))
            Text(gameCenter.isAuthenticated ? "Game Center conectado" : "Game Center offline / Simulator")
                .font(.caption)
                .foregroundStyle(.white.opacity(0.7))

            Button("Jogar") {
                isLifecyclePaused = false
                scene.isPaused = false
                session.startGame()
                bindScene()
            }
            .buttonStyle(MVPPrimaryButtonStyle())
            .accessibilityLabel("Jogar")
            .accessibilityHint("Inicia a fase piloto do Uebiti")

            Spacer()
        }
        .padding()
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(.black.opacity(0.45))
    }

    private var playingHUD: some View {
        VStack {
            HStack {
                Text("Score \(session.score)")
                    .font(.headline.monospacedDigit())
                    .foregroundStyle(.white)
                    .shadow(radius: 2)
                    .accessibilityLabel("Pontuação \(session.score)")
                Spacer()
                Text("Maçãs \(session.applesCollected)")
                    .font(.headline)
                    .foregroundStyle(.white)
                    .shadow(radius: 2)
                    .accessibilityLabel("Maçãs coletadas \(session.applesCollected)")
            }
            .padding(.horizontal, 20)
            .padding(.top, 12)
            .safeAreaPadding(.top)

            Spacer()

            HStack(spacing: 18) {
                holdButton("◀", axis: -1, accessibilityLabel: "Mover para a esquerda", accessibilityHint: "Segure para andar à esquerda")
                holdButton("▶", axis: 1, accessibilityLabel: "Mover para a direita", accessibilityHint: "Segure para andar à direita")
                Spacer()
                Button("Pulo") {
                    session.requestJump()
                }
                .buttonStyle(MVPControlButtonStyle(width: 96, height: 64))
                .accessibilityLabel("Pular")
                .accessibilityHint("Faz o personagem pular")
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 24)
            .safeAreaPadding(.bottom)
        }
    }

    private var pauseOverlay: some View {
        VStack(spacing: 16) {
            Text("Pausado")
                .font(.largeTitle.weight(.bold))
                .foregroundStyle(.white)
            Text("O jogo foi pausado ao sair do app.")
                .font(.subheadline)
                .foregroundStyle(.white.opacity(0.9))
            Button("Continuar") {
                resumeFromLifecyclePause()
            }
            .buttonStyle(MVPPrimaryButtonStyle())
            .accessibilityLabel("Continuar")
            .accessibilityHint("Retoma a partida pausada")
        }
        .padding(28)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(.black.opacity(0.55))
    }

    private func endOverlay(
        title: String,
        subtitle: String,
        primary: String,
        primaryHint: String,
        secondary: String,
        secondaryHint: String
    ) -> some View {
        VStack(spacing: 16) {
            Text(title)
                .font(.largeTitle.weight(.bold))
                .foregroundStyle(.white)
            Text(subtitle)
                .font(.subheadline)
                .foregroundStyle(.white.opacity(0.9))
            Button(primary) {
                isLifecyclePaused = false
                scene.isPaused = false
                session.startGame()
                bindScene()
            }
            .buttonStyle(MVPPrimaryButtonStyle())
            .accessibilityLabel(primary)
            .accessibilityHint(primaryHint)
            Button(secondary) {
                isLifecyclePaused = false
                scene.isPaused = false
                session.returnToMenu()
            }
            .foregroundStyle(.white)
            .accessibilityLabel(secondary)
            .accessibilityHint(secondaryHint)
        }
        .padding(28)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(.black.opacity(0.55))
    }

    private func holdButton(
        _ title: String,
        axis: CGFloat,
        accessibilityLabel: String,
        accessibilityHint: String
    ) -> some View {
        Text(title)
            .frame(width: 72, height: 64)
            .background(.white.opacity(0.18), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            .foregroundStyle(.white)
            .font(.title.weight(.bold))
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { _ in
                        session.moveAxis = axis
                    }
                    .onEnded { _ in
                        if session.moveAxis == axis {
                            session.moveAxis = 0
                        }
                    }
            )
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(accessibilityLabel)
            .accessibilityHint(accessibilityHint)
            .accessibilityAddTraits(.isButton)
    }

    private func bindScene() {
        scene.gameCenter = gameCenter
        scene.session = session
        scene.scaleMode = .aspectFill
    }

    private static func makeBaseScene() -> GameScene {
        // Landscape baseline; GeometryReader keeps size width≥height at runtime.
        let scene = GameScene(size: CGSize(width: 844, height: 390))
        scene.scaleMode = .aspectFill
        return scene
    }
}

private struct MVPPrimaryButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline.weight(.bold))
            .foregroundStyle(.black)
            .padding(.horizontal, 28)
            .padding(.vertical, 14)
            .background(
                Color(red: 0.98, green: 0.78, blue: 0.28).opacity(configuration.isPressed ? 0.75 : 1),
                in: RoundedRectangle(cornerRadius: 14, style: .continuous)
            )
    }
}

private struct MVPControlButtonStyle: ButtonStyle {
    var width: CGFloat
    var height: CGFloat

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline.weight(.bold))
            .foregroundStyle(.white)
            .frame(width: width, height: height)
            .background(
                Color.white.opacity(configuration.isPressed ? 0.28 : 0.18),
                in: RoundedRectangle(cornerRadius: 14, style: .continuous)
            )
    }
}

#Preview {
    ContentView()
        .environmentObject(GameCenterManager())
}

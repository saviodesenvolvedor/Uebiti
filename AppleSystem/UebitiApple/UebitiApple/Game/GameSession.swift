import Combine
import Foundation

/// Shared UI ↔ SpriteKit state for the MVP playable loop.
/// Marked `@MainActor` because SwiftUI owns the object and SKView runs on the main thread.
@MainActor
final class GameSession: ObservableObject {
    enum Phase: Equatable {
        case menu
        case playing
        case gameOver
        case levelComplete
    }

    @Published var phase: Phase = .menu
    @Published var score = 0
    @Published var applesCollected = 0
    @Published private(set) var levelSeed = 0

    /// Continuous horizontal input: -1 left, 0 idle, 1 right.
    var moveAxis: CGFloat = 0
    var jumpRequested = false

    func startGame() {
        score = 0
        applesCollected = 0
        moveAxis = 0
        jumpRequested = false
        levelSeed += 1
        phase = .playing
    }

    func requestJump() {
        guard phase == .playing else { return }
        jumpRequested = true
    }

    func addAppleScore(_ points: Int = 10) {
        applesCollected += 1
        score += points
    }

    func addStompScore(_ points: Int) {
        score += points
    }

    func fail() {
        guard phase == .playing else { return }
        moveAxis = 0
        phase = .gameOver
    }

    func completeLevel() {
        guard phase == .playing else { return }
        moveAxis = 0
        phase = .levelComplete
    }

    func returnToMenu() {
        moveAxis = 0
        jumpRequested = false
        phase = .menu
    }
}

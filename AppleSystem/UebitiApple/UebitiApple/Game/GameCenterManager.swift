import Combine
import Foundation
import GameKit

@MainActor
final class GameCenterManager: ObservableObject {
    static let highScoreLeaderboardID = "uebiti_high_score"

    @Published private(set) var isAuthenticated = false
    @Published private(set) var localPlayerName: String?

    func authenticate() async {
        do {
            try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Void, Error>) in
                GKLocalPlayer.local.authenticateHandler = { _, error in
                    if let error {
                        continuation.resume(throwing: error)
                        return
                    }
                    continuation.resume()
                }
            }
            isAuthenticated = GKLocalPlayer.local.isAuthenticated
            localPlayerName = GKLocalPlayer.local.displayName
        } catch {
            isAuthenticated = false
            localPlayerName = nil
            #if DEBUG
            print("Game Center auth failed: \(error.localizedDescription)")
            #endif
        }
    }

    func submitHighScore(_ score: Int) async {
        guard isAuthenticated else { return }
        do {
            try await GKLeaderboard.submitScore(
                score,
                context: 0,
                player: GKLocalPlayer.local,
                leaderboardIDs: [Self.highScoreLeaderboardID]
            )
        } catch {
            #if DEBUG
            print("Failed to submit score: \(error.localizedDescription)")
            #endif
        }
    }
}

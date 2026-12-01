import Combine
import Foundation
import GameKit

@MainActor
final class GameCenterManager: ObservableObject {
    static let highScoreLeaderboardID = "uebiti_high_score"

    @Published private(set) var isAuthenticated = false
    @Published private(set) var localPlayerName: String?

    /// Apple may invoke `authenticateHandler` more than once; resume the continuation at most once.
    private var authContinuation: CheckedContinuation<Void, Error>?

    func authenticate() async {
        // Already signed in — skip wrapping another continuation.
        if GKLocalPlayer.local.isAuthenticated {
            isAuthenticated = true
            localPlayerName = GKLocalPlayer.local.displayName
            return
        }

        do {
            try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Void, Error>) in
                authContinuation = continuation
                GKLocalPlayer.local.authenticateHandler = { [weak self] _, error in
                    Task { @MainActor in
                        self?.finishAuthentication(error: error)
                    }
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

    private func finishAuthentication(error: Error?) {
        guard let continuation = authContinuation else {
            // Later handler callbacks: refresh published state only.
            isAuthenticated = GKLocalPlayer.local.isAuthenticated
            localPlayerName = isAuthenticated ? GKLocalPlayer.local.displayName : nil
            return
        }
        authContinuation = nil
        if let error {
            continuation.resume(throwing: error)
        } else {
            continuation.resume()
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

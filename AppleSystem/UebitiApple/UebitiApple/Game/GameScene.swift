import SpriteKit
import UIKit

/// Minimal playable stub so the Xcode project runs on Simulator.
/// Full Uebiti level port lands in later iterations.
final class GameScene: SKScene {
    weak var gameCenter: GameCenterManager?

    private var player: SKShapeNode!
    private var scoreLabel: SKLabelNode!
    private var score = 0
    private var moveDirection: CGFloat = 0
    private let playerSpeed: CGFloat = 280
    private let jumpImpulse = CGVector(dx: 0, dy: 420)

    override func didMove(to view: SKView) {
        backgroundColor = SKColor(red: 0.10, green: 0.14, blue: 0.22, alpha: 1)
        physicsWorld.gravity = CGVector(dx: 0, dy: -9.8)

        let ground = SKShapeNode(rectOf: CGSize(width: size.width * 1.4, height: 40), cornerRadius: 8)
        ground.fillColor = SKColor(red: 0.25, green: 0.55, blue: 0.35, alpha: 1)
        ground.strokeColor = .clear
        ground.position = CGPoint(x: size.width / 2, y: 60)
        ground.physicsBody = SKPhysicsBody(rectangleOf: CGSize(width: size.width * 1.4, height: 40))
        ground.physicsBody?.isDynamic = false
        addChild(ground)

        player = SKShapeNode(rectOf: CGSize(width: 36, height: 48), cornerRadius: 6)
        player.fillColor = SKColor(red: 0.95, green: 0.55, blue: 0.20, alpha: 1)
        player.strokeColor = .clear
        player.position = CGPoint(x: size.width / 2, y: 140)
        player.physicsBody = SKPhysicsBody(rectangleOf: CGSize(width: 36, height: 48))
        player.physicsBody?.allowsRotation = false
        player.physicsBody?.restitution = 0
        player.physicsBody?.friction = 0.2
        addChild(player)

        scoreLabel = SKLabelNode(fontNamed: "Menlo-Bold")
        scoreLabel.fontSize = 22
        scoreLabel.fontColor = .white
        scoreLabel.horizontalAlignmentMode = .left
        scoreLabel.verticalAlignmentMode = .top
        scoreLabel.position = CGPoint(x: 24, y: size.height - 80)
        scoreLabel.text = "Score: 0"
        scoreLabel.zPosition = 10
        addChild(scoreLabel)

        let tip = SKLabelNode(fontNamed: "Menlo")
        tip.fontSize = 14
        tip.fontColor = SKColor.white.withAlphaComponent(0.75)
        tip.text = "Scaffold · SpriteKit + Game Center"
        tip.position = CGPoint(x: size.width / 2, y: size.height - 48)
        tip.zPosition = 10
        addChild(tip)
    }

    override func update(_ currentTime: TimeInterval) {
        guard let body = player.physicsBody else { return }
        body.velocity.dx = moveDirection * playerSpeed

        if player.position.y < -80 {
            player.position = CGPoint(x: size.width / 2, y: 140)
            body.velocity = .zero
            score = 0
            scoreLabel.text = "Score: 0"
        }
    }

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard let touch = touches.first else { return }
        let location = touch.location(in: self)

        if location.y > size.height * 0.55 {
            jump()
            return
        }

        moveDirection = location.x < size.width / 2 ? -1 : 1
    }

    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
        moveDirection = 0
        score += 1
        scoreLabel.text = "Score: \(score)"

        let points = score
        Task { @MainActor in
            await gameCenter?.submitHighScore(points)
        }
    }

    private func jump() {
        guard let body = player.physicsBody else { return }
        // Allow jump when roughly on the ground.
        if abs(body.velocity.dy) < 20 {
            body.applyImpulse(jumpImpulse)
        }
    }
}

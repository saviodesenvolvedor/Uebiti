import SpriteKit
import UIKit

/// Playable MVP level: walk / jump / collect apples / stomp enemy / reach goal.
final class GameScene: SKScene, SKPhysicsContactDelegate {
    weak var gameCenter: GameCenterManager?
    weak var session: GameSession?

    private enum Category {
        static let player: UInt32 = 0b1
        static let ground: UInt32 = 0b10
        static let apple: UInt32 = 0b100
        static let enemy: UInt32 = 0b1000
        static let goal: UInt32 = 0b1_0000
    }

    private var worldNode: SKNode!
    private var player: SKShapeNode!
    private var cameraNode: SKCameraNode!
    private var enemy: SKShapeNode?
    private var groundedContacts = 0
    private var isDead = false
    private var didFinish = false
    private var lastSeed = -1
    private let playerSpeed: CGFloat = 260
    private let jumpImpulse = CGVector(dx: 0, dy: 520)
    private let levelWidth: CGFloat = 2200

    override func didMove(to view: SKView) {
        backgroundColor = SKColor(red: 0.12, green: 0.18, blue: 0.28, alpha: 1)
        physicsWorld.gravity = CGVector(dx: 0, dy: -14)
        physicsWorld.contactDelegate = self
        anchorPoint = CGPoint(x: 0.5, y: 0.5)

        cameraNode = SKCameraNode()
        camera = cameraNode
        addChild(cameraNode)

        rebuildLevelIfNeeded(force: true)
    }

    override func update(_ currentTime: TimeInterval) {
        rebuildLevelIfNeeded(force: false)

        guard session?.phase == .playing, !isDead, !didFinish, let player else { return }

        let axis = session?.moveAxis ?? 0
        player.physicsBody?.velocity.dx = axis * playerSpeed

        if session?.jumpRequested == true {
            session?.jumpRequested = false
            jumpIfGrounded()
        }

        let minX: CGFloat = 40
        let maxX = levelWidth - 40
        player.position.x = min(max(player.position.x, minX), maxX)

        let camX = min(max(player.position.x, size.width / 2), levelWidth - size.width / 2)
        cameraNode.position = CGPoint(x: camX, y: size.height / 2)

        if player.position.y < -120 {
            failLevel()
        }

        updateEnemyPatrol()
    }

    // MARK: - Level

    private func rebuildLevelIfNeeded(force: Bool) {
        let seed = session?.levelSeed ?? 0
        guard force || seed != lastSeed else { return }
        lastSeed = seed
        isDead = false
        didFinish = false
        groundedContacts = 0

        worldNode?.removeFromParent()
        worldNode = SKNode()
        worldNode.name = "world"
        addChild(worldNode)

        buildBackground()
        buildGroundAndPlatforms()
        buildApples()
        buildEnemy()
        buildGoal()
        buildPlayer()

        cameraNode.position = CGPoint(x: size.width / 2, y: size.height / 2)
    }

    private func buildBackground() {
        let sky = SKShapeNode(rectOf: CGSize(width: levelWidth + 400, height: size.height + 200))
        sky.fillColor = SKColor(red: 0.16, green: 0.24, blue: 0.38, alpha: 1)
        sky.strokeColor = .clear
        sky.position = CGPoint(x: levelWidth / 2, y: size.height / 2)
        sky.zPosition = -10
        worldNode.addChild(sky)
    }

    private func buildGroundAndPlatforms() {
        addSolid(
            size: CGSize(width: levelWidth, height: 48),
            at: CGPoint(x: levelWidth / 2, y: 40),
            color: SKColor(red: 0.28, green: 0.58, blue: 0.36, alpha: 1)
        )

        let platforms: [(CGSize, CGPoint)] = [
            (CGSize(width: 160, height: 28), CGPoint(x: 420, y: 180)),
            (CGSize(width: 180, height: 28), CGPoint(x: 720, y: 260)),
            (CGSize(width: 140, height: 28), CGPoint(x: 1020, y: 200)),
            (CGSize(width: 200, height: 28), CGPoint(x: 1380, y: 280)),
            (CGSize(width: 160, height: 28), CGPoint(x: 1680, y: 210)),
        ]

        for (platformSize, point) in platforms {
            addSolid(
                size: platformSize,
                at: point,
                color: SKColor(red: 0.35, green: 0.45, blue: 0.55, alpha: 1)
            )
        }
    }

    private func addSolid(size: CGSize, at position: CGPoint, color: SKColor) {
        let node = SKShapeNode(rectOf: size, cornerRadius: 6)
        node.fillColor = color
        node.strokeColor = .clear
        node.position = position
        node.physicsBody = SKPhysicsBody(rectangleOf: size)
        node.physicsBody?.isDynamic = false
        node.physicsBody?.friction = 0.8
        node.physicsBody?.categoryBitMask = Category.ground
        node.physicsBody?.collisionBitMask = Category.player | Category.enemy
        node.physicsBody?.contactTestBitMask = Category.player
        worldNode.addChild(node)
    }

    private func buildApples() {
        let spots: [CGPoint] = [
            CGPoint(x: 420, y: 230),
            CGPoint(x: 720, y: 310),
            CGPoint(x: 1020, y: 250),
            CGPoint(x: 1380, y: 330),
            CGPoint(x: 1680, y: 260),
            CGPoint(x: 900, y: 100),
        ]

        for spot in spots {
            let apple = SKShapeNode(circleOfRadius: 12)
            apple.name = "apple"
            apple.fillColor = SKColor(red: 0.90, green: 0.22, blue: 0.25, alpha: 1)
            apple.strokeColor = .clear
            apple.position = spot
            apple.physicsBody = SKPhysicsBody(circleOfRadius: 12)
            apple.physicsBody?.isDynamic = false
            apple.physicsBody?.categoryBitMask = Category.apple
            apple.physicsBody?.collisionBitMask = 0
            apple.physicsBody?.contactTestBitMask = Category.player
            worldNode.addChild(apple)
        }
    }

    private func buildEnemy() {
        let node = SKShapeNode(rectOf: CGSize(width: 40, height: 36), cornerRadius: 4)
        node.name = "enemy"
        node.fillColor = SKColor(red: 0.55, green: 0.20, blue: 0.65, alpha: 1)
        node.strokeColor = .clear
        node.position = CGPoint(x: 1100, y: 90)
        node.userData = NSMutableDictionary()
        node.userData?["dir"] = CGFloat(1)
        node.userData?["minX"] = CGFloat(980)
        node.userData?["maxX"] = CGFloat(1220)

        node.physicsBody = SKPhysicsBody(rectangleOf: CGSize(width: 40, height: 36))
        node.physicsBody?.allowsRotation = false
        node.physicsBody?.restitution = 0
        node.physicsBody?.friction = 0
        node.physicsBody?.categoryBitMask = Category.enemy
        node.physicsBody?.collisionBitMask = Category.ground
        node.physicsBody?.contactTestBitMask = Category.player
        worldNode.addChild(node)
        enemy = node
    }

    private func buildGoal() {
        let flag = SKShapeNode(rectOf: CGSize(width: 28, height: 90), cornerRadius: 4)
        flag.name = "goal"
        flag.fillColor = SKColor(red: 0.95, green: 0.85, blue: 0.25, alpha: 1)
        flag.strokeColor = .clear
        flag.position = CGPoint(x: 2050, y: 110)
        flag.physicsBody = SKPhysicsBody(rectangleOf: CGSize(width: 28, height: 90))
        flag.physicsBody?.isDynamic = false
        flag.physicsBody?.categoryBitMask = Category.goal
        flag.physicsBody?.collisionBitMask = 0
        flag.physicsBody?.contactTestBitMask = Category.player
        worldNode.addChild(flag)

        let label = SKLabelNode(fontNamed: "Menlo-Bold")
        label.text = "GOAL"
        label.fontSize = 14
        label.fontColor = .black
        label.verticalAlignmentMode = .center
        flag.addChild(label)
    }

    private func buildPlayer() {
        let node = SKShapeNode(rectOf: CGSize(width: 34, height: 46), cornerRadius: 6)
        node.name = "player"
        node.fillColor = SKColor(red: 0.95, green: 0.55, blue: 0.20, alpha: 1)
        node.strokeColor = .clear
        node.position = CGPoint(x: 120, y: 120)
        node.zPosition = 5
        node.physicsBody = SKPhysicsBody(rectangleOf: CGSize(width: 34, height: 46))
        node.physicsBody?.allowsRotation = false
        node.physicsBody?.restitution = 0
        node.physicsBody?.friction = 0.15
        node.physicsBody?.categoryBitMask = Category.player
        node.physicsBody?.collisionBitMask = Category.ground
        node.physicsBody?.contactTestBitMask = Category.ground | Category.apple | Category.enemy | Category.goal
        worldNode.addChild(node)
        player = node
    }

    private func updateEnemyPatrol() {
        guard let enemy, let body = enemy.physicsBody else { return }
        let dir = (enemy.userData?["dir"] as? CGFloat) ?? 1
        let minX = (enemy.userData?["minX"] as? CGFloat) ?? 900
        let maxX = (enemy.userData?["maxX"] as? CGFloat) ?? 1200
        body.velocity.dx = dir * 90

        if enemy.position.x <= minX {
            enemy.userData?["dir"] = CGFloat(1)
        } else if enemy.position.x >= maxX {
            enemy.userData?["dir"] = CGFloat(-1)
        }
    }

    private func jumpIfGrounded() {
        guard groundedContacts > 0, let body = player.physicsBody else { return }
        body.velocity.dy = 0
        body.applyImpulse(jumpImpulse)
    }

    // MARK: - Contacts

    func didBegin(_ contact: SKPhysicsContact) {
        handleContact(contact, began: true)
    }

    func didEnd(_ contact: SKPhysicsContact) {
        handleContact(contact, began: false)
    }

    private func handleContact(_ contact: SKPhysicsContact, began: Bool) {
        let mask = contact.bodyA.categoryBitMask | contact.bodyB.categoryBitMask

        if mask == Category.player | Category.ground {
            groundedContacts += began ? 1 : -1
            if groundedContacts < 0 { groundedContacts = 0 }
            return
        }

        guard began, session?.phase == .playing, !isDead, !didFinish else { return }

        if mask == Category.player | Category.apple {
            let appleNode = contact.bodyA.categoryBitMask == Category.apple ? contact.bodyA.node : contact.bodyB.node
            appleNode?.removeFromParent()
            Task { @MainActor in
                session?.addAppleScore(10)
            }
            return
        }

        if mask == Category.player | Category.goal {
            finishLevel()
            return
        }

        if mask == Category.player | Category.enemy {
            resolveEnemyContact(contact)
        }
    }

    private func resolveEnemyContact(_ contact: SKPhysicsContact) {
        guard let player, let enemyBody = (contact.bodyA.categoryBitMask == Category.enemy ? contact.bodyA : contact.bodyB).node else {
            return
        }

        let stomp = player.physicsBody!.velocity.dy < -40 && player.position.y > enemyBody.position.y + 10
        if stomp {
            enemyBody.removeFromParent()
            enemy = nil
            player.physicsBody?.velocity.dy = 280
            Task { @MainActor in
                session?.addStompScore(25)
            }
        } else {
            failLevel()
        }
    }

    private func failLevel() {
        guard !isDead, !didFinish else { return }
        isDead = true
        player?.physicsBody?.velocity = .zero
        Task { @MainActor in
            session?.fail()
        }
    }

    private func finishLevel() {
        guard !didFinish, !isDead else { return }
        didFinish = true
        player?.physicsBody?.velocity = .zero
        Task { @MainActor in
            let points = session?.score ?? 0
            session?.completeLevel()
            await gameCenter?.submitHighScore(points)
        }
    }
}

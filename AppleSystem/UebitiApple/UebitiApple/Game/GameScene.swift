import SpriteKit
import UIKit

/// Playable MVP level: walk / jump / collect apples / stomp enemy / reach goal.
/// Uses curated Pixel Adventure textures from `Assets.xcassets` (see `AppleSystem/GameAssets`).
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
    private var player: SKSpriteNode!
    private var cameraNode: SKCameraNode!
    private var enemy: SKSpriteNode?
    private var groundedContacts = 0
    private var isDead = false
    private var didFinish = false
    private var lastSeed = -1
    private var facingRight = true
    private var playerAnimKey = ""
    private let playerSpeed: CGFloat = 260
    private let jumpImpulse = CGVector(dx: 0, dy: 520)
    private let levelWidth: CGFloat = 2200

    private let playerFrame = CGSize(width: 32, height: 32)
    private let enemyFrame = CGSize(width: 36, height: 30)
    private let appleFrame = CGSize(width: 32, height: 32)

    private lazy var playerIdleFrames: [SKTexture] = {
        guard let sheet = SpriteSheet.texture(named: "PlayerIdle") else { return [] }
        return SpriteSheet.frames(from: sheet, frameSize: playerFrame)
    }()

    private lazy var playerRunFrames: [SKTexture] = {
        guard let sheet = SpriteSheet.texture(named: "PlayerRun") else { return [] }
        return SpriteSheet.frames(from: sheet, frameSize: playerFrame)
    }()

    private lazy var playerJumpTexture: SKTexture? = SpriteSheet.texture(named: "PlayerJump")
    private lazy var playerFallTexture: SKTexture? = SpriteSheet.texture(named: "PlayerFall")

    private lazy var appleFrames: [SKTexture] = {
        guard let sheet = SpriteSheet.texture(named: "Apple") else { return [] }
        return SpriteSheet.frames(from: sheet, frameSize: appleFrame)
    }()

    private lazy var enemyWalkFrames: [SKTexture] = {
        guard let sheet = SpriteSheet.texture(named: "EnemyWalk") else { return [] }
        return SpriteSheet.frames(from: sheet, frameSize: enemyFrame)
    }()

    private lazy var enemyIdleFrames: [SKTexture] = {
        guard let sheet = SpriteSheet.texture(named: "EnemyIdle") else { return [] }
        return SpriteSheet.frames(from: sheet, frameSize: enemyFrame)
    }()

    override func didMove(to view: SKView) {
        backgroundColor = SKColor(red: 0.45, green: 0.72, blue: 0.95, alpha: 1)
        physicsWorld.gravity = CGVector(dx: 0, dy: -14)
        physicsWorld.contactDelegate = self
        anchorPoint = CGPoint(x: 0.5, y: 0.5)
        // Keep authored landscape size; do not let SKView reshape physics mid-rotation.
        scaleMode = .aspectFill

        cameraNode = SKCameraNode()
        camera = cameraNode
        addChild(cameraNode)

        rebuildLevelIfNeeded(force: true)
    }

    override func didChangeSize(_ oldSize: CGSize) {
        guard cameraNode != nil else { return }
        // Prefer landscape metrics even if a transient portrait bounds arrives.
        let viewHeight = landscapeHeight
        cameraNode.position.y = viewHeight / 2
    }

    /// Logical playfield height in landscape (ignores transient portrait view bounds).
    private var landscapeHeight: CGFloat {
        max(min(size.width, size.height), 320)
    }

    private var landscapeWidth: CGFloat {
        max(max(size.width, size.height), 568)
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

        updatePlayerAnimation(axis: axis)

        let viewWidth = landscapeWidth
        let viewHeight = landscapeHeight
        let camX = min(max(player.position.x, viewWidth / 2), levelWidth - viewWidth / 2)
        cameraNode.position = CGPoint(x: camX, y: viewHeight / 2)

        // Kill if below world floor or below the visible camera bottom (catches tunneling).
        let cameraBottom = cameraNode.position.y - viewHeight / 2
        if player.position.y < -40 || player.position.y < cameraBottom - 60 {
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
        facingRight = true
        playerAnimKey = ""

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

        cameraNode.position = CGPoint(x: landscapeWidth / 2, y: landscapeHeight / 2)
    }

    private func buildBackground() {
        if let sky = SpriteSheet.texture(named: "BackSky") {
            let node = SKSpriteNode(texture: sky, size: CGSize(width: levelWidth + 400, height: size.height + 200))
            node.position = CGPoint(x: levelWidth / 2, y: size.height / 2)
            node.zPosition = -20
            worldNode.addChild(node)
        } else if let tile = SpriteSheet.texture(named: "SkyBlue") {
            let node = SKSpriteNode(texture: tile, size: CGSize(width: levelWidth + 400, height: size.height + 200))
            node.position = CGPoint(x: levelWidth / 2, y: size.height / 2)
            node.zPosition = -20
            worldNode.addChild(node)
        } else {
            let sky = SKShapeNode(rectOf: CGSize(width: levelWidth + 400, height: size.height + 200))
            sky.fillColor = SKColor(red: 0.45, green: 0.72, blue: 0.95, alpha: 1)
            sky.strokeColor = .clear
            sky.position = CGPoint(x: levelWidth / 2, y: size.height / 2)
            sky.zPosition = -20
            worldNode.addChild(sky)
        }
    }

    private func buildGroundAndPlatforms() {
        addSolid(
            size: CGSize(width: levelWidth, height: 48),
            at: CGPoint(x: levelWidth / 2, y: 40)
        )

        let platforms: [(CGSize, CGPoint)] = [
            (CGSize(width: 160, height: 28), CGPoint(x: 420, y: 180)),
            (CGSize(width: 180, height: 28), CGPoint(x: 720, y: 260)),
            (CGSize(width: 140, height: 28), CGPoint(x: 1020, y: 200)),
            (CGSize(width: 200, height: 28), CGPoint(x: 1380, y: 280)),
            (CGSize(width: 160, height: 28), CGPoint(x: 1680, y: 210)),
        ]

        for (platformSize, point) in platforms {
            addSolid(size: platformSize, at: point)
        }
    }

    private func addSolid(size: CGSize, at position: CGPoint) {
        let texture = SpriteSheet.texture(named: "TileGrass") ?? SpriteSheet.texture(named: "TileDirt")
        let node: SKSpriteNode
        if let texture {
            node = SKSpriteNode(texture: texture, size: size)
        } else {
            node = SKSpriteNode(color: SKColor(red: 0.28, green: 0.58, blue: 0.36, alpha: 1), size: size)
        }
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

        let displaySize = CGSize(width: 36, height: 36)
        for spot in spots {
            let apple: SKSpriteNode
            if let first = appleFrames.first {
                apple = SKSpriteNode(texture: first, size: displaySize)
                SpriteSheet.animate(apple, textures: appleFrames, timePerFrame: 0.08, key: "spin")
            } else {
                apple = SKSpriteNode(color: SKColor(red: 0.90, green: 0.22, blue: 0.25, alpha: 1), size: displaySize)
            }
            apple.name = "apple"
            apple.position = spot
            apple.physicsBody = SKPhysicsBody(circleOfRadius: displaySize.width * 0.35)
            apple.physicsBody?.isDynamic = false
            apple.physicsBody?.categoryBitMask = Category.apple
            apple.physicsBody?.collisionBitMask = 0
            apple.physicsBody?.contactTestBitMask = Category.player
            worldNode.addChild(apple)
        }
    }

    private func buildEnemy() {
        let displaySize = CGSize(width: 48, height: 40)
        let frames = enemyWalkFrames.isEmpty ? enemyIdleFrames : enemyWalkFrames
        let node: SKSpriteNode
        if let first = frames.first {
            node = SKSpriteNode(texture: first, size: displaySize)
            SpriteSheet.animate(node, textures: frames, timePerFrame: 0.1, key: "walk")
        } else {
            node = SKSpriteNode(color: SKColor(red: 0.55, green: 0.20, blue: 0.65, alpha: 1), size: displaySize)
        }
        node.name = "enemy"
        node.position = CGPoint(x: 1100, y: 90)
        EnemyPatrol.write(dir: 1, minX: 980, maxX: 1220, to: node)

        node.physicsBody = SKPhysicsBody(rectangleOf: CGSize(width: 40, height: 32))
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
        let flag = SKSpriteNode(color: SKColor(red: 0.95, green: 0.85, blue: 0.25, alpha: 1), size: CGSize(width: 28, height: 90))
        flag.name = "goal"
        flag.position = CGPoint(x: 2050, y: 110)
        flag.physicsBody = SKPhysicsBody(rectangleOf: flag.size)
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
        let displaySize = CGSize(width: 42, height: 42)
        let node: SKSpriteNode
        if let first = playerIdleFrames.first {
            node = SKSpriteNode(texture: first, size: displaySize)
            SpriteSheet.animate(node, textures: playerIdleFrames, timePerFrame: 0.12, key: "anim")
        } else {
            node = SKSpriteNode(color: SKColor(red: 0.95, green: 0.55, blue: 0.20, alpha: 1), size: displaySize)
        }
        node.name = "player"
        node.position = CGPoint(x: 120, y: 120)
        node.zPosition = 5
        node.physicsBody = SKPhysicsBody(rectangleOf: CGSize(width: 28, height: 36))
        node.physicsBody?.allowsRotation = false
        node.physicsBody?.restitution = 0
        node.physicsBody?.friction = 0.15
        node.physicsBody?.categoryBitMask = Category.player
        node.physicsBody?.collisionBitMask = Category.ground
        node.physicsBody?.contactTestBitMask = Category.ground | Category.apple | Category.enemy | Category.goal
        worldNode.addChild(node)
        player = node
    }

    private func updatePlayerAnimation(axis: CGFloat) {
        guard let player, let body = player.physicsBody else { return }

        if abs(axis) > 0.1 {
            facingRight = axis > 0
        }
        player.xScale = abs(player.xScale) * (facingRight ? 1 : -1)

        let grounded = groundedContacts > 0
        if !grounded {
            let airKey = body.velocity.dy >= 0 ? "jump" : "fall"
            if playerAnimKey != airKey {
                playerAnimKey = airKey
                player.removeAction(forKey: "anim")
                player.texture = body.velocity.dy >= 0 ? playerJumpTexture : playerFallTexture
            }
            return
        }

        if abs(axis) > 0.1, !playerRunFrames.isEmpty {
            guard playerAnimKey != "run" else { return }
            playerAnimKey = "run"
            SpriteSheet.animate(player, textures: playerRunFrames, timePerFrame: 0.07, key: "anim")
        } else if !playerIdleFrames.isEmpty {
            guard playerAnimKey != "idle" else { return }
            playerAnimKey = "idle"
            SpriteSheet.animate(player, textures: playerIdleFrames, timePerFrame: 0.12, key: "anim")
        }
    }

    private func updateEnemyPatrol() {
        guard let enemy, let body = enemy.physicsBody else { return }
        var patrol = EnemyPatrol.read(from: enemy)
        body.velocity.dx = patrol.dir * 90
        enemy.xScale = abs(enemy.xScale) * (patrol.dir >= 0 ? -1 : 1)

        if enemy.position.x <= patrol.minX {
            patrol.dir = 1
            EnemyPatrol.write(patrol, to: enemy)
        } else if enemy.position.x >= patrol.maxX {
            patrol.dir = -1
            EnemyPatrol.write(patrol, to: enemy)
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
            session?.addAppleScore(10)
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
        guard
            let player,
            let playerBody = player.physicsBody,
            let enemyBody = (contact.bodyA.categoryBitMask == Category.enemy ? contact.bodyA : contact.bodyB).node
        else {
            return
        }

        let stomp = playerBody.velocity.dy < -40 && player.position.y > enemyBody.position.y + 10
        if stomp {
            enemyBody.removeFromParent()
            enemy = nil
            playerBody.velocity.dy = 280
            session?.addStompScore(25)
        } else {
            failLevel()
        }
    }

    private func failLevel() {
        guard !isDead, !didFinish else { return }
        isDead = true
        player?.physicsBody?.velocity = .zero
        player?.physicsBody?.isDynamic = false
        // Call synchronously — SKView runs on main; async Task could drop the overlay.
        session?.fail()
    }

    private func finishLevel() {
        guard !didFinish, !isDead else { return }
        didFinish = true
        player?.physicsBody?.velocity = .zero
        player?.physicsBody?.isDynamic = false
        let points = session?.score ?? 0
        session?.completeLevel()
        Task { @MainActor in
            await gameCenter?.submitHighScore(points)
        }
    }
}

/// Typed view over SpriteKit `userData` for enemy patrol (avoids raw dictionary casts at call sites).
private struct EnemyPatrol {
    var dir: CGFloat
    var minX: CGFloat
    var maxX: CGFloat

    private static let dirKey = "dir"
    private static let minXKey = "minX"
    private static let maxXKey = "maxX"

    static func write(_ patrol: EnemyPatrol, to node: SKNode) {
        write(dir: patrol.dir, minX: patrol.minX, maxX: patrol.maxX, to: node)
    }

    static func write(dir: CGFloat, minX: CGFloat, maxX: CGFloat, to node: SKNode) {
        let data = node.userData ?? NSMutableDictionary()
        data[dirKey] = dir
        data[minXKey] = minX
        data[maxXKey] = maxX
        node.userData = data
    }

    static func read(from node: SKNode) -> EnemyPatrol {
        let data = node.userData
        return EnemyPatrol(
            dir: (data?[dirKey] as? CGFloat) ?? 1,
            minX: (data?[minXKey] as? CGFloat) ?? 900,
            maxX: (data?[maxXKey] as? CGFloat) ?? 1200
        )
    }
}

import SpriteKit

/// Horizontal strip spritesheet helpers for Pixel Adventure–style PNGs in the asset catalog.
enum SpriteSheet {
    static func texture(named name: String) -> SKTexture? {
        let texture = SKTexture(imageNamed: name)
        // Empty 1×1 placeholder means the catalog entry was missing.
        guard texture.size().width > 1, texture.size().height > 1 else { return nil }
        texture.filteringMode = .nearest
        return texture
    }

    /// Slice a horizontal strip into equal frames of `frameSize`.
    static func frames(from sheet: SKTexture, frameSize: CGSize) -> [SKTexture] {
        let size = sheet.size()
        guard size.width > 0, size.height > 0, frameSize.width > 0 else { return [sheet] }

        let count = max(1, Int((size.width / frameSize.width).rounded(.down)))
        var frames: [SKTexture] = []
        frames.reserveCapacity(count)

        for index in 0..<count {
            let rect = CGRect(
                x: CGFloat(index) * frameSize.width / size.width,
                y: 0,
                width: frameSize.width / size.width,
                height: frameSize.height / size.height
            )
            let frame = SKTexture(rect: rect, in: sheet)
            frame.filteringMode = .nearest
            frames.append(frame)
        }
        return frames
    }

    static func animate(
        _ node: SKSpriteNode,
        textures: [SKTexture],
        timePerFrame: TimeInterval,
        key: String
    ) {
        guard !textures.isEmpty else { return }
        if textures.count == 1 {
            node.removeAction(forKey: key)
            node.texture = textures[0]
            return
        }
        let action = SKAction.repeatForever(
            SKAction.animate(with: textures, timePerFrame: timePerFrame)
        )
        node.run(action, withKey: key)
    }
}

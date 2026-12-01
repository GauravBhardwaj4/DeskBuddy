import SpriteKit
import AppKit

/// A rounded speech bubble with a soft drop shadow and a pop-in animation.
final class SpeechBubble: SKNode {
    private let shadowShape = SKShapeNode()
    private let background = SKShapeNode()
    private let tail = SKShapeNode()
    private let label = SKLabelNode()

    override init() {
        super.init()
        let ink = SKColor(red: 0.16, green: 0.16, blue: 0.2, alpha: 1)
        label.fontName = "AvenirNext-DemiBold"
        label.fontSize = 13
        label.fontColor = ink
        label.numberOfLines = 2
        label.preferredMaxLayoutWidth = 168
        label.verticalAlignmentMode = .center
        label.horizontalAlignmentMode = .center
        label.zPosition = 3

        shadowShape.fillColor = SKColor.black.withAlphaComponent(0.12)
        shadowShape.strokeColor = .clear
        for s in [background, tail] {
            s.fillColor = .white
            s.strokeColor = SKColor(red: 0.86, green: 0.85, blue: 0.9, alpha: 1)
            s.lineWidth = 1.2
        }
        tail.zPosition = 1
        background.zPosition = 1
        let tailPath = CGMutablePath()
        tailPath.move(to: CGPoint(x: -7, y: 1)); tailPath.addLine(to: CGPoint(x: 0, y: -9)); tailPath.addLine(to: CGPoint(x: 7, y: 1))
        tail.path = tailPath
        // Hide the seam between bubble and tail.
        let cover = SKShapeNode(rectOf: CGSize(width: 12, height: 3))
        cover.fillColor = .white; cover.strokeColor = .clear
        cover.position = CGPoint(x: 0, y: 1.5); cover.zPosition = 2

        addChild(shadowShape); addChild(background); addChild(tail); addChild(cover); addChild(label)
        alpha = 0
        zPosition = 50
    }

    required init?(coder aDecoder: NSCoder) { fatalError("init(coder:) is not supported") }

    func show(_ text: String, duration: TimeInterval = 3.2) {
        removeAllActions()
        label.text = text
        let f = label.frame
        let w = max(60, f.width + 28)
        let h = f.height + 20
        let rect = CGRect(x: -w / 2, y: 0, width: w, height: h)
        background.path = CGPath(roundedRect: rect, cornerWidth: 14, cornerHeight: 14, transform: nil)
        shadowShape.path = CGPath(roundedRect: rect.offsetBy(dx: 0, dy: -2.5), cornerWidth: 14, cornerHeight: 14, transform: nil)
        label.position = CGPoint(x: 0, y: h / 2)
        setScale(0.7)
        alpha = 0
        let pop = SKAction.group([.fadeIn(withDuration: 0.15), {
            let s = SKAction.scale(to: 1, duration: 0.25); s.timingMode = .easeOut; return s
        }()])
        run(.sequence([pop, .wait(forDuration: duration), .fadeOut(withDuration: 0.3)]), withKey: "show")
    }
}

final class PetScene: SKScene {
    static let designSize = CGSize(width: 240, height: 240)
    /// Y of the character's feet inside the scene.
    static let feetY: CGFloat = 30

    let panda = PandaCharacter()
    private let bubble = SpeechBubble()
    private var lastTime: TimeInterval = 0

    var onTick: ((TimeInterval) -> Void)?
    var onMouseDown: (() -> Void)?
    var onMouseDragged: (() -> Void)?
    var onMouseUp: (() -> Void)?
    var onRightMouseDown: ((NSEvent) -> Void)?

    override init(size: CGSize) {
        super.init(size: size)
        scaleMode = .aspectFit
        anchorPoint = .zero
        backgroundColor = .clear
        panda.position = CGPoint(x: size.width / 2, y: Self.feetY)
        addChild(panda)
        bubble.position = CGPoint(x: size.width / 2, y: 186)
        addChild(bubble)
    }

    required init?(coder aDecoder: NSCoder) { fatalError("init(coder:) is not supported") }

    func say(_ text: String, duration: TimeInterval = 3.2) { bubble.show(text, duration: duration) }

    override func update(_ currentTime: TimeInterval) {
        let dt = lastTime == 0 ? 1.0 / 60 : min(currentTime - lastTime, 0.1)
        lastTime = currentTime
        panda.update(dt)
        onTick?(dt)
    }

    override func mouseDown(with event: NSEvent) { onMouseDown?() }
    override func mouseDragged(with event: NSEvent) { onMouseDragged?() }
    override func mouseUp(with event: NSEvent) { onMouseUp?() }
    override func rightMouseDown(with event: NSEvent) { onRightMouseDown?(event) }
}

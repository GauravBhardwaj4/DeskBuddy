import SpriteKit
import DeskBuddyCore
/// A fully procedural panda: every part is a vector shape, so it stays crisp on Retina
/// displays at any size and needs no bitmap assets.
///
/// Node hierarchy (feet at local y = 0):
///   self ─ shadow
///        └ flipper (facing)  └ bodyGroup (squash/stretch/bob)
///                               ├ hipL/hipR (legs, pivot at hip)
///                               ├ torso, armL/armR (pivot at shoulder)
///                               └ head ─ ears, face, blush, patches, blinkNode▸eyes▸pupils, nose, mouth
final class PandaCharacter: SKNode {
    enum Food { case chilli, popcorn, bambooSticks }
    enum MouthShape { case smile, open, small, flat, sleepy }
    // MARK: Palette
    private static let ink = SKColor(red: 0.12, green: 0.12, blue: 0.15, alpha: 1)
    private static let cream = SKColor(red: 0.99, green: 0.98, blue: 0.95, alpha: 1)
    private static let outline = SKColor(red: 0.84, green: 0.81, blue: 0.78, alpha: 1)
    private static let blushColor = SKColor(red: 1.0, green: 0.60, blue: 0.68, alpha: 1)
    private static let heartColor = SKColor(red: 1.0, green: 0.42, blue: 0.58, alpha: 1)
    // MARK: Nodes
    private let shadow = SKNode()
    private let flipper = SKNode()
    private let bodyGroup = SKNode()
    private let hipL = SKNode(), hipR = SKNode()
    private let armL = SKNode(), armR = SKNode()
    private let head = SKNode()
    private let blinkNode = SKNode()
    private let eyes = SKNode()
    private let pupilL = SKNode(), pupilR = SKNode()
    private let mouth = SKShapeNode()
    private var blushNodes: [SKShapeNode] = []
    private let headRest = CGPoint(x: 0, y: 96)
    private let armRestL: CGFloat = -0.14
    private let armRestR: CGFloat = 0.14
    // MARK: State
    private(set) var facingRight = true
    /// Where the eyes should look because of the real mouse cursor (-1...1 each axis).
    var cursorLook = CGVector.zero
    private var animLook = CGVector.zero
    private var look = CGVector.zero
    private var blinkEnabled = true
    private var blinkTimer: TimeInterval = 2
    // MARK: Init
    override init() {
        super.init()
        build()
        resetPose()
    }
    required init?(coder aDecoder: NSCoder) { fatalError("init(coder:) is not supported") }
    // MARK: Construction
    private static func ellipse(_ w: CGFloat, _ h: CGFloat, fill: SKColor,
                                stroke: SKColor = .clear, line: CGFloat = 0) -> SKShapeNode {
        let n = SKShapeNode(ellipseOf: CGSize(width: w, height: h))
        n.fillColor = fill
        n.strokeColor = stroke
        n.lineWidth = line
        return n
    }
    private func build() {
        // Soft contact shadow (two stacked translucent ellipses fake a blur cheaply).
        shadow.addChild(Self.ellipse(104, 18, fill: SKColor.black.withAlphaComponent(0.07)))
        shadow.addChild(Self.ellipse(76, 12, fill: SKColor.black.withAlphaComponent(0.11)))
        addChild(shadow)
        addChild(flipper)
        flipper.addChild(bodyGroup)
        // Legs
        for (hip, x) in [(hipL, CGFloat(-22)), (hipR, CGFloat(22))] {
            hip.position = CGPoint(x: x, y: 24)
            let foot = Self.ellipse(30, 26, fill: Self.ink)
            foot.position = CGPoint(x: 0, y: -12)
            hip.addChild(foot)
            bodyGroup.addChild(hip)
        }
        // Torso
        let torso = Self.ellipse(82, 74, fill: Self.cream, stroke: Self.outline, line: 1.5)
        torso.position = CGPoint(x: 0, y: 42)
        torso.zPosition = 1
        bodyGroup.addChild(torso)
        // Arms
        for (arm, x) in [(armL, CGFloat(-40)), (armR, CGFloat(40))] {
            arm.position = CGPoint(x: x, y: 64)
            arm.zPosition = 2
            let limb = Self.ellipse(23, 44, fill: Self.ink)
            limb.position = CGPoint(x: 0, y: -16)
            arm.addChild(limb)
            bodyGroup.addChild(arm)
        }
        // Head
        head.position = headRest
        head.zPosition = 3
        bodyGroup.addChild(head)
        for x in [CGFloat(-40), CGFloat(40)] {
            let ear = Self.ellipse(30, 30, fill: Self.ink)
            ear.position = CGPoint(x: x, y: 35)
            ear.zPosition = -1
            head.addChild(ear)
        }
        head.addChild(Self.ellipse(108, 92, fill: Self.cream, stroke: Self.outline, line: 1.5))
        for x in [CGFloat(-38), CGFloat(38)] {
            let b = Self.ellipse(16, 10, fill: Self.blushColor)
            b.alpha = 0.55
            b.position = CGPoint(x: x, y: -15)
            b.zPosition = 0.5
            blushNodes.append(b)
            head.addChild(b)
        }
        for (x, rot) in [(CGFloat(-25), CGFloat(-0.45)), (CGFloat(25), CGFloat(0.45))] {
            let patch = Self.ellipse(25, 31, fill: Self.ink)
            patch.position = CGPoint(x: x, y: -3)
            patch.zRotation = rot
            patch.zPosition = 1
            head.addChild(patch)
        }
        blinkNode.position = CGPoint(x: 0, y: -3)
        blinkNode.zPosition = 2
        head.addChild(blinkNode)
        blinkNode.addChild(eyes)
        for (x, pupil) in [(CGFloat(-24), pupilL), (CGFloat(24), pupilR)] {
            let eye = SKNode()
            eye.position = CGPoint(x: x, y: 0)
            eye.addChild(Self.ellipse(16, 17, fill: .white))
            pupil.addChild(Self.ellipse(10, 10, fill: Self.ink))
            let hl1 = Self.ellipse(4.2, 4.2, fill: .white); hl1.position = CGPoint(x: 1.8, y: 2.2)
            let hl2 = Self.ellipse(2.0, 2.0, fill: .white); hl2.position = CGPoint(x: -1.8, y: -2.0)
            pupil.addChild(hl1)
            pupil.addChild(hl2)
            eye.addChild(pupil)
            eyes.addChild(eye)
        }
        let nose = Self.ellipse(14, 9, fill: Self.ink)
        nose.position = CGPoint(x: 0, y: -16)
        nose.zPosition = 2
        head.addChild(nose)
        mouth.position = CGPoint(x: 0, y: -22)
        mouth.zPosition = 2
        mouth.lineCap = .round
        head.addChild(mouth)
    }
    // MARK: Public API
    func setFacing(right: Bool) {
        facingRight = right
        flipper.xScale = right ? 1 : -1
    }
    /// Screen-space rect (in scene coordinates) that should capture mouse clicks.
    var hitRect: CGRect {
        guard let scene = scene else { return .zero }
        let f = bodyGroup.calculateAccumulatedFrame()
        let a = flipper.convert(CGPoint(x: f.minX, y: f.minY), to: scene)
        let b = flipper.convert(CGPoint(x: f.maxX, y: f.maxY), to: scene)
        return CGRect(x: min(a.x, b.x), y: min(a.y, b.y),
                      width: abs(a.x - b.x), height: abs(a.y - b.y)).insetBy(dx: -4, dy: -4)
    }
    func update(_ dt: TimeInterval) {
        // Smooth eye tracking.
        let target = CGVector(dx: cursorLook.dx + animLook.dx, dy: cursorLook.dy + animLook.dy)
        let k = CGFloat(min(1, dt * 9))
        look.dx += (target.dx - look.dx) * k
        look.dy += (target.dy - look.dy) * k
        let sign: CGFloat = facingRight ? 1 : -1   // pupils live inside the flipped node
        let p = CGPoint(x: max(-1, min(1, look.dx)) * 2.8 * sign, y: max(-1, min(1, look.dy)) * 2.4)
        pupilL.position = p
        pupilR.position = p
        // Shadow shrinks as the body leaves the ground.
        let h = max(0, bodyGroup.position.y)
        shadow.setScale(max(0.6, 1 - h / 170))
        shadow.alpha = max(0.5, 1 - h / 200)
        // Natural blinking at irregular intervals, sometimes a quick double blink.
        if blinkEnabled {
            blinkTimer -= dt
            if blinkTimer <= 0 {
                blink(double: Double.random(in: 0...1) < 0.2)
                blinkTimer = Double.random(in: 2.2...5.5)
            }
        }
    }
    func play(_ activity: Activity) {
        resetPose()
        switch activity {
        case .idle: animateIdleVariety()
        case .walk: animateGait(period: 0.56, swing: 0.5, bob: 4, lean: 0)
        case .run: animateGait(period: 0.32, swing: 0.8, bob: 8, lean: -0.13)
        case .jump: animateJump()
        case .sleep: animateSleep()
        case .wakeUp: animateWakeUp()
        case .yawn: animateYawn()
        case .stretch: animateStretch()
        case .wave: animateWave()
        case .dance: animateDance()
        case .laugh: animateLaugh()
        case .lookAround: animateLookAround()
        case .blowHearts: animateBlowHearts()
        case .petted: animatePetted()
        case .dragged: animateDragged()
        case .falling: animateFalling()
        case .land: animateLand()
        }
    }
    // MARK: Pose helpers
    private func e(_ a: SKAction, _ m: SKActionTimingMode = .easeInEaseOut) -> SKAction {
        a.timingMode = m
        return a
    }
    private func rot(_ angle: CGFloat, _ d: TimeInterval) -> SKAction {
        e(SKAction.rotate(toAngle: angle, duration: d, shortestUnitArc: false))
    }
    private func blink(double: Bool) {
        guard blinkNode.action(forKey: "blink") == nil else { return }
        let once = SKAction.sequence([.scaleY(to: 0.1, duration: 0.07), .scaleY(to: 1, duration: 0.1)])
        blinkNode.run(double ? .sequence([once, .wait(forDuration: 0.08), once]) : once, withKey: "blink")
    }
    private func setMouth(_ shape: MouthShape) {
        let p = CGMutablePath()
        let dark = SKColor(red: 0.55, green: 0.15, blue: 0.22, alpha: 1)
        mouth.strokeColor = Self.ink
        switch shape {
        case .smile:
            p.move(to: CGPoint(x: -7, y: 0))
            p.addQuadCurve(to: CGPoint(x: 7, y: 0), control: CGPoint(x: 0, y: -8))
            mouth.fillColor = .clear; mouth.lineWidth = 2.4
        case .open:
            p.addEllipse(in: CGRect(x: -6.5, y: -11, width: 13, height: 12))
            mouth.fillColor = dark; mouth.lineWidth = 1.5
        case .small:
            p.addEllipse(in: CGRect(x: -3.5, y: -7, width: 7, height: 8))
            mouth.fillColor = dark; mouth.lineWidth = 1.5
        case .flat:
            p.move(to: CGPoint(x: -5, y: -2)); p.addLine(to: CGPoint(x: 5, y: -2))
            mouth.fillColor = .clear; mouth.lineWidth = 2.2
        case .sleepy:
            p.move(to: CGPoint(x: -4, y: -1))
            p.addQuadCurve(to: CGPoint(x: 4, y: -1), control: CGPoint(x: 0, y: -4))
            mouth.fillColor = .clear; mouth.lineWidth = 2
        }
        mouth.path = p
    }
    private func resetPose() {
        blinkNode.removeAllActions()
        blinkNode.yScale = 1
        for parent in [bodyGroup, head, armL, armR] {
            parent.children.filter { $0.name == "activityProp" }.forEach { $0.removeFromParent() }
        }
        for n in [bodyGroup, head, armL, armR, hipL, hipR, eyes, mouth] { n.removeAllActions() }
        removeAllActions()
        bodyGroup.position = .zero
        bodyGroup.setScale(1)
        bodyGroup.zRotation = 0
        head.position = headRest
        head.zRotation = 0
        head.setScale(1)
        armL.zRotation = armRestL; armL.zPosition = 2
        armR.zRotation = armRestR; armR.zPosition = 2
        hipL.zRotation = 0; hipR.zRotation = 0
        eyes.setScale(1)
        mouth.setScale(1)
        setMouth(.smile)
        blushNodes.forEach { $0.fillColor = Self.blushColor; $0.alpha = 0.55 }
        animLook = .zero
        blinkEnabled = true
    }
    private func forever(_ steps: [SKAction]) -> SKAction { .repeatForever(.sequence(steps)) }
    // MARK: Animations
    private func animateIdle() {
        let d = 1.1
        bodyGroup.run(forever([
            e(.group([.scaleY(to: 1.025, duration: d), .scaleX(to: 0.99, duration: d)])),
            e(.group([.scaleY(to: 1.0, duration: d), .scaleX(to: 1.0, duration: d)])),
        ]))
        head.run(forever([e(.moveBy(x: 0, y: 1.5, duration: d)), e(.moveBy(x: 0, y: -1.5, duration: d))]))
        armL.run(forever([rot(armRestL - 0.06, 1.4), rot(armRestL + 0.05, 1.4)]))
        armR.run(forever([rot(armRestR + 0.06, 1.4), rot(armRestR - 0.05, 1.4)]))
    }
    private func animateGait(period: TimeInterval, swing: CGFloat, bob: CGFloat, lean: CGFloat) {
        let half = period / 2
        hipL.run(forever([rot(swing, half), rot(-swing, half)]))
        hipR.run(forever([rot(-swing, half), rot(swing, half)]))
        armL.run(forever([rot(armRestL - swing * 0.8, half), rot(armRestL + swing * 0.8, half)]))
        armR.run(forever([rot(armRestR + swing * 0.8, half), rot(armRestR - swing * 0.8, half)]))
        bodyGroup.run(forever([e(.moveBy(x: 0, y: bob, duration: half / 2), .easeOut),
                               e(.moveBy(x: 0, y: -bob, duration: half / 2), .easeIn)]))
        bodyGroup.zRotation = lean
        bodyGroup.run(forever([rot(lean + 0.04, half), rot(lean - 0.04, half)]))
        head.run(forever([e(.moveBy(x: 0, y: 2, duration: half)), e(.moveBy(x: 0, y: -2, duration: half))]))
        if lean != 0 { setMouth(.open) }
    }
    private func animateJump() {
        let up: CGFloat = 62
        bodyGroup.run(.sequence([
            e(.group([.scaleX(to: 1.15, duration: 0.2), .scaleY(to: 0.82, duration: 0.2)])),   // anticipation
            .group([e(.scaleX(to: 0.88, duration: 0.3)), e(.scaleY(to: 1.18, duration: 0.3)),
                    e(.moveBy(x: 0, y: up, duration: 0.3), .easeOut),
                    .run { [weak self] in self?.setMouth(.open) }]),                            // launch
            .group([e(.scaleX(to: 1, duration: 0.28)), e(.scaleY(to: 1, duration: 0.28)),
                    e(.moveBy(x: 0, y: -up, duration: 0.28), .easeIn)]),                        // fall
            e(.group([.scaleX(to: 1.18, duration: 0.1), .scaleY(to: 0.8, duration: 0.1)])),    // impact
            .run { [weak self] in self?.setMouth(.smile) },
            e(.group([.scaleX(to: 1, duration: 0.2), .scaleY(to: 1, duration: 0.2)])),         // recover
        ]))
        armL.run(.sequence([rot(-2.5, 0.25), .wait(forDuration: 0.6), rot(armRestL, 0.3)]))
        armR.run(.sequence([rot(2.5, 0.25), .wait(forDuration: 0.6), rot(armRestR, 0.3)]))
    }
    private func animateSleep() {
        blinkEnabled = false
        let slump = CGPoint(x: headRest.x + 3, y: headRest.y - 12)
        head.run(e(.group([.rotate(toAngle: 0.2, duration: 0.9), .move(to: slump, duration: 0.9)])))
        eyes.run(e(.scaleY(to: 0.08, duration: 0.6)))
        mouth.run(.sequence([.wait(forDuration: 0.5), .run { [weak self] in self?.setMouth(.sleepy) }]))
        bodyGroup.run(forever([e(.group([.scaleY(to: 1.04, duration: 1.8), .scaleX(to: 0.99, duration: 1.8)])),
                               e(.group([.scaleY(to: 1.0, duration: 1.8), .scaleX(to: 1.0, duration: 1.8)]))]))
        armL.run(rot(armRestL + 0.12, 0.8))
        armR.run(rot(armRestR - 0.12, 0.8))
        run(forever([.wait(forDuration: 1.5), .run { [weak self] in self?.spawnZ() }]), withKey: "zzz")
    }
    private func animateWakeUp() {
        blinkEnabled = false
        head.zRotation = 0.2
        head.position = CGPoint(x: headRest.x + 3, y: headRest.y - 12)
        eyes.yScale = 0.08
        setMouth(.sleepy)
        eyes.run(.sequence([.wait(forDuration: 0.4), e(.scaleY(to: 1.0, duration: 0.5)),
                            .run { [weak self] in self?.blinkEnabled = true }]))
        head.run(.sequence([.wait(forDuration: 0.2),
                            e(.group([.rotate(toAngle: 0, duration: 0.8), .move(to: headRest, duration: 0.8)]))]))
        armL.run(.sequence([.wait(forDuration: 0.5), rot(-2.5, 0.4), .wait(forDuration: 0.3), rot(armRestL, 0.4)]))
        armR.run(.sequence([.wait(forDuration: 0.5), rot(2.5, 0.4), .wait(forDuration: 0.3), rot(armRestR, 0.4)]))
        mouth.run(.sequence([.wait(forDuration: 0.7), .run { [weak self] in self?.setMouth(.open) },
                             .wait(forDuration: 0.6), .run { [weak self] in self?.setMouth(.smile) }]))
        bodyGroup.run(.sequence([.wait(forDuration: 0.6),
                                 e(.group([.scaleY(to: 1.06, duration: 0.4), .scaleX(to: 0.97, duration: 0.4)])),
                                 e(.group([.scaleY(to: 1, duration: 0.4), .scaleX(to: 1, duration: 0.4)]))]))
    }
    private func animateYawn() {
        mouth.run(.sequence([.wait(forDuration: 0.3), .run { [weak self] in self?.setMouth(.open) },
                             e(.scale(to: 1.8, duration: 0.5)), .wait(forDuration: 0.9),
                             e(.scale(to: 1.0, duration: 0.4)), .run { [weak self] in self?.setMouth(.smile) }]))
        eyes.run(.sequence([.wait(forDuration: 0.3), e(.scaleY(to: 0.15, duration: 0.4)),
                            .wait(forDuration: 0.9), e(.scaleY(to: 1, duration: 0.4))]))
        head.run(.sequence([.wait(forDuration: 0.3),
                            e(.group([.rotate(toAngle: -0.1, duration: 0.5), .moveBy(x: 0, y: 4, duration: 0.5)])),
                            .wait(forDuration: 0.9),
                            e(.group([.rotate(toAngle: 0, duration: 0.4), .move(to: headRest, duration: 0.4)]))]))
        armL.run(.sequence([.wait(forDuration: 0.5), rot(-0.9, 0.5), .wait(forDuration: 0.6), rot(armRestL, 0.4)]))
        armR.run(.sequence([.wait(forDuration: 0.5), rot(0.9, 0.5), .wait(forDuration: 0.6), rot(armRestR, 0.4)]))
    }
    private func animateStretch() {
        armL.run(.sequence([rot(-2.9, 0.6), .wait(forDuration: 1.0), rot(armRestL, 0.5)]))
        armR.run(.sequence([rot(2.9, 0.6), .wait(forDuration: 1.0), rot(armRestR, 0.5)]))
        bodyGroup.run(.sequence([e(.group([.scaleY(to: 1.12, duration: 0.7), .scaleX(to: 0.95, duration: 0.7)])),
                                 .wait(forDuration: 0.9),
                                 e(.group([.scaleY(to: 1, duration: 0.5), .scaleX(to: 1, duration: 0.5)]))]))
        eyes.run(.sequence([e(.scaleY(to: 0.2, duration: 0.4)), .wait(forDuration: 1.4), e(.scaleY(to: 1, duration: 0.3))]))
        head.run(.sequence([e(.moveBy(x: 0, y: 3, duration: 0.7)), .wait(forDuration: 0.9), e(.move(to: headRest, duration: 0.5))]))
        mouth.run(.sequence([.wait(forDuration: 0.5), .run { [weak self] in self?.setMouth(.small) },
                             .wait(forDuration: 1.4), .run { [weak self] in self?.setMouth(.smile) }]))
    }
    private func animateWave() {
        var steps: [SKAction] = [rot(2.5, 0.35)]
        for _ in 0..<4 { steps.append(contentsOf: [rot(2.05, 0.18), rot(2.85, 0.18)]) }
        steps.append(rot(armRestR, 0.35))
        armR.run(.sequence(steps))
        head.run(.sequence([rot(0.1, 0.3), .wait(forDuration: 1.8), rot(0, 0.4)]))
        blushNodes.forEach { $0.alpha = 0.8 }
        bodyGroup.run(forever([e(.moveBy(x: 0, y: 2, duration: 0.3)), e(.moveBy(x: 0, y: -2, duration: 0.3))]))
    }
    private func animateDance() {
        let beat = 0.45
        bodyGroup.run(forever([
            e(.group([.rotate(toAngle: 0.1, duration: beat), .scaleX(to: 1.04, duration: beat), .scaleY(to: 0.94, duration: beat)])),
            e(.group([.rotate(toAngle: -0.1, duration: beat), .scaleX(to: 0.97, duration: beat), .scaleY(to: 1.04, duration: beat)])),
        ]))
        bodyGroup.run(forever([e(.moveBy(x: 0, y: 5, duration: beat / 2), .easeOut),
                               e(.moveBy(x: 0, y: -5, duration: beat / 2), .easeIn)]))
        armL.run(forever([rot(-2.4, beat), rot(-0.5, beat)]))
        armR.run(forever([rot(0.5, beat), rot(2.4, beat)]))
        head.run(forever([rot(-0.12, beat), rot(0.12, beat)]))
        hipL.run(forever([rot(0.4, beat), rot(-0.1, beat)]))
        hipR.run(forever([rot(-0.1, beat), rot(0.4, beat)]))
        setMouth(.open)
    }
    private func animateLaugh() {
        setMouth(.open)
        eyes.run(e(.scaleY(to: 0.3, duration: 0.15)))
        bodyGroup.run(.repeat(.sequence([.moveBy(x: 0, y: 4, duration: 0.06), .moveBy(x: 0, y: -4, duration: 0.06)]), count: 16))
        head.run(.sequence([rot(-0.15, 0.2), .repeat(.sequence([rot(-0.08, 0.07), rot(-0.2, 0.07)]), count: 12),
                            rot(0, 0.2)]))
        armL.run(.sequence([rot(-0.8, 0.3), .wait(forDuration: 1.7), rot(armRestL, 0.3)]))
        armR.run(.sequence([rot(0.8, 0.3), .wait(forDuration: 1.7), rot(armRestR, 0.3)]))
        blushNodes.forEach { $0.alpha = 0.85 }
    }
    private func animateLookAround() {
        let lx = facingRight ? CGFloat(1) : CGFloat(-1)
        run(.sequence([
            .run { [weak self] in self?.animLook = CGVector(dx: -lx, dy: 0.2) }, .wait(forDuration: 1.0),
            .run { [weak self] in self?.animLook = CGVector(dx: lx, dy: 0.1) }, .wait(forDuration: 1.0),
            .run { [weak self] in self?.animLook = CGVector(dx: 0, dy: 0.7) }, .wait(forDuration: 0.9),
            .run { [weak self] in self?.animLook = .zero },
        ]))
        head.run(.sequence([rot(0.12, 0.6), rot(-0.12, 1.0), rot(0.05, 0.6), rot(0, 0.5)]))
        bodyGroup.run(forever([e(.group([.scaleY(to: 1.02, duration: 1.0), .scaleX(to: 0.99, duration: 1.0)])),
                               e(.group([.scaleY(to: 1, duration: 1.0), .scaleX(to: 1, duration: 1.0)]))]))
    }
    private func animateBlowHearts() {
        armR.zPosition = 4
        armR.run(.sequence([rot(-1.6, 0.4), .wait(forDuration: 1.5), rot(armRestR, 0.4)]))
        head.run(.sequence([rot(0.1, 0.35), .wait(forDuration: 1.6), rot(0, 0.4)]))
        eyes.run(.sequence([e(.scaleY(to: 0.5, duration: 0.3)), .wait(forDuration: 1.6), e(.scaleY(to: 1, duration: 0.3))]))
        blushNodes.forEach { $0.alpha = 0.9 }
        let s: CGFloat = facingRight ? 1 : -1
        spawnHearts(3, startDelay: 0.6, spacing: 0.4, origin: CGPoint(x: 16 * s, y: 84))
    }
    private func animatePetted() {
        eyes.run(.sequence([e(.scaleY(to: 0.3, duration: 0.15)), .wait(forDuration: 1.6), e(.scaleY(to: 1, duration: 0.25))]))
        blushNodes.forEach { $0.alpha = 0.95 }
        head.run(.sequence([rot(0.1, 0.2), .repeat(.sequence([rot(0.05, 0.14), rot(0.15, 0.14)]), count: 5), rot(0, 0.2)]))
        bodyGroup.run(.sequence([e(.scaleY(to: 0.96, duration: 0.25)), .wait(forDuration: 1.4), e(.scaleY(to: 1, duration: 0.3))]))
        spawnHearts(2, startDelay: 0.3, spacing: 0.6, origin: CGPoint(x: 0, y: 150))
    }
    private func animateDragged() {
        armL.run(rot(-2.6, 0.2)); armR.run(rot(2.6, 0.2))
        eyes.run(e(.scale(to: 1.15, duration: 0.15)))
        setMouth(.small)
        hipL.run(forever([rot(0.35, 0.5), rot(-0.35, 0.5)]))
        hipR.run(forever([rot(-0.35, 0.5), rot(0.35, 0.5)]))
        bodyGroup.run(forever([rot(0.06, 0.6), rot(-0.06, 0.6)]))
    }
    private func animateFalling() {
        armL.run(rot(-2.7, 0.15)); armR.run(rot(2.7, 0.15))
        eyes.run(e(.scale(to: 1.2, duration: 0.1)))
        setMouth(.open)
        hipL.run(forever([rot(0.5, 0.12), rot(-0.5, 0.12)]))
        hipR.run(forever([rot(-0.5, 0.12), rot(0.5, 0.12)]))
    }
    private func animateLand() {
        bodyGroup.run(.sequence([
            e(.group([.scaleX(to: 1.22, duration: 0.1), .scaleY(to: 0.78, duration: 0.1)]), .easeOut),
            e(.group([.scaleX(to: 1, duration: 0.3), .scaleY(to: 1, duration: 0.3)]), .easeOut),
        ]))
        eyes.run(.sequence([e(.scaleY(to: 0.3, duration: 0.08)), .wait(forDuration: 0.15), e(.scaleY(to: 1, duration: 0.2))]))
    }
    // MARK: Extra idle animations (no changes to DeskBuddyCore required)
    private var lastIdleVariant = -1
    private func animateIdleVariety() {
        let choice = (0...10).filter { $0 != lastIdleVariant }.randomElement() ?? 0
        lastIdleVariant = choice
        switch choice {
        case 1: animateCoding()
        case 2: animateBamboo()
        case 3: animateMusic()
        case 4: animateWeights()
        case 5: animateSkateboard()
        case 6: animateReading()
        case 7: animateCoffee()
        case 8: animateJuggling()
        case 9: animateSurprise()
        case 10: animateMeditation()
        default: animateIdle()
        }
    }
    private func prop(_ parent: SKNode, x: CGFloat, y: CGFloat) -> SKNode {
        let n = SKNode()
        n.name = "activityProp"
        n.position = CGPoint(x: x, y: y)
        n.zPosition = 6
        parent.addChild(n)
        return n
    }
    @discardableResult
    private func rectangle(_ parent: SKNode, _ w: CGFloat, _ h: CGFloat,
                           _ x: CGFloat, _ y: CGFloat, _ color: SKColor) -> SKShapeNode {
        let n = SKShapeNode(rectOf: CGSize(width: w, height: h), cornerRadius: 3)
        n.fillColor = color
        n.strokeColor = Self.ink
        n.lineWidth = 1
        n.position = CGPoint(x: x, y: y)
        parent.addChild(n)
        return n
    }
    private func dot(_ parent: SKNode, _ size: CGFloat, _ x: CGFloat, _ y: CGFloat, _ color: SKColor) -> SKShapeNode {
        let n = Self.ellipse(size, size, fill: color)
        n.position = CGPoint(x: x, y: y)
        parent.addChild(n)
        return n
    }
    private func animateCoding() {
        let p = prop(bodyGroup, x: 0, y: 38)
        rectangle(p, 57, 33, 0, 8, .darkGray)
        rectangle(p, 48, 24, 0, 8, .black)
        for i in 0..<4 {
            rectangle(p, CGFloat(16 + i * 5), 2, -6, CGFloat(16 - i * 5), .green)
        }
        rectangle(p, 65, 7, 0, -12, .lightGray)
        armL.run(forever([rot(0.9, 0.15), rot(1.2, 0.15)]))
        armR.run(forever([rot(-1.2, 0.15), rot(-0.9, 0.15)]))
        head.run(forever([rot(0.07, 0.7), rot(-0.07, 0.7)]))
        animLook = CGVector(dx: 0, dy: -1)
    }
    // MARK: - Interactive feeding v1.1

    func playFood(_ food: Food) {
        resetPose()
        switch food {
        case .chilli: animateChilliFood()
        case .popcorn: animatePopcornFood()
        case .bambooSticks: animateHappyBamboo()
        }
    }

    private func animateChilliFood() {
        let pepper = prop(bodyGroup, x: 18, y: 60)
        let fruit = Self.ellipse(12, 30, fill: .red)
        fruit.zRotation = -0.35
        pepper.addChild(fruit)
        rectangle(pepper, 5, 8, 4, 15, .green)
        armR.run(rot(-1.6, 0.5))
        pepper.run(.sequence([.moveTo(y: 85, duration: 0.6),
                              .wait(forDuration: 0.4), .removeFromParent()]))
        run(.sequence([.wait(forDuration: 1), .run { [weak self] in
            guard let self = self else { return }
            self.armR.removeAllActions()
            self.blushNodes.forEach { $0.fillColor = .red; $0.alpha = 1 }
            self.animateGait(period: 0.24, swing: 0.9, bob: 9, lean: -0.12)
            self.run(self.forever([.run { [weak self] in self?.spawnFoodTears() },
                                   .wait(forDuration: 0.22)]), withKey: "foodTears")
        }]))
    }

    private func spawnFoodTears() {
        for x in [-27, 27] {
            let tear = Self.ellipse(7, 12, fill: .cyan)
            tear.name = "activityProp"
            tear.position = CGPoint(x: CGFloat(x), y: -8)
            tear.zPosition = 8
            head.addChild(tear)
            tear.run(.sequence([.group([.moveBy(x: CGFloat(x) * 0.4, y: -38, duration: 0.6),
                                       .fadeOut(withDuration: 0.6)]), .removeFromParent()]))
        }
    }

    private func animatePopcornFood() {
        let tub = prop(bodyGroup, x: -48, y: 38)
        tub.zPosition = -1
        rectangle(tub, 42, 40, 0, 0, .red)
        for x in [-14, 0, 14] { rectangle(tub, 6, 40, CGFloat(x), 0, .white) }
        for i in 0..<12 {
            let kernel = dot(tub, 10, CGFloat(i % 6) * 7 - 18, 21 + CGFloat(i / 6) * 6, .yellow)
            kernel.run(.sequence([.wait(forDuration: Double(12 - i) * 2.35),
                                  .fadeOut(withDuration: 0.2), .removeFromParent()]))
        }
        tub.run(.sequence([.moveTo(x: -62, duration: 0.35),
                           .run { [weak tub] in tub?.zPosition = 6 },
                           .moveTo(x: 0, duration: 0.55)]))
        bodyGroup.run(e(.scaleY(to: 0.88, duration: 0.5)))
        hipL.run(rot(0.65, 0.5)); hipR.run(rot(-0.65, 0.5))
        armL.run(rot(0.8, 0.5))
        armR.run(forever([rot(-0.8, 0.6), rot(-1.9, 0.5), .wait(forDuration: 0.3)]))
        mouth.run(forever([.run { [weak self] in self?.setMouth(.open) },
                           .wait(forDuration: 0.25),
                           .run { [weak self] in self?.setMouth(.small) },
                           .wait(forDuration: 0.25),
                           .run { [weak self] in self?.setMouth(.smile) },
                           .wait(forDuration: 0.9)]))
        animLook = CGVector(dx: 0, dy: -0.6)
    }

    private func animateHappyBamboo() {
        animateBamboo()
        blushNodes.forEach { $0.alpha = 1 }
        eyes.run(forever([e(.scaleY(to: 0.45, duration: 0.5)),
                          e(.scaleY(to: 1, duration: 0.5))]))
        head.run(forever([rot(0.09, 0.5), rot(-0.09, 0.5)]))
        run(forever([.run { [weak self] in self?.spawnHeart(at: CGPoint(x: 0, y: 150)) },
                     .wait(forDuration: 0.8)]))
    }

    private func animateBamboo() {
        let p = prop(bodyGroup, x: 17, y: 58)
        rectangle(p, 8, 43, 0, 0, .green)
        for y in [-12, 0, 12] { rectangle(p, 10, 2, 0, CGFloat(y), .brown) }
        let leaf = Self.ellipse(20, 8, fill: .green)
        leaf.position = CGPoint(x: 9, y: 16)
        leaf.zRotation = 0.6
        p.addChild(leaf)
        armR.run(forever([rot(-1.4, 0.4), rot(-2.0, 0.4)]))
        p.run(forever([.moveTo(y: 72, duration: 0.4), .moveTo(y: 58, duration: 0.4)]))
        mouth.run(forever([.run { [weak self] in self?.setMouth(.open) }, .wait(forDuration: 0.2), .run { [weak self] in self?.setMouth(.small) }, .wait(forDuration: 0.2)]))
    }
    private func animateMusic() {
        let p = prop(head, x: 0, y: 0)
        let band = CGMutablePath()
        band.addArc(center: CGPoint(x: 0, y: 5), radius: 48, startAngle: 0, endAngle: .pi, clockwise: false)
        let arc = SKShapeNode(path: band)
        arc.strokeColor = .purple; arc.lineWidth = 6
        p.addChild(arc)
        for x in [-49, 49] { rectangle(p, 15, 27, CGFloat(x), 0, .purple) }
        animateDance()
    }
    private func animateWeights() {
        for arm in [armL, armR] {
            let p = prop(arm, x: 0, y: -30)
            rectangle(p, 30, 5, 0, 0, .gray)
            rectangle(p, 9, 20, -14, 0, .darkGray)
            rectangle(p, 9, 20, 14, 0, .darkGray)
        }
        armL.run(forever([rot(-2.5, 0.65), rot(-0.3, 0.65)]))
        armR.run(forever([rot(2.5, 0.65), rot(0.3, 0.65)]))
        setMouth(.small)
    }
    private func animateSkateboard() {
        let p = prop(bodyGroup, x: 0, y: 3)
        p.zPosition = -1
        rectangle(p, 100, 8, 0, 0, .orange)
        for x in [-34, 34] { _ = dot(p, 11, CGFloat(x), -7, .darkGray) }
        bodyGroup.run(forever([rot(0.12, 0.5), rot(-0.12, 0.5)]))
        armL.run(rot(-1.3, 0.4)); armR.run(rot(1.3, 0.4))
    }
    private func animateReading() {
        let p = prop(bodyGroup, x: 0, y: 44)
        rectangle(p, 31, 36, -16, 0, .white)
        rectangle(p, 31, 36, 16, 0, .white)
        for y in [-8, 0, 8] {
            rectangle(p, 20, 2, -16, CGFloat(y), .gray)
            rectangle(p, 20, 2, 16, CGFloat(y), .gray)
        }
        armL.run(rot(1.0, 0.4)); armR.run(rot(-1.0, 0.4))
        head.run(forever([rot(0.1, 1.1), rot(-0.1, 1.1)]))
        animLook = CGVector(dx: 0, dy: -1)
    }
    private func animateCoffee() {
        let p = prop(bodyGroup, x: 20, y: 48)
        rectangle(p, 23, 28, 0, 0, .brown)
        rectangle(p, 25, 5, 0, 15, Self.cream)
        armR.run(forever([rot(-1.2, 0.6), rot(-2.0, 0.6)]))
        p.run(forever([.moveTo(y: 73, duration: 0.6), .wait(forDuration: 0.5), .moveTo(y: 48, duration: 0.6)]))
    }
    private func animateJuggling() {
        let p = prop(bodyGroup, x: 0, y: 55)
        for (i, color) in [SKColor.red, .blue, .orange].enumerated() {
            let ball = dot(p, 13, -30, 0, color)
            ball.run(.sequence([.wait(forDuration: Double(i) * 0.35), forever([
                .group([.moveTo(x: 0, duration: 0.35), .moveTo(y: 100, duration: 0.35)]),
                .group([.moveTo(x: 30, duration: 0.35), .moveTo(y: 0, duration: 0.35)]),
                .moveTo(x: -30, duration: 0.35)
            ])]))
        }
        armL.run(forever([rot(1.0, 0.35), rot(1.6, 0.35)]))
        armR.run(forever([rot(-1.6, 0.35), rot(-1.0, 0.35)]))
    }
    private func animateSurprise() {
        setMouth(.open)
        eyes.run(.sequence([.scale(to: 1.2, duration: 0.2), .wait(forDuration: 0.8), .scale(to: 1, duration: 0.3)]))
        armL.run(.sequence([rot(-2.5, 0.2), .wait(forDuration: 0.8), rot(armRestL, 0.3)]))
        armR.run(.sequence([rot(2.5, 0.2), .wait(forDuration: 0.8), rot(armRestR, 0.3)]))
    }
    private func animateMeditation() {
        blinkEnabled = false
        eyes.yScale = 0.12
        setMouth(.sleepy)
        armL.run(rot(1.1, 0.4)); armR.run(rot(-1.1, 0.4))
        bodyGroup.run(forever([e(.scaleY(to: 0.94, duration: 1.5)), e(.scaleY(to: 1, duration: 1.5))]))
    }
    // MARK: Particles
    private static func heartPath(_ s: CGFloat) -> CGPath {
        let p = CGMutablePath()
        p.move(to: CGPoint(x: 0, y: -s))
        p.addCurve(to: CGPoint(x: 0, y: s * 0.4),
                   control1: CGPoint(x: -s * 1.4, y: s * 0.1), control2: CGPoint(x: -s * 0.7, y: s * 1.2))
        p.addCurve(to: CGPoint(x: 0, y: -s),
                   control1: CGPoint(x: s * 0.7, y: s * 1.2), control2: CGPoint(x: s * 1.4, y: s * 0.1))
        p.closeSubpath()
        return p
    }
    private func spawnHearts(_ count: Int, startDelay: TimeInterval, spacing: TimeInterval, origin: CGPoint) {
        var steps: [SKAction] = [.wait(forDuration: startDelay)]
        for i in 0..<count {
            let at = CGPoint(x: origin.x + CGFloat(i - 1) * 9, y: origin.y)
            steps.append(.run { [weak self] in self?.spawnHeart(at: at) })
            steps.append(.wait(forDuration: spacing))
        }
        run(.sequence(steps))
    }
    private func spawnHeart(at point: CGPoint) {
        let size = CGFloat.random(in: 5...8)
        let h = SKShapeNode(path: Self.heartPath(size))
        h.fillColor = Self.heartColor
        h.strokeColor = .clear
        h.position = point
        h.zPosition = 10
        h.alpha = 0
        h.setScale(0.4)
        addChild(h)
        let drift = CGFloat.random(in: -14...14)
        h.run(.sequence([
            .group([.moveBy(x: drift, y: 48, duration: 1.4),
                    .sequence([.fadeIn(withDuration: 0.15), .scale(to: 1, duration: 0.2),
                               .wait(forDuration: 0.7), .fadeOut(withDuration: 0.35)])]),
            .removeFromParent(),
        ]))
    }
    private func spawnZ() {
        let z = SKLabelNode(text: "Z")
        z.fontName = "AvenirNext-Bold"
        z.fontSize = 15
        z.fontColor = SKColor(red: 0.45, green: 0.55, blue: 0.85, alpha: 1)
        z.position = CGPoint(x: (facingRight ? 34 : -34), y: 140)
        z.zPosition = 10
        z.alpha = 0
        addChild(z)
        z.run(.sequence([
            .group([.moveBy(x: facingRight ? 14 : -14, y: 28, duration: 1.8),
                    .sequence([.fadeIn(withDuration: 0.3), .wait(forDuration: 1.0), .fadeOut(withDuration: 0.5)]),
                    .scale(to: 1.5, duration: 1.8)]),
            .removeFromParent(),
        ]))
    }
}

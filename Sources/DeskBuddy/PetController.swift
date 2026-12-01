import AppKit
import SpriteKit
import DeskBuddyCore


/// Owns the window, the scene, the behaviour engine and the state machine, and moves the
/// window around the desktop. All decisions come from `BehaviorEngine`; this class only
/// executes them.
final class PetController {
    private(set) var settings: PetSettings
    let engine = BehaviorEngine()
    var contextMenu: NSMenu?


    private let store: SettingsStore
    private let window: PetWindow
    private let skView: PetSKView
    private let scene: PetScene
    private let rng = SystemRandom()


    private var machine = PetStateMachine()
    private var remaining: TimeInterval = 1
    private var queued: Plan?
    private var facingRight = true
    private var velocityY: CGFloat = 0
    private var passthroughTimer: TimeInterval = 0
    // MARK: Interactive Feeding v1.1


    private var activeFood: PandaCharacter.Food?
    private var feedingRemaining: TimeInterval = 0
    private var feedingElapsed: TimeInterval = 0


    var isFeeding: Bool {
        activeFood != nil
    }


    // Mouse interaction
    private var isDragging = false
    private var didDrag = false
    private var dragOffset = CGPoint.zero
    private var mouseDownLocation = CGPoint.zero
    private var clickTimes: [TimeInterval] = []


    private var globalMonitor: Any?
    private var localMonitor: Any?
    private var observers: [NSObjectProtocol] = []


    private var scale: CGFloat { CGFloat(settings.sizeScale) }
    private var windowSide: CGFloat { PetScene.designSize.width * scale }


    var isSleeping: Bool { machine.current == .sleep }


    // MARK: Lifecycle


    init(store: SettingsStore) {
        let loaded = store.load()
        self.store = store
        self.settings = loaded
        window = PetWindow(side: PetScene.designSize.width * CGFloat(loaded.sizeScale))
        skView = PetSKView(frame: NSRect(origin: .zero, size: window.frame.size))
        scene = PetScene(size: PetScene.designSize)


        skView.allowsTransparency = true
        skView.wantsLayer = true
        skView.layer?.isOpaque = false
        skView.preferredFramesPerSecond = 30
        skView.autoresizingMask = [.width, .height]
        window.contentView = skView
        skView.presentScene(scene)


        wireScene()
        installMonitors()
        installSystemObservers()
        applySettings(resize: false)
    }


    deinit {
        if let m = globalMonitor { NSEvent.removeMonitor(m) }
        if let m = localMonitor { NSEvent.removeMonitor(m) }
        observers.forEach { NSWorkspace.shared.notificationCenter.removeObserver($0) }
        observers.forEach { NotificationCenter.default.removeObserver($0) }
    }


    func start() {
        let vf = visibleFrame()
        let r = xRange(vf)
        let x = r.lowerBound + (r.upperBound - r.lowerBound) * 0.7
        window.setFrame(NSRect(x: x, y: groundY(vf), width: windowSide, height: windowSide), display: true)
        if settings.isHidden {
            skView.isPaused = true
        } else {
            window.orderFrontRegardless()
        }
        begin(.wave, duration: Activity.wave.duration(using: rng))
        scene.say(Dialogue.greeting(name: settings.name))
    }


    // MARK: Wiring


    private func wireScene() {
        scene.onTick = { [weak self] dt in self?.tick(dt) }
        scene.onMouseDown = { [weak self] in self?.mouseDown() }
        scene.onMouseDragged = { [weak self] in self?.mouseDragged() }
        scene.onMouseUp = { [weak self] in self?.mouseUp() }
        scene.onRightMouseDown = { [weak self] event in
            guard let self = self, let menu = self.contextMenu else { return }
            NSMenu.popUpContextMenu(menu, with: event, for: self.skView)
        }
    }


    private func installMonitors() {
        // Global mouse-moved monitors need no special permission (unlike key events).
        globalMonitor = NSEvent.addGlobalMonitorForEvents(matching: [.mouseMoved]) { [weak self] _ in
            self?.updateMousePassthrough()
        }
        localMonitor = NSEvent.addLocalMonitorForEvents(matching: [.mouseMoved]) { [weak self] event in
            self?.updateMousePassthrough()
            return event
        }
    }


    private func installSystemObservers() {
        let ws = NSWorkspace.shared.notificationCenter
        observers.append(ws.addObserver(forName: NSWorkspace.screensDidSleepNotification, object: nil, queue: .main) { [weak self] _ in
            self?.skView.isPaused = true
        })
        observers.append(ws.addObserver(forName: NSWorkspace.screensDidWakeNotification, object: nil, queue: .main) { [weak self] _ in
            guard let self = self, !self.settings.isHidden else { return }
            self.skView.isPaused = false
        })
        observers.append(NotificationCenter.default.addObserver(forName: NSApplication.didChangeScreenParametersNotification, object: nil, queue: .main) { [weak self] _ in
            self?.repositionAfterScreenChange()
        })
    }


    // MARK: Geometry (all screen coordinates are AppKit's bottom-left origin)


    private func visibleFrame() -> NSRect {
        let probe = CGPoint(x: window.frame.midX, y: window.frame.minY + 40 * scale)
        let screen = NSScreen.screens.first(where: { $0.frame.contains(probe) }) ?? NSScreen.main
        return screen?.visibleFrame ?? NSRect(x: 0, y: 0, width: 1440, height: 900)
    }


    /// `visibleFrame` already excludes the menu bar and Dock, so standing at its bottom edge
    /// means standing on top of the Dock.
    private func groundY(_ vf: NSRect) -> CGFloat { vf.minY - (PetScene.feetY - 4) * scale }


    private func xRange(_ vf: NSRect) -> ClosedRange<CGFloat> {
        let half = windowSide / 2
        let reach = 52 * scale
        let lo = vf.minX - half + reach
        let hi = vf.maxX - half - reach
        return lo <= hi ? lo...hi : lo...lo
    }


    private var isOnGround: Bool { abs(window.frame.origin.y - groundY(visibleFrame())) < 1.5 }


    private func repositionAfterScreenChange() {
        let vf = visibleFrame()
        let r = xRange(vf)
        let x = min(max(window.frame.origin.x, r.lowerBound), r.upperBound)
        window.setFrameOrigin(NSPoint(x: x, y: window.frame.origin.y))
        if machine.current != .dragged, machine.current != .falling, !isOnGround { startFalling() }
    }


    // MARK: Per-frame update (driven by SKScene.update, so it pauses with the display)


    private func tick(_ dt: TimeInterval) {
        guard !isDragging else { return }
        if isFeeding {
            if !isOnGround {
                startFalling()
                return
            }
            updateFeeding(dt)
            updateMousePassthrough()
            return
        }




        let hour = Calendar.current.component(.hour, from: Date())
        engine.update(dt: dt, hour: hour, sleeping: machine.current == .sleep)


        switch machine.current {
        case .falling: applyGravity(dt)
        case .walk, .run: moveHorizontally(dt)
        default: break
        }


        if machine.current != .falling, machine.current != .dragged, !isOnGround { startFalling() }


        updateCursorLook()
        passthroughTimer -= dt
        if passthroughTimer <= 0 { passthroughTimer = 0.1; updateMousePassthrough() }


        switch machine.current {
        case .falling, .dragged: break
        default:
            remaining -= dt
            if remaining <= 0 { advance() }
        }
    }


    private func advance() {
        if let q = queued {
            queued = nil
            begin(q.activity, duration: q.duration)
            return
        }
        let hour = Calendar.current.component(.hour, from: Date())
        let plan = engine.nextPlan(current: machine.current, hour: hour, mode: settings.mode)
        begin(plan.activity, duration: plan.duration)
        if plan.activity != .sleep, plan.activity != .wakeUp, rng.next() < settings.mode.chattiness {
            scene.say(Dialogue.line(for: engine.mood, rng: rng))
        }
    }


    /// Starts `activity`. User/physics interrupts pass `force: true` to bypass FSM rules.
    private func begin(_ activity: Activity, duration: TimeInterval, force: Bool = false) {
        if force {
            machine.forceTransition(to: activity)
        } else if activity == machine.current {
            remaining = duration
            return
        } else if !machine.transition(to: activity) {
            machine.forceTransition(to: .idle)
            scene.panda.play(.idle)
            remaining = 1.5
            return
        }
        remaining = duration
        if activity == .walk || activity == .run { chooseDirection() }
        scene.panda.play(activity)
        switch activity {
        case .sleep: skView.preferredFramesPerSecond = 15
        case .idle: skView.preferredFramesPerSecond = 30
        default: skView.preferredFramesPerSecond = 60
        }
    }


    // MARK: Movement


    private func chooseDirection() {
        let r = xRange(visibleFrame())
        let x = window.frame.origin.x
        if x <= r.lowerBound + 4 { facingRight = true }
        else if x >= r.upperBound - 4 { facingRight = false }
        else { facingRight = Bool.random() }
        scene.panda.setFacing(right: facingRight)
    }


    private func moveHorizontally(_ dt: TimeInterval) {
        let base: CGFloat = machine.current == .run ? 150 : 55
        let speed = base * scale * CGFloat(settings.animationSpeed)
        var x = window.frame.origin.x + (facingRight ? 1 : -1) * speed * CGFloat(dt)
        let r = xRange(visibleFrame())
        if x <= r.lowerBound { x = r.lowerBound; facingRight = true; scene.panda.setFacing(right: true) }
        else if x >= r.upperBound { x = r.upperBound; facingRight = false; scene.panda.setFacing(right: false) }
        window.setFrameOrigin(NSPoint(x: x, y: window.frame.origin.y))
    }


    private func startFalling() {
        cancelFeeding()
        velocityY = 0
        begin(.falling, duration: 0, force: true)
    }


    private func applyGravity(_ dt: TimeInterval) {
        velocityY -= 1800 * CGFloat(dt)
        var y = window.frame.origin.y + velocityY * CGFloat(dt)
        let ground = groundY(visibleFrame())
        if y <= ground {
            y = ground
            velocityY = 0
            window.setFrameOrigin(NSPoint(x: window.frame.origin.x, y: y))
            begin(.land, duration: Activity.land.duration(using: rng), force: true)
            if rng.next() < 0.5 { scene.say(Dialogue.landed(rng: rng), duration: 1.6) }
        } else {
            window.setFrameOrigin(NSPoint(x: window.frame.origin.x, y: y))
        }
    }


    // MARK: Cursor


    private func updateCursorLook() {
        guard machine.current == .idle else { scene.panda.cursorLook = .zero; return }
        let mouse = NSEvent.mouseLocation
        let center = CGPoint(x: window.frame.midX, y: window.frame.minY + 130 * scale)
        let dx = mouse.x - center.x, dy = mouse.y - center.y
        if hypot(dx, dy) > 700 { scene.panda.cursorLook = .zero; return }
        scene.panda.cursorLook = CGVector(dx: max(-1, min(1, dx / 160)), dy: max(-1, min(1, dy / 160)))
    }


    /// Transparent pixels must not swallow clicks meant for the app underneath.
    private func updateMousePassthrough() {
        guard !isDragging else { return }
        if settings.clickThrough || settings.isHidden { window.ignoresMouseEvents = true; return }
        let inWindow = window.convertPoint(fromScreen: NSEvent.mouseLocation)
        let inScene = scene.convertPoint(fromView: inWindow)
        window.ignoresMouseEvents = !scene.panda.hitRect.contains(inScene)
    }


    // MARK: Mouse interaction


    private func mouseDown() {
        mouseDownLocation = NSEvent.mouseLocation
        dragOffset = CGPoint(x: mouseDownLocation.x - window.frame.origin.x,
                             y: mouseDownLocation.y - window.frame.origin.y)
        didDrag = false
    }


    private func mouseDragged() {
        let loc = NSEvent.mouseLocation
        if !didDrag {
            guard hypot(loc.x - mouseDownLocation.x, loc.y - mouseDownLocation.y) > 4 else { return }
            didDrag = true
            isDragging = true
            cancelFeeding()
            queued = nil
            engine.register(.carry)
            begin(.dragged, duration: 0, force: true)
        }
        window.setFrameOrigin(NSPoint(x: loc.x - dragOffset.x, y: loc.y - dragOffset.y))
    }


    private func mouseUp() {
        if didDrag {
            didDrag = false
            isDragging = false
            if isOnGround {
                begin(.idle, duration: 1.0, force: true)
            } else {
                startFalling()
            }
        } else {
            handleClick()
        }
    }


    private func handleClick() {
        guard !isFeeding else { return }
        let now = Date().timeIntervalSinceReferenceDate
        clickTimes = clickTimes.filter { now - $0 < 2.0 } + [now]


        if machine.current == .sleep {
            engine.register(.pet)
            begin(.wakeUp, duration: Activity.wakeUp.duration(using: rng))
            return
        }
        if clickTimes.count >= 3 {
            // Rapid clicking: ticklish at first, grumpy if you keep going.
            engine.register(.poke)
            if engine.pokeLevel >= 3 {
                begin(.idle, duration: 2.0, force: true)
                scene.say(Dialogue.grumpy(rng: rng))
            } else {
                begin(.laugh, duration: Activity.laugh.duration(using: rng), force: true)
                scene.say(Dialogue.tickled(rng: rng), duration: 2)
            }
            return
        }
        engine.register(.pet)
        begin(.petted, duration: Activity.petted.duration(using: rng), force: true)
        if rng.next() < 0.6 { scene.say(Dialogue.petted(rng: rng), duration: 2) }
    }


    // MARK: Commands (menu bar)


    var moodDescription: String { engine.mood.rawValue.capitalized }


    func toggleHidden() {
        settings.isHidden.toggle()
        persist()
        if settings.isHidden {
            window.orderOut(nil)
            skView.isPaused = true
        } else {
            skView.isPaused = false
            window.orderFrontRegardless()
        }
        updateMousePassthrough()
    }


    func toggleSleep() {
        cancelFeeding()
        if machine.current == .sleep {
            begin(.wakeUp, duration: Activity.wakeUp.duration(using: rng))
        } else {
            // Walk the legal path: settle into idle, yawn, then sleep.
            if machine.current != .idle {
                velocityY = 0
                begin(.idle, duration: 0.2, force: true)
            }
            queued = Plan(activity: .sleep, duration: Activity.sleep.duration(using: rng))
            begin(.yawn, duration: Activity.yawn.duration(using: rng))
        }
    }


    func giveSnack() {
        cancelFeeding()
        guard machine.current != .sleep else { return }
        engine.register(.feed)
        begin(.blowHearts, duration: Activity.blowHearts.duration(using: rng), force: true)
        scene.say(Dialogue.snack(rng: rng), duration: 2)
    }


    // MARK: Interactive Feeding


    func feed(_ food: PandaCharacter.Food) {
        guard !isDragging, !settings.isHidden, isOnGround else { return }


        queued = nil
        velocityY = 0


        begin(.idle, duration: 1, force: true)


        activeFood = food
        feedingElapsed = 0


        switch food {
        case .chilli:
            feedingRemaining = 8
            scene.say("Ooh! What's this?", duration: 1)


        case .popcorn:
            feedingRemaining = 30
            scene.say("Movie time!", duration: 2)
            engine.register(.feed)


        case .bambooSticks:
            feedingRemaining = 10
            scene.say("Yummy! My favourite!", duration: 2)
            engine.register(.feed)
        }


        skView.preferredFramesPerSecond = 60
        scene.panda.cursorLook = .zero
        scene.panda.playFood(food)
    }


    private func updateFeeding(_ dt: TimeInterval) {
        guard let food = activeFood else { return }


        feedingElapsed += dt
        feedingRemaining -= dt


        if case .chilli = food, feedingElapsed >= 1 {
            let speed: CGFloat = 280 * scale
            let range = xRange(visibleFrame())


            var x = window.frame.origin.x
            x += (facingRight ? 1 : -1)
                * speed * CGFloat(dt)


            if x >= range.upperBound {
                x = range.upperBound
                facingRight = false
            } else if x <= range.lowerBound {
                x = range.lowerBound
                facingRight = true
            }


            scene.panda.setFacing(right: facingRight)


            window.setFrameOrigin(
                NSPoint(
                    x: x,
                    y: window.frame.origin.y
                )
            )
        }


        if feedingRemaining <= 0 {
            finishFeeding()
        }
    }


    private func finishFeeding() {
        guard let food = activeFood else { return }


        activeFood = nil
        feedingRemaining = 0
        feedingElapsed = 0


        switch food {
        case .chilli:
            scene.say("Never again! Too spicy!", duration: 3)


        case .popcorn:
            scene.say("All finished!", duration: 2)


        case .bambooSticks:
            scene.say("I love you!", duration: 2)
        }


        begin(.idle, duration: 2, force: true)
    }


    private func cancelFeeding() {
        activeFood = nil
        feedingRemaining = 0
        feedingElapsed = 0
    }






    func rename(to newName: String) {
        settings.name = newName
        settings = settings.validated()
        persist()
        scene.say("Call me \\(settings.name)!", duration: 2.4)
    }


    func setSize(_ value: Double) { settings.sizeScale = value; persist(); applySettings(resize: true) }
    func setMode(_ mode: PersonalityMode) { settings.mode = mode; persist(); applySettings(resize: false) }
    func setAlwaysOnTop(_ on: Bool) { settings.alwaysOnTop = on; persist(); applySettings(resize: false) }
    func setClickThrough(_ on: Bool) { settings.clickThrough = on; persist(); applySettings(resize: false) }


    private func persist() {
        settings = settings.validated()
        store.save(settings)
    }


    private func applySettings(resize: Bool) {
        window.level = settings.alwaysOnTop ? .floating : .normal
        scene.speed = CGFloat(settings.animationSpeed)
        if resize {
            let vf = visibleFrame()
            let side = windowSide
            window.setFrame(NSRect(x: window.frame.midX - side / 2, y: groundY(vf), width: side, height: side), display: true)
        }
        updateMousePassthrough()
    }
}

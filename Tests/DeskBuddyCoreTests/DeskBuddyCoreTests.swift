import XCTest
@testable import DeskBuddyCore

final class WeightedRandomTests: XCTestCase {
    func testDistributionFollowsWeights() {
        let rng = SeededRandom(seed: 42)
        var counts = ["a": 0, "b": 0]
        for _ in 0..<20_000 {
            if let k = WeightedRandom.pick([("a", 1.0), ("b", 3.0)], using: rng) { counts[k, default: 0] += 1 }
        }
        let ratio = Double(counts["b"]!) / 20_000
        XCTAssertEqual(ratio, 0.75, accuracy: 0.03)
    }

    func testIgnoresZeroNegativeAndNonFiniteWeights() {
        let rng = SeededRandom(seed: 1)
        for _ in 0..<500 {
            let pick = WeightedRandom.pick([("zero", 0.0), ("neg", -2.0), ("nan", Double.nan), ("ok", 1.0)], using: rng)
            XCTAssertEqual(pick, "ok")
        }
    }

    func testEmptyOrAllZeroReturnsNil() {
        let rng = SeededRandom(seed: 1)
        XCTAssertNil(WeightedRandom.pick([(String, Double)](), using: rng))
        XCTAssertNil(WeightedRandom.pick([("x", 0.0)], using: rng))
    }
}

final class StateMachineTests: XCTestCase {
    func testSleepingPetCanOnlyWakeOrBePickedUp() {
        for a in Activity.allCases where a != .sleep {
            let allowed = PetStateMachine.isAllowed(from: .sleep, to: a)
            XCTAssertEqual(allowed, a == .wakeUp || a == .dragged, "sleep -> \(a)")
        }
    }

    func testSleepOnlyFromIdleOrYawn() {
        XCTAssertTrue(PetStateMachine.isAllowed(from: .idle, to: .sleep))
        XCTAssertTrue(PetStateMachine.isAllowed(from: .yawn, to: .sleep))
        XCTAssertFalse(PetStateMachine.isAllowed(from: .walk, to: .sleep))
        XCTAssertFalse(PetStateMachine.isAllowed(from: .dance, to: .sleep))
    }

    func testWakeUpOnlyFollowsSleep() {
        XCTAssertTrue(PetStateMachine.isAllowed(from: .sleep, to: .wakeUp))
        XCTAssertFalse(PetStateMachine.isAllowed(from: .idle, to: .wakeUp))
    }

    func testDragAndFallRules() {
        XCTAssertFalse(PetStateMachine.isAllowed(from: .dragged, to: .walk))
        XCTAssertTrue(PetStateMachine.isAllowed(from: .dragged, to: .falling))
        XCTAssertTrue(PetStateMachine.isAllowed(from: .falling, to: .land))
        XCTAssertFalse(PetStateMachine.isAllowed(from: .falling, to: .dance))
    }

    func testSelfTransitionRejectedAndForceOverrides() {
        var m = PetStateMachine()
        XCTAssertFalse(m.transition(to: .idle))
        m.forceTransition(to: .sleep)
        XCTAssertFalse(m.transition(to: .walk))
        XCTAssertEqual(m.current, .sleep)
    }
}

final class BehaviorEngineTests: XCTestCase {
    private func weight(_ e: BehaviorEngine, _ a: Activity, current: Activity = .idle,
                        hour: Int = 14, mode: PersonalityMode = .playful) -> Double {
        e.weights(current: current, hour: hour, mode: mode).first { $0.0 == a }?.1 ?? 0
    }

    func testEveryPlanIsALegalTransitionOverLongSimulation() {
        let engine = BehaviorEngine(rng: SeededRandom(seed: 7))
        var machine = PetStateMachine()
        for i in 0..<5_000 {
            let mode = PersonalityMode.allCases[i % 3]
            let plan = engine.nextPlan(current: machine.current, hour: i % 24, mode: mode)
            XCTAssertTrue(machine.transition(to: plan.activity), "illegal \(machine.current) -> \(plan.activity)")
            XCTAssertGreaterThan(plan.duration, 0)
        }
    }

    func testSleepingPetOnlyWakesUp() {
        let engine = BehaviorEngine(rng: SeededRandom(seed: 3))
        for _ in 0..<100 {
            XCTAssertEqual(engine.nextPlan(current: .sleep, hour: 3, mode: .chaos).activity, .wakeUp)
        }
    }

    func testNightFavoursSleep() {
        let engine = BehaviorEngine(rng: SeededRandom(seed: 1))
        XCTAssertGreaterThan(weight(engine, .sleep, hour: 2), weight(engine, .sleep, hour: 14) * 3)
    }

    func testChaosRunsMoreThanCalm() {
        let engine = BehaviorEngine(rng: SeededRandom(seed: 1))
        XCTAssertGreaterThan(weight(engine, .run, mode: .chaos), weight(engine, .run, mode: .calm) * 4)
    }

    func testIgnoredPetSeeksAttention() {
        // Both engines are in the same (bored) mood, so only the neglect factor differs.
        let fresh = BehaviorEngine(rng: SeededRandom(seed: 1))
        fresh.needs.boredom = 0.8
        fresh.refreshMood(hour: 12)

        let neglected = BehaviorEngine(rng: SeededRandom(seed: 1))
        neglected.update(dt: 700, hour: 12, sleeping: false)

        XCTAssertEqual(fresh.mood, .bored)
        XCTAssertEqual(neglected.mood, .bored)
        XCTAssertGreaterThan(weight(neglected, .wave), weight(fresh, .wave) * 2.5)
    }

    func testLowEnergyMakesPetSleepy() {
        let engine = BehaviorEngine(rng: SeededRandom(seed: 1))
        engine.needs.energy = 0.1
        engine.refreshMood(hour: 12)
        XCTAssertEqual(engine.mood, .sleepy)
    }

    func testRepeatedPokesMakePetAnnoyed() {
        let engine = BehaviorEngine(rng: SeededRandom(seed: 1))
        for _ in 0..<3 { engine.register(.poke) }
        engine.update(dt: 0.01, hour: 12, sleeping: false)
        XCTAssertEqual(engine.mood, .annoyed)
    }

    func testFeedingReducesHunger() {
        let engine = BehaviorEngine(rng: SeededRandom(seed: 1))
        engine.needs.hunger = 0.9
        engine.register(.feed)
        XCTAssertLessThan(engine.needs.hunger, 0.3)
    }

    func testNeedsStayWithinBounds() {
        var n = Needs()
        for _ in 0..<10_000 { n.tick(dt: 60, sleeping: false) }
        XCTAssertTrue((0...1).contains(n.energy) && (0...1).contains(n.hunger) && (0...1).contains(n.boredom))
    }
}

final class ActivityTests: XCTestCase {
    func testDurationsArePositiveAndInRange() {
        let rng = SeededRandom(seed: 9)
        for a in Activity.allCases {
            let d = a.duration(using: rng)
            XCTAssertGreaterThan(d, 0, "\(a)")
            if a.fixedDuration == nil { XCTAssertTrue(a.loopDuration.contains(d), "\(a)") }
        }
    }
}

final class SettingsTests: XCTestCase {
    private func makeDefaults() -> UserDefaults {
        let name = "deskbuddy.tests.\(UUID().uuidString)"
        let d = UserDefaults(suiteName: name)!
        d.removePersistentDomain(forName: name)
        return d
    }

    func testValidationClampsAndRepairs() {
        var s = PetSettings()
        s.sizeScale = 99; s.animationSpeed = -5; s.name = "   "
        let v = s.validated()
        XCTAssertEqual(v.sizeScale, 1.6); XCTAssertEqual(v.animationSpeed, 0.5); XCTAssertEqual(v.name, "Bamboo")
        s.name = String(repeating: "x", count: 50); s.sizeScale = .nan
        XCTAssertEqual(s.validated().name.count, 20); XCTAssertEqual(s.validated().sizeScale, 1.0)
    }

    func testRoundTrip() {
        let store = SettingsStore(defaults: makeDefaults())
        var s = PetSettings(); s.name = "Mochi"; s.mode = .chaos; s.clickThrough = true
        store.save(s)
        XCTAssertEqual(store.load(), s)
    }

    func testCorruptDataFallsBackToDefaults() {
        let d = makeDefaults()
        d.set(Data("not json".utf8), forKey: "deskbuddy.settings.v1")
        XCTAssertEqual(SettingsStore(defaults: d).load(), PetSettings())
    }

    func testOldStoredDataMissingNewFieldsStillLoads() throws {
        let d = makeDefaults()
        d.set(Data(#"{"name":"Old"}"#.utf8), forKey: "deskbuddy.settings.v1")
        let s = SettingsStore(defaults: d).load()
        XCTAssertEqual(s.name, "Old"); XCTAssertEqual(s.mode, .playful)
    }

    func testReset() {
        let store = SettingsStore(defaults: makeDefaults())
        var s = PetSettings(); s.name = "Temp"; store.save(s)
        store.reset()
        XCTAssertEqual(store.load(), PetSettings())
    }
}

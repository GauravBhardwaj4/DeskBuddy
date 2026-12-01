import Foundation

public struct Plan: Equatable {
    public let activity: Activity
    public let duration: TimeInterval

    public init(activity: Activity, duration: TimeInterval) {
        self.activity = activity
        self.duration = duration
    }
}
/// Slowly-changing internal needs that colour the pet's mood.
public struct Needs: Equatable {
    public var energy: Double = 0.8    // 0 exhausted ... 1 full
    public var hunger: Double = 0.1    // 0 full ... 1 starving
    public var boredom: Double = 0.2   // 0 content ... 1 very bored
    public init() {}

    public mutating func tick(dt: TimeInterval, sleeping: Bool) {
        if sleeping {
            energy = min(1, energy + dt / 600)      // ~10 min of sleep refills
        } else {
            energy = max(0, energy - dt / 3600)     // ~1 h awake empties
            boredom = min(1, boredom + dt / 1200)   // ~20 min to get bored
        }
        hunger = min(1, hunger + dt / 5400)         // ~90 min to get hungry
    }
}

public final class BehaviorEngine {
    public private(set) var mood: Mood = .happy
    public var needs = Needs()
    public private(set) var pokeLevel: Double = 0
    public private(set) var secondsSinceInteraction: TimeInterval = 0

    private var moodTimer: TimeInterval = 0
    private var recent: [Activity] = []
    private let rng: RandomSource

    public init(rng: RandomSource = SystemRandom()) { self.rng = rng }

    // MARK: Time & mood

    public static func isNight(_ hour: Int) -> Bool { hour >= 23 || hour < 6 }

    public func update(dt: TimeInterval, hour: Int, sleeping: Bool) {
        needs.tick(dt: dt, sleeping: sleeping)
        secondsSinceInteraction += dt
        pokeLevel = max(0, pokeLevel - dt * 0.1)
        moodTimer -= dt
        if moodTimer <= 0 || (pokeLevel >= 3 && mood != .annoyed) {
            refreshMood(hour: hour)
        }
    }

    public func refreshMood(hour: Int) {
        moodTimer = 45 + rng.next() * 45
        let night = Self.isNight(hour)
        if pokeLevel >= 3 { mood = .annoyed; return }
        if needs.energy < 0.2 || (night && needs.energy < 0.5) { mood = .sleepy; return }
        if needs.hunger > 0.8 { mood = .hungry; return }
        if needs.boredom > 0.7 { mood = .bored; return }
        let options: [(Mood, Double)] = [
            (.happy, 3),
            (.playful, 1 + 2 * needs.energy),
            (.curious, 2),
            (.excited, 0.5 + (secondsSinceInteraction < 120 ? 2 : 0)),
            (.mischievous, 1.5),
        ]
        mood = WeightedRandom.pick(options, using: rng) ?? .happy
    }

    public func register(_ interaction: Interaction) {
        secondsSinceInteraction = 0
        switch interaction {
        case .pet:
            needs.boredom = max(0, needs.boredom - 0.35)
            pokeLevel = max(0, pokeLevel - 0.5)
        case .poke:
            pokeLevel += 1
            needs.boredom = max(0, needs.boredom - 0.1)
        case .carry:
            needs.boredom = max(0, needs.boredom - 0.2)
        case .feed:
            needs.hunger = max(0, needs.hunger - 0.7)
            needs.energy = min(1, needs.energy + 0.1)
        }
    }

    // MARK: Weighted activity selection

    private static let baseWeights: [Activity: Double] = [
        .idle: 30, .walk: 22, .run: 6, .jump: 6, .sleep: 4, .wakeUp: 1, .yawn: 5,
        .stretch: 5, .wave: 4, .dance: 4, .laugh: 4, .lookAround: 8, .blowHearts: 3,
    ]

    private static func moodFactor(_ m: Mood, _ a: Activity) -> Double {
        switch (m, a) {
        case (.happy, .walk): return 1.2
        case (.happy, .wave), (.happy, .blowHearts): return 1.6
        case (.happy, .laugh): return 1.3
        case (.sleepy, .yawn), (.sleepy, .sleep): return 4
        case (.sleepy, .stretch): return 1.5
        case (.sleepy, .idle): return 1.3
        case (.sleepy, .walk): return 0.6
        case (.sleepy, .run), (.sleepy, .jump), (.sleepy, .dance): return 0.25
        case (.playful, .run), (.playful, .jump): return 2.1
        case (.playful, .dance): return 1.5
        case (.playful, .walk): return 1.2
        case (.playful, .laugh): return 1.4
        case (.curious, .lookAround): return 3
        case (.curious, .walk): return 1.5
        case (.curious, .idle): return 0.8
        case (.hungry, .idle): return 1.4
        case (.hungry, .lookAround): return 1.5
        case (.hungry, .walk): return 0.7
        case (.hungry, .run): return 0.5
        case (.bored, .stretch), (.bored, .yawn), (.bored, .lookAround): return 2
        case (.bored, .idle): return 1.5
        case (.bored, .wave): return 1.5
        case (.mischievous, .run): return 2
        case (.mischievous, .jump): return 1.6
        case (.mischievous, .laugh): return 2.5
        case (.mischievous, .dance): return 1.4
        case (.excited, .dance), (.excited, .jump): return 3
        case (.excited, .run): return 2.5
        case (.excited, .laugh), (.excited, .wave): return 1.5
        case (.excited, .idle): return 0.4
        case (.annoyed, .idle): return 1.5
        case (.annoyed, .walk): return 0.8
        case (.annoyed, .laugh), (.annoyed, .blowHearts): return 0.1
        case (.annoyed, .wave), (.annoyed, .dance): return 0.2
        default: return 1
        }
    }

    private static func timeFactor(hour: Int, _ a: Activity) -> Double {
        if isNight(hour) {
            switch a {
            case .sleep: return 3.5
            case .yawn: return 2.5
            case .run, .dance: return 0.4
            case .jump: return 0.5
            default: return 1
            }
        }
        if (6...9).contains(hour) {
            switch a {
            case .stretch: return 2
            case .yawn: return 1.5
            default: return 1
            }
        }
        if (14...15).contains(hour), a == .yawn { return 1.5 }
        return 1
    }

    private func neglectFactor(_ a: Activity) -> Double {
        // After ~10 minutes of being ignored the pet tries to get attention with
        // harmless, small, silent antics.
        guard secondsSinceInteraction > 600 else { return 1 }
        switch a {
        case .wave: return 3
        case .blowHearts, .laugh, .dance: return 2
        case .jump: return 1.5
        default: return 1
        }
    }

    public func weights(current: Activity, hour: Int, mode: PersonalityMode) -> [(Activity, Double)] {
        Activity.allCases.compactMap { a in
            guard a.isAutonomous, PetStateMachine.isAllowed(from: current, to: a),
                  let base = Self.baseWeights[a] else { return nil }
            var w = base
                * Self.moodFactor(mood, a)
                * Self.timeFactor(hour: hour, a)
                * mode.multiplier(for: a)
                * neglectFactor(a)
            if a != .idle, recent.contains(a) { w *= 0.4 }   // avoid repetition
            return w > 0 ? (a, w) : nil
        }
    }

    public func nextPlan(current: Activity, hour: Int, mode: PersonalityMode) -> Plan {
        let candidates = weights(current: current, hour: hour, mode: mode)
        let chosen = WeightedRandom.pick(candidates, using: rng) ?? .idle
        var duration = chosen.duration(using: rng)
        if chosen == .idle { duration *= mode.idleScale }
        recent.append(chosen)
        if recent.count > 4 { recent.removeFirst() }
        return Plan(activity: chosen, duration: duration)
    }
}

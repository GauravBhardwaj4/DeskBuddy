import Foundation

public enum Mood: String, CaseIterable, Codable {
    case happy, sleepy, playful, curious, hungry, bored, mischievous, excited, annoyed
}

public enum Interaction {
    case pet, poke, carry, feed
}

public enum Activity: String, CaseIterable, Codable {
    // Autonomous activities the engine may choose.
    case idle, walk, run, jump, sleep, wakeUp, yawn, stretch, wave, dance, laugh, lookAround, blowHearts
    // Reactions driven by the user or physics.
    case petted, dragged, falling, land

    /// Whether the behaviour engine may pick this on its own.
    public var isAutonomous: Bool {
        switch self {
        case .petted, .dragged, .falling, .land: return false
        default: return true
        }
    }

    /// One-shot animations have an exact length the animator is authored to.
    public var fixedDuration: TimeInterval? {
        switch self {
        case .jump: return 1.2
        case .wakeUp: return 1.8
        case .yawn: return 2.4
        case .stretch: return 2.6
        case .wave: return 2.6
        case .laugh: return 2.4
        case .blowHearts: return 2.6
        case .lookAround: return 3.5
        case .petted: return 2.0
        case .land: return 0.5
        default: return nil
        }
    }

    /// Looping animations run for a random duration in this range.
    public var loopDuration: ClosedRange<TimeInterval> {
        switch self {
        case .idle: return 2.0...6.0
        case .walk: return 3.0...8.0
        case .run: return 2.0...5.0
        case .sleep: return 15.0...40.0
        case .dance: return 4.0...7.0
        default: return 1.0...1.0
        }
    }

    public func duration(using rng: RandomSource) -> TimeInterval {
        if let fixed = fixedDuration { return fixed }
        let r = loopDuration
        return r.lowerBound + rng.next() * (r.upperBound - r.lowerBound)
    }
}

public enum PersonalityMode: String, CaseIterable, Codable {
    case calm, playful, chaos

    public var title: String {
        switch self {
        case .calm: return "Calm companion"
        case .playful: return "Playful companion"
        case .chaos: return "Maximum chaos"
        }
    }

    /// Scales idle gaps: calmer = longer pauses between activities.
    public var idleScale: Double {
        switch self {
        case .calm: return 1.6
        case .playful: return 1.0
        case .chaos: return 0.45
        }
    }

    /// Chance that the pet says something when starting an activity.
    public var chattiness: Double {
        switch self {
        case .calm: return 0.08
        case .playful: return 0.15
        case .chaos: return 0.30
        }
    }

    func multiplier(for a: Activity) -> Double {
        switch (self, a) {
        case (.calm, .run): return 0.4
        case (.calm, .dance): return 0.5
        case (.calm, .jump): return 0.6
        case (.calm, .laugh): return 0.8
        case (.chaos, .run): return 2.0
        case (.chaos, .jump): return 2.0
        case (.chaos, .dance): return 2.0
        case (.chaos, .laugh): return 1.5
        case (.chaos, .idle): return 0.5
        default: return 1.0
        }
    }
}

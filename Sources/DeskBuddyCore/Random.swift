import Foundation

/// Injectable randomness so behaviour is deterministic in tests.
public protocol RandomSource: AnyObject {
    /// Uniform value in [0, 1).
    func next() -> Double
}

public final class SystemRandom: RandomSource {
    public init() {}
    public func next() -> Double { Double.random(in: 0..<1) }
}

/// SplitMix64: tiny, fast, good enough for behaviour tests.
public final class SeededRandom: RandomSource {
    private var state: UInt64
    public init(seed: UInt64) { state = seed }
    public func next() -> Double {
        state &+= 0x9E37_79B9_7F4A_7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
        z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
        z ^= (z >> 31)
        return Double(z >> 11) / Double(1 << 53)
    }
}

public enum WeightedRandom {
    /// Picks an item proportionally to its weight. Non-positive or non-finite weights are ignored.
    public static func pick<T>(_ items: [(T, Double)], using rng: RandomSource) -> T? {
        let valid = items.filter { $0.1 > 0 && $0.1.isFinite }
        let total = valid.reduce(0) { $0 + $1.1 }
        guard total > 0 else { return nil }
        var r = rng.next() * total
        for (item, weight) in valid {
            r -= weight
            if r < 0 { return item }
        }
        return valid.last?.0
    }
}

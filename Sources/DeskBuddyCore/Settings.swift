import Foundation

public struct PetSettings: Codable, Equatable {
    public var name: String = "Bamboo"
    public var sizeScale: Double = 1.0
    public var animationSpeed: Double = 1.0
    public var mode: PersonalityMode = .playful
    public var alwaysOnTop: Bool = true
    public var clickThrough: Bool = false
    public var isHidden: Bool = false

    public init() {}

    private enum CodingKeys: String, CodingKey {
        case name, sizeScale, animationSpeed, mode, alwaysOnTop, clickThrough, isHidden
    }

    // Tolerant decoding: new fields added in later versions never break old stored data.
    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        name = try c.decodeIfPresent(String.self, forKey: .name) ?? name
        sizeScale = try c.decodeIfPresent(Double.self, forKey: .sizeScale) ?? sizeScale
        animationSpeed = try c.decodeIfPresent(Double.self, forKey: .animationSpeed) ?? animationSpeed
        mode = try c.decodeIfPresent(PersonalityMode.self, forKey: .mode) ?? mode
        alwaysOnTop = try c.decodeIfPresent(Bool.self, forKey: .alwaysOnTop) ?? alwaysOnTop
        clickThrough = try c.decodeIfPresent(Bool.self, forKey: .clickThrough) ?? clickThrough
        isHidden = try c.decodeIfPresent(Bool.self, forKey: .isHidden) ?? isHidden
    }

    /// Returns a copy with every value forced into its legal range.
    public func validated() -> PetSettings {
        var s = self
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        s.name = trimmed.isEmpty ? "Bamboo" : String(trimmed.prefix(20))
        s.sizeScale = sizeScale.isFinite ? min(1.6, max(0.6, sizeScale)) : 1.0
        s.animationSpeed = animationSpeed.isFinite ? min(2.0, max(0.5, animationSpeed)) : 1.0
        return s
    }
}

public final class SettingsStore {
    private let defaults: UserDefaults
    private let key = "deskbuddy.settings.v1"

    public init(defaults: UserDefaults = .standard) { self.defaults = defaults }

    public func load() -> PetSettings {
        guard let data = defaults.data(forKey: key) else { return PetSettings() }
        do {
            return try JSONDecoder().decode(PetSettings.self, from: data).validated()
        } catch {
            NSLog("DeskBuddy: could not read settings (\(error)); using defaults.")
            return PetSettings()
        }
    }

    public func save(_ settings: PetSettings) {
        do {
            defaults.set(try JSONEncoder().encode(settings.validated()), forKey: key)
        } catch {
            NSLog("DeskBuddy: could not save settings: \(error)")
        }
    }

    public func reset() { defaults.removeObject(forKey: key) }
}

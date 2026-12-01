import Foundation

/// Short lines (they must fit a 2-line speech bubble).
public enum Dialogue {
    private static func pick(_ lines: [String], _ rng: RandomSource) -> String {
        lines[min(lines.count - 1, Int(rng.next() * Double(lines.count)))]
    }

    public static func greeting(name: String) -> String { "Hi! I'm \(name)!" }

    public static func line(for mood: Mood, rng: RandomSource) -> String {
        switch mood {
        case .happy: return pick(["Today is a good day!", "You're doing great!", "Life is nice."], rng)
        case .sleepy: return pick(["So sleepy...", "Five more minutes?", "Is it nap time?"], rng)
        case .playful: return pick(["Wanna play?", "Catch me if you can!", "Let's goooo!"], rng)
        case .curious: return pick(["What's that over there?", "Ooh, interesting...", "I wonder..."], rng)
        case .hungry: return pick(["I could go for a snack.", "Is it lunchtime yet?", "Tummy rumbles..."], rng)
        case .bored: return pick(["Psst. I'm bored.", "Entertain me?", "*sigh*"], rng)
        case .mischievous: return pick(["Hehe, I have a plan.", "Don't look at me.", "Who, me?"], rng)
        case .excited: return pick(["This is the best!", "I can't sit still!", "Yay yay yay!"], rng)
        case .annoyed: return pick(["Hmph.", "Not in the mood.", "Please stop poking."], rng)
        }
    }

    public static func petted(rng: RandomSource) -> String {
        pick(["Aww, thank you!", "That feels nice.", "More pets, please!", "Hehe!"], rng)
    }

    public static func tickled(rng: RandomSource) -> String {
        pick(["Hehe, that tickles!", "Stop it, hahaha!", "Ahh! Ticklish!"], rng)
    }

    public static func grumpy(rng: RandomSource) -> String {
        pick(["Okay, that's enough.", "I'm getting grumpy.", "Hey! Personal space!"], rng)
    }

    public static func snack(rng: RandomSource) -> String {
        pick(["Nom nom nom!", "Yum! Thank you!", "Delicious!"], rng)
    }

    public static func landed(rng: RandomSource) -> String {
        pick(["Oof!", "Ta-da!", "I meant to do that."], rng)
    }
}

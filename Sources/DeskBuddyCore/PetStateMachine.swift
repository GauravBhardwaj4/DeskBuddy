import Foundation

/// Finite state machine over `Activity`.
///
/// Rules (kept deliberately small and readable):
/// - Sleeping pets can only wake up (or be picked up).
/// - Only idle or yawning pets can fall asleep, and `wakeUp` only follows `sleep`.
/// - A dragged pet is released into `falling` or `idle`; a falling pet lands.
public struct PetStateMachine {
    public private(set) var current: Activity

    public init(initial: Activity = .idle) { current = initial }

    public static func isAllowed(from: Activity, to: Activity) -> Bool {
        if from == to { return false }
        if from == .sleep { return to == .wakeUp || to == .dragged }
        if to == .sleep { return from == .idle || from == .yawn }
        if to == .wakeUp { return false }
        if from == .dragged { return to == .falling || to == .idle }
        if from == .falling { return to == .land || to == .idle }
        return true
    }

    @discardableResult
    public mutating func transition(to next: Activity) -> Bool {
        guard Self.isAllowed(from: current, to: next) else { return false }
        current = next
        return true
    }

    /// For user/physics interrupts (grabbing the pet, gravity) that override the normal rules.
    public mutating func forceTransition(to next: Activity) { current = next }
}

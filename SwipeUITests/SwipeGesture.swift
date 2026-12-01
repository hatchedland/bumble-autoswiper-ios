import CoreGraphics
import Foundation

/// One finger drag, in coordinates normalised to the target window (0...1 on each axis; y grows downward).
/// Pure value type with no XCUITest dependency, so it can be generated and checked with any RNG.
///
/// Shaped after touch research (Touchalytics, thumb-reach studies) within what XCUITest can synthesise:
/// a straight drag with a chosen start, end, press time, speed and end hold. Curved paths, fingertip
/// size and pressure are not controllable through the public API.
struct SwipeGesture {
    enum Direction: String {
        /// Card decisions.
        case left, right
        /// Profile browsing: `up` moves the finger up (content scrolls down), `down` the reverse.
        case up, down
    }

    let direction: Direction
    let start: CGVector
    let end: CGVector
    let pressDuration: TimeInterval
    /// Drag speed in points per second.
    let velocity: CGFloat
    /// Time the finger rests at the end point before lifting.
    let holdDuration: TimeInterval

    // MARK: Card swipes

    /// Right-thumb resting zone: a bit right of centre and in the lower half of the screen.
    private static let cardStartX: ClosedRange<CGFloat> = 0.50...0.65
    private static let cardStartY: ClosedRange<CGFloat> = 0.55...0.72
    /// Left swipes run against the thumb's arc, so they end up shorter than right swipes.
    private static let leftEndX: ClosedRange<CGFloat> = 0.15...0.28
    private static let rightEndX: ClosedRange<CGFloat> = 0.78...0.90
    /// The thumb pivots near the bottom-right corner: moving left curves up, moving right curves down.
    private static let leftDrift: ClosedRange<CGFloat> = -0.08...0.02
    private static let rightDrift: ClosedRange<CGFloat> = -0.02...0.08

    /// Mostly quick flicks, with the occasional slow, deliberate drag.
    private static let slowDragChance = 0.2
    private static let flickVelocity: ClosedRange<CGFloat> = 900...2200
    private static let slowVelocity: ClosedRange<CGFloat> = 350...700
    /// Sometimes the finger pauses briefly at the edge before lifting.
    private static let holdChance = 0.15
    private static let holdDurationRange: ClosedRange<TimeInterval> = 0.03...0.12

    static func cardSwipe(
        leftPercent: Int,
        using rng: inout some RandomNumberGenerator
    ) -> SwipeGesture {
        let direction: Direction = Int.random(in: 1...100, using: &rng) <= leftPercent ? .left : .right
        let isSlow = Double.random(in: 0..<1, using: &rng) < slowDragChance

        let start = CGVector(
            dx: .random(in: cardStartX, using: &rng),
            dy: .random(in: cardStartY, using: &rng)
        )
        var endX = CGFloat.random(in: direction == .left ? leftEndX : rightEndX, using: &rng)
        // A slow drag carries little momentum, so push it further out to make sure the card commits.
        if isSlow { endX = direction == .left ? max(endX - 0.05, 0.08) : min(endX + 0.05, 0.94) }
        let drift = CGFloat.random(in: direction == .left ? leftDrift : rightDrift, using: &rng)

        return SwipeGesture(
            direction: direction,
            start: start,
            end: CGVector(dx: endX, dy: start.dy + drift),
            pressDuration: .random(in: 0.04...0.12, using: &rng),
            velocity: .random(in: isSlow ? slowVelocity : flickVelocity, using: &rng),
            holdDuration: Double.random(in: 0..<1, using: &rng) < holdChance
                ? .random(in: holdDurationRange, using: &rng) : 0
        )
    }

    // MARK: Profile scrolling

    private static let scrollX: ClosedRange<CGFloat> = 0.48...0.66
    private static let scrollLowY: ClosedRange<CGFloat> = 0.66...0.76
    private static let scrollHighY: ClosedRange<CGFloat> = 0.30...0.40
    private static let scrollVelocity: ClosedRange<CGFloat> = 600...1500

    /// A vertical drag through the profile. The thumb sweeps slightly sideways as it travels.
    static func profileScroll(
        _ direction: Direction,
        using rng: inout some RandomNumberGenerator
    ) -> SwipeGesture {
        precondition(direction == .up || direction == .down, "profileScroll takes .up or .down")

        let low = CGFloat.random(in: scrollLowY, using: &rng)
        let high = CGFloat.random(in: scrollHighY, using: &rng)
        let startX = CGFloat.random(in: scrollX, using: &rng)
        let endX = startX + .random(in: -0.04...0.02, using: &rng)

        return SwipeGesture(
            direction: direction,
            start: CGVector(dx: startX, dy: direction == .up ? low : high),
            end: CGVector(dx: endX, dy: direction == .up ? high : low),
            pressDuration: .random(in: 0.04...0.10, using: &rng),
            velocity: .random(in: scrollVelocity, using: &rng),
            holdDuration: 0
        )
    }
}

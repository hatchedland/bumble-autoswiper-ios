import Foundation

/// How long a person spends on things, and how they browse a profile before deciding.
/// Pure functions of the RNG, with no XCUITest dependency.
enum HumanBehavior {
    // MARK: Pacing

    /// Human reaction and reading times are right-skewed: mostly short, with an occasional long one.
    /// A log-normal distribution models that; median and spread are in seconds.
    static func logNormal(
        median: Double,
        sigma: Double,
        clampedTo range: ClosedRange<Double>,
        using rng: inout some RandomNumberGenerator
    ) -> TimeInterval {
        // Box–Muller transform for a standard normal sample.
        let u1 = Double.random(in: Double.leastNonzeroMagnitude..<1, using: &rng)
        let u2 = Double.random(in: 0..<1, using: &rng)
        let normal = (-2 * log(u1)).squareRoot() * cos(2 * .pi * u2)
        return min(max(median * exp(sigma * normal), range.lowerBound), range.upperBound)
    }

    /// Time spent looking at a card before swiping. Sometimes a profile holds attention much longer.
    static func decisionPause(using rng: inout some RandomNumberGenerator) -> TimeInterval {
        if Double.random(in: 0..<1, using: &rng) < 0.10 {
            return logNormal(median: 7, sigma: 0.35, clampedTo: 4...15, using: &rng)
        }
        return logNormal(median: 2.0, sigma: 0.5, clampedTo: 0.7...8, using: &rng)
    }

    /// Time spent on one photo or section while scrolling a profile.
    static func browsePause(using rng: inout some RandomNumberGenerator) -> TimeInterval {
        logNormal(median: 1.6, sigma: 0.45, clampedTo: 0.6...6, using: &rng)
    }

    /// Short gap between scroll gestures when heading back to the top.
    static func returnScrollPause(using rng: inout some RandomNumberGenerator) -> TimeInterval {
        .random(in: 0.25...0.7, using: &rng)
    }

    /// Lets the card-out animation finish before the next profile is looked at.
    static func settlePause(using rng: inout some RandomNumberGenerator) -> TimeInterval {
        .random(in: 0.6...1.4, using: &rng)
    }

    // MARK: Profile browsing

    /// How many times to scroll down through a profile before deciding. Usually zero.
    static func profileScrollCount(using rng: inout some RandomNumberGenerator) -> Int {
        let roll = Double.random(in: 0..<1, using: &rng)
        switch roll {
        case ..<0.65: return 0
        case ..<0.85: return 1
        case ..<0.95: return 2
        default: return .random(in: 3...4, using: &rng)
        }
    }

    // MARK: Sessions

    static func sessionLength(
        minutes range: ClosedRange<Double>,
        using rng: inout some RandomNumberGenerator
    ) -> TimeInterval {
        .random(in: range, using: &rng) * 60
    }

    static func breakLength(
        minutes range: ClosedRange<Double>,
        using rng: inout some RandomNumberGenerator
    ) -> TimeInterval {
        .random(in: range, using: &rng) * 60
    }
}

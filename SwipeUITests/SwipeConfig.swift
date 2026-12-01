import Foundation

/// Run settings, read from the environment that `run.sh` passes in
/// (`TEST_RUNNER_<NAME>` on the host becomes `<NAME>` inside the test runner).
struct SwipeConfig {
    /// Bundle ID of the app being swiped.
    static let targetBundleID = "com.moxco.bumble"

    static let defaultLeftPercent = 15
    static let defaultSessionMinutes: ClosedRange<Double> = 5...20
    static let defaultBreakMinutes: ClosedRange<Double> = 10...40

    /// Number of card swipes to perform. `nil` means run until the test is stopped.
    let swipeLimit: Int?
    /// Chance (0–100) that a swipe goes left.
    let leftPercent: Int
    /// How long one swiping session lasts before a break, in minutes.
    let sessionMinutes: ClosedRange<Double>
    /// How long a break lasts, in minutes. `nil` means never take breaks.
    let breakMinutes: ClosedRange<Double>?

    init(environment: [String: String] = ProcessInfo.processInfo.environment) {
        let count = environment["SWIPE_COUNT"].flatMap(Int.init) ?? 0
        swipeLimit = count > 0 ? count : nil

        let left = environment["SWIPE_LEFT_PCT"].flatMap(Int.init) ?? Self.defaultLeftPercent
        leftPercent = min(max(left, 0), 100)

        let session = environment["SESSION_MINUTES"].flatMap(Self.parseRange) ?? Self.defaultSessionMinutes
        sessionMinutes = session.lowerBound > 0 ? session : Self.defaultSessionMinutes

        let breaks = environment["BREAK_MINUTES"].flatMap(Self.parseRange) ?? Self.defaultBreakMinutes
        breakMinutes = breaks.upperBound > 0 ? breaks : nil
    }

    /// Parses `"12"` or `"5-20"` into a closed range. Returns `nil` for anything else.
    static func parseRange(_ text: String) -> ClosedRange<Double>? {
        let parts = text.split(separator: "-", omittingEmptySubsequences: false).map { Double($0) }
        switch parts.count {
        case 1:
            guard let value = parts[0], value >= 0 else { return nil }
            return value...value
        case 2:
            guard let low = parts[0], let high = parts[1], low >= 0, low <= high else { return nil }
            return low...high
        default:
            return nil
        }
    }
}

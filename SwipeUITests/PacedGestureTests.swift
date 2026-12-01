import XCTest

@MainActor
final class PacedGestureTests: XCTestCase {
    private static let appLaunchTimeout: TimeInterval = 15

    private var app: XCUIApplication!
    private var window: XCUIElement!
    private var rng = SystemRandomNumberGenerator()

    func testVariableSwipePacing() throws {
        continueAfterFailure = false

        let config = SwipeConfig()
        app = XCUIApplication(bundleIdentifier: SwipeConfig.targetBundleID)
        bringAppForward()

        // Bumble exposes no accessibility identifier for the card stack, so gesture across the window.
        window = app.windows.firstMatch
        XCTAssertTrue(window.waitForExistence(timeout: Self.appLaunchTimeout), "No app window found.")

        var completed = 0
        var session = 1
        var sessionEnds = Date().addingTimeInterval(
            HumanBehavior.sessionLength(minutes: config.sessionMinutes, using: &rng)
        )

        while config.swipeLimit.map({ completed < $0 }) ?? true {
            if let breakMinutes = config.breakMinutes, Date() >= sessionEnds {
                let length = HumanBehavior.breakLength(minutes: breakMinutes, using: &rng)
                print("Break: \(Int(length / 60)) min after session \(session) (\(completed) swipes so far)")
                Thread.sleep(forTimeInterval: length)

                session += 1
                bringAppForward()
                sessionEnds = Date().addingTimeInterval(
                    HumanBehavior.sessionLength(minutes: config.sessionMinutes, using: &rng)
                )
                print("Session \(session) started")
            }

            let scrolls = browseProfile()

            Thread.sleep(forTimeInterval: HumanBehavior.decisionPause(using: &rng))
            try ensureAppInForeground(completed: completed)

            let swipe = SwipeGesture.cardSwipe(leftPercent: config.leftPercent, using: &rng)
            perform(swipe)

            completed += 1
            let browsed = scrolls > 0 ? " (scrolled profile \(scrolls)x)" : ""
            print("Swipe \(completed): \(swipe.direction.rawValue)\(browsed)")

            Thread.sleep(forTimeInterval: HumanBehavior.settlePause(using: &rng))
        }
    }

    /// Sometimes scroll down through the profile's photos and bio, then return to the top
    /// so the card is back in place for the left/right decision. Returns how many scrolls were made.
    private func browseProfile() -> Int {
        let scrolls = HumanBehavior.profileScrollCount(using: &rng)
        guard scrolls > 0 else { return 0 }

        Thread.sleep(forTimeInterval: HumanBehavior.browsePause(using: &rng))
        for _ in 0..<scrolls {
            guard app.state == .runningForeground else { return scrolls }
            perform(.profileScroll(.up, using: &rng))
            Thread.sleep(forTimeInterval: HumanBehavior.browsePause(using: &rng))
        }
        for _ in 0..<scrolls {
            guard app.state == .runningForeground else { return scrolls }
            perform(.profileScroll(.down, using: &rng))
            Thread.sleep(forTimeInterval: HumanBehavior.returnScrollPause(using: &rng))
        }
        return scrolls
    }

    private func bringAppForward() {
        app.activate()
        XCTAssertTrue(
            app.wait(for: .runningForeground, timeout: Self.appLaunchTimeout),
            "\(SwipeConfig.targetBundleID) did not come to the foreground. Is it installed and the phone unlocked?"
        )
    }

    /// Never swipe blindly on another app (incoming call, notification tap, app switcher).
    private func ensureAppInForeground(completed: Int) throws {
        guard app.state == .runningForeground else {
            throw AppLeftForeground(swipesCompleted: completed)
        }
    }

    private func perform(_ gesture: SwipeGesture) {
        let start = window.coordinate(withNormalizedOffset: gesture.start)
        let end = window.coordinate(withNormalizedOffset: gesture.end)
        start.press(
            forDuration: gesture.pressDuration,
            thenDragTo: end,
            withVelocity: XCUIGestureVelocity(gesture.velocity),
            thenHoldForDuration: gesture.holdDuration
        )
    }
}

private struct AppLeftForeground: LocalizedError {
    let swipesCompleted: Int
    var errorDescription: String? {
        "Bumble left the foreground after \(swipesCompleted) swipes; stopping."
    }
}

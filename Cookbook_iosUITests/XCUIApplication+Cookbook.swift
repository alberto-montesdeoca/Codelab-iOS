import XCTest

extension XCUIApplication {
    /// Launches the app on the in-memory fake (no network, no database) in English, so tests can
    /// match visible text and the audit's English issue descriptions.
    @MainActor
    static func launchedWithFake() -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["-UITestFake", "-AppleLanguages", "(en)", "-AppleLocale", "en_US"]
        app.launch()
        return app
    }

    /// A list row's text is one combined element: "<title>, <cuisine> · <minutes> · <difficulty>".
    func row(titled title: String) -> XCUIElement {
        staticTexts.matching(NSPredicate(format: "label BEGINSWITH %@", "\(title),")).firstMatch
    }
}

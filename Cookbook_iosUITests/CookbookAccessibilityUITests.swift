import XCTest

/// Runs the system accessibility audit on the recipe list, against the in-memory fake.
final class CookbookAccessibilityUITests: XCTestCase {
    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    @MainActor
    func testRecipeListPassesTheAccessibilityAudit() throws {
        let app = XCUIApplication.launchedWithFake()

        XCTAssertTrue(app.staticTexts["Classic Margherita Pizza"].waitForExistence(timeout: 10))

        try app.performAccessibilityAudit { issue in
            // The system `.secondary` style is borderline for this heuristic: the audit reports
            // "Contrast nearly passed" on it but does not fail it. Every other issue fails the test.
            // The launch pins English, so the description text is stable.
            issue.auditType == .contrast && issue.compactDescription == "Contrast nearly passed"
        }
    }
}

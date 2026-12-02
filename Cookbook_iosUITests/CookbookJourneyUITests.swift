import XCTest

/// The main journey, run against the in-memory fake: favourite a recipe, filter, open its detail.
final class CookbookJourneyUITests: XCTestCase {
    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    @MainActor
    func testFavouriteFilterAndOpenDetail() {
        let app = XCUIApplication()
        app.launchArguments = ["-UITestFake"]
        app.launch()

        // The favourite control is a toggle, so VoiceOver (and XCUITest) expose it as a switch.
        let favouriteToggle = app.switches["Favourite, Classic Margherita Pizza"]
        XCTAssertTrue(favouriteToggle.waitForExistence(timeout: 10))
        favouriteToggle.tap()

        // The labelled row wraps the real switch; tapping the row's centre would miss it.
        let filter = app.switches["Favourites only"].switches.firstMatch
        XCTAssertTrue(filter.waitForExistence(timeout: 5))
        filter.tap()

        // A row's text is one combined element: "<title>, <cuisine> · <minutes> · <difficulty>".
        let favouriteRow = row(titled: "Classic Margherita Pizza", in: app)
        XCTAssertTrue(favouriteRow.waitForExistence(timeout: 5))
        for title in ["Chocolate Chip Cookies", "Vegetarian Stir-Fry", "Garlic Toast"] {
            XCTAssertTrue(waitForDisappearance(of: row(titled: title, in: app)), "\(title) is still listed")
        }

        favouriteRow.tap()

        XCTAssertTrue(app.navigationBars["Classic Margherita Pizza"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["Ingredients"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["A pizza stone gives the crust a crisper base."].exists)
    }

    /// Waits for the list to drop `element`, since filtering updates the rows asynchronously.
    private func waitForDisappearance(of element: XCUIElement, timeout: TimeInterval = 5) -> Bool {
        let gone = XCTNSPredicateExpectation(predicate: NSPredicate(format: "exists == false"), object: element)
        return XCTWaiter().wait(for: [gone], timeout: timeout) == .completed
    }

    private func row(titled title: String, in app: XCUIApplication) -> XCUIElement {
        app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH %@", "\(title),")).firstMatch
    }
}

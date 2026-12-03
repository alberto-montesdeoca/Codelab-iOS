import XCTest

/// The main journey, run against the in-memory fake: favourite a recipe, filter, open its detail.
final class CookbookJourneyUITests: XCTestCase {
    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    @MainActor
    func testFavouriteFilterAndOpenDetail() {
        let app = XCUIApplication.launchedWithFake()
        let others = ["Chocolate Chip Cookies", "Vegetarian Stir-Fry", "Garlic Toast"]

        // The favourite control is a toggle, so VoiceOver (and XCUITest) expose it as a switch.
        let favouriteToggle = app.switches["Favourite, Classic Margherita Pizza"]
        XCTAssertTrue(favouriteToggle.waitForExistence(timeout: 10))
        for title in others {
            XCTAssertTrue(app.row(titled: title).exists, "\(title) is not listed before filtering")
        }
        favouriteToggle.tap()

        // The labelled row wraps the real switch; tapping the row's centre would miss it.
        let filter = app.switches["Favourites only"].switches.firstMatch
        XCTAssertTrue(filter.waitForExistence(timeout: 5))
        filter.tap()

        let favouriteRow = app.row(titled: "Classic Margherita Pizza")
        XCTAssertTrue(favouriteRow.waitForExistence(timeout: 5))
        for title in others {
            XCTAssertTrue(waitForDisappearance(of: app.row(titled: title)), "\(title) is still listed")
        }

        favouriteRow.tap()

        XCTAssertTrue(app.navigationBars["Classic Margherita Pizza"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["Ingredients"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["A pizza stone gives the crust a crisper base."].waitForExistence(timeout: 5))
    }

    @MainActor
    func testDetailWithoutNotesHasNoNotesSection() {
        let app = XCUIApplication.launchedWithFake()

        let row = app.row(titled: "Garlic Toast")
        XCTAssertTrue(row.waitForExistence(timeout: 10))
        row.tap()

        XCTAssertTrue(app.staticTexts["Ingredients"].waitForExistence(timeout: 5))
        XCTAssertFalse(app.staticTexts["Notes"].exists)
    }

    /// Waits for the list to drop `element`, since filtering updates the rows asynchronously.
    private func waitForDisappearance(of element: XCUIElement, timeout: TimeInterval = 5) -> Bool {
        let gone = XCTNSPredicateExpectation(predicate: NSPredicate(format: "exists == false"), object: element)
        return XCTWaiter().wait(for: [gone], timeout: timeout) == .completed
    }
}

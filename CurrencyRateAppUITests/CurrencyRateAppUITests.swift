import XCTest

// plus picker search & error flows.
final class CurrencyRateAppUITests: XCTestCase {

    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    @MainActor
    private func launchApp(extraArguments: [String] = []) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["--uitesting"] + extraArguments
        app.launch()
        return app
    }

    @MainActor
    private func scrollUntilVisible(
        _ element: XCUIElement,
        in scrollView: XCUIElement,
        maxSwipes: Int = 15
    ) {
        var remainingSwipes = maxSwipes
        while !element.isHittable && remainingSwipes > 0 {
            scrollView.swipeUp()
            remainingSwipes -= 1
        }
    }

    @MainActor
    func testCurrencyRateDisplaysUSACurrencyCorrectly() {
        let app = launchApp()
        let rateList = app.scrollViews["currency_rate_list"]
        XCTAssertTrue(rateList.waitForExistence(timeout: 5))

        let usaName = app.staticTexts["United States"]
        scrollUntilVisible(usaName, in: rateList)

        XCTAssertTrue(usaName.exists)
        XCTAssertTrue(app.staticTexts["USD"].exists)
        XCTAssertTrue(app.staticTexts["1.0"].exists)
    }

    @MainActor
    func testScrollingToSGDCurrencyDisplaysCorrectly() {
        let app = launchApp()
        let rateList = app.scrollViews["currency_rate_list"]
        XCTAssertTrue(rateList.waitForExistence(timeout: 5))

        let sgdLabel = app.staticTexts["Singapore Dollar"]
        scrollUntilVisible(sgdLabel, in: rateList)

        XCTAssertTrue(sgdLabel.isHittable)
        XCTAssertTrue(app.staticTexts["SGD"].exists)
    }

    @MainActor
    func testTypingAmountUpdatesTextFieldAndRecalculates() {
        let app = launchApp()
        let amountField = app.textFields["currency_amount"]
        XCTAssertTrue(amountField.waitForExistence(timeout: 5))

        amountField.tap()
        if let currentValue = amountField.value as? String, !currentValue.isEmpty {
            let deleteString = String(repeating: XCUIKeyboardKey.delete.rawValue, count: currentValue.count)
            amountField.typeText(deleteString)
        }
        amountField.typeText("995")

        XCTAssertEqual(amountField.value as? String, "995")

        let getRatesButton = app.buttons["get_rates_button"]
        XCTAssertTrue(getRatesButton.waitForExistence(timeout: 5))
        getRatesButton.tap()

        XCTAssertTrue(app.scrollViews["currency_rate_list"].waitForExistence(timeout: 5))
    }

    @MainActor
    func testCurrencyPickerSearchAndSelectionUpdatesConverter() {
        let app = launchApp()
        let selectorButton = app.buttons["currency_selector_button"]
        XCTAssertTrue(selectorButton.waitForExistence(timeout: 5))
        selectorButton.tap()

        let searchField = app.textFields["currency_search_input"]
        XCTAssertTrue(searchField.waitForExistence(timeout: 5))
        searchField.tap()
        searchField.typeText("Euro")

        let eurRow = app.buttons["currency_picker_row_EUR"]
        XCTAssertTrue(eurRow.waitForExistence(timeout: 5))
        eurRow.tap()

        // Picker dismisses and main converter updates to EUR
        XCTAssertFalse(searchField.waitForExistence(timeout: 2))
        XCTAssertTrue(app.staticTexts["EUR"].waitForExistence(timeout: 5))
    }

    @MainActor
    func testErrorStateDisplaysWhenServiceFailsOffline() {
        let app = launchApp(extraArguments: ["--uitesting-error"])
        let errorTitle = app.staticTexts["Oops! Something went wrong"]
        XCTAssertTrue(errorTitle.waitForExistence(timeout: 5))
    }
}

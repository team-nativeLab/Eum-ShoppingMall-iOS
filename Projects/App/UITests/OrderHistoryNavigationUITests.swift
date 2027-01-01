import XCTest

final class OrderHistoryNavigationUITests: XCTestCase {
    @MainActor
    func testEmptyOrderStateBrowsesProductsAndReturnsToHistory() {
        let app = XCUIApplication()
        app.launchWithLocalData()

        XCTAssertTrue(app.staticTexts["안전맛집"].waitForExistence(timeout: 10))
        app.buttons["home-tab-마이"].tap()
        XCTAssertTrue(app.staticTexts["마이페이지"].waitForExistence(timeout: 5))
        app.buttons["주문내역"].tap()
        XCTAssertTrue(app.staticTexts["주문내역"].waitForExistence(timeout: 5))

        app.buttons["order-history-filter-배송준비"].tap()
        XCTAssertTrue(app.staticTexts["주문 내역이 없습니다"].waitForExistence(timeout: 5))
        let emptyHistoryScreenshot = XCTAttachment(screenshot: app.screenshot())
        emptyHistoryScreenshot.name = "A16e-order-history-filter-empty"
        emptyHistoryScreenshot.lifetime = .keepAlways
        add(emptyHistoryScreenshot)
        let browseProductsButton = app.buttons["order-history-browse-products"]
        XCTAssertTrue(browseProductsButton.exists)
        XCTAssertTrue(browseProductsButton.isEnabled)
        browseProductsButton.tap()

        XCTAssertTrue(app.staticTexts["전체 제품"].waitForExistence(timeout: 5))
        app.buttons["product-list-back"].tap()
        XCTAssertTrue(app.staticTexts["주문 내역이 없습니다"].waitForExistence(timeout: 5))
        XCTAssertTrue(browseProductsButton.exists)
    }

    @MainActor
    func testTrueEmptyOrderHistoryMatchesA16eFigma() {
        let app = XCUIApplication()
        app.launchArguments = ["-debug-screen", "A-16e"]
        app.launch()

        XCTAssertTrue(app.staticTexts["주문내역"].waitForExistence(timeout: 10))
        XCTAssertTrue(app.staticTexts["주문 내역이 없습니다"].exists)
        XCTAssertTrue(app.buttons["order-history-browse-products"].exists)
        XCTAssertEqual(app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "order-history-filter-")).count, 0)
        XCTAssertFalse(app.buttons["조회 기간, 최근 3개월"].exists)

        let screenshot = XCTAttachment(screenshot: app.screenshot())
        screenshot.name = "A16e-order-history-empty"
        screenshot.lifetime = .keepAlways
        add(screenshot)
    }
}

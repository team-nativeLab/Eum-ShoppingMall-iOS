import XCTest
@testable import EumShoppingMall

final class EventsAPIMappingTests: XCTestCase {
    func testMapsRemoteEventFieldsAndSections() throws {
        let response = APIShopEventResponse(
            id: 42,
            title: "Winter event",
            subtitle: "Seasonal offers",
            status: "ONGOING",
            startAt: "2026-11-01T00:00:00Z",
            endAt: "2026-11-30T00:00:00Z",
            eyebrow: nil,
            heroTitle: nil,
            heroDescription: "Event introduction",
            body: nil,
            sections: [APIShopEventSectionResponse(heading: "Benefit", body: "Discount")],
            searchKeyword: nil
        )

        let event = try XCTUnwrap(EventItem.map(response))
        XCTAssertEqual(event.id, "42")
        XCTAssertEqual(event.title, "Winter event")
        XCTAssertEqual(event.period, "11.01–11.30")
        XCTAssertEqual(event.detailBody, "Event introduction")
        XCTAssertEqual(event.detailSections, ["Benefit\nDiscount"])
        XCTAssertTrue(event.isRemote)
    }

    func testSkipsRemoteEventsWithoutIDOrTitle() {
        let missingID = APIShopEventResponse(
            id: nil, title: "Event", subtitle: nil, status: nil, startAt: nil, endAt: nil,
            eyebrow: nil, heroTitle: nil, heroDescription: nil, body: nil, sections: nil, searchKeyword: nil
        )
        let missingTitle = APIShopEventResponse(
            id: 1, title: nil, subtitle: nil, status: nil, startAt: nil, endAt: nil,
            eyebrow: nil, heroTitle: nil, heroDescription: nil, body: nil, sections: nil, searchKeyword: nil
        )

        XCTAssertNil(EventItem.map(missingID))
        XCTAssertNil(EventItem.map(missingTitle))
    }
}

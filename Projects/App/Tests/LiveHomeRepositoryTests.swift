import XCTest
@testable import EumShoppingMall

final class LiveHomeRepositoryTests: XCTestCase {
    override func setUp() {
        StubURLProtocol.reset()
        let product = #"""
        {
          "id":7,"name":"안전모","brand":"브랜드 A","price":18000,
          "priceVisible":true,"soldOut":false,"optionRequired":false,"rating":4.8,"reviewCount":12
        }
        """#
        StubURLProtocol.stubs["/api/v1/home"] = [
            .init(status: 200, body: """
            {"success":true,"code":"SUCCESS","message":"OK","data":{"heroSlides":[],"featuredProducts":[\(product)],"newProducts":[]}}
            """)
        ]
        StubURLProtocol.stubs["/api/v1/categories"] = [
            .init(status: 200, body: #"""
            {"success":true,"code":"SUCCESS","message":"OK","data":[{"id":2,"parentId":null,"name":"안전용품","slug":"head-protection"}]}
            """#)
        ]
    }

    override func tearDown() {
        StubURLProtocol.reset()
    }

    func testHomeRepositoryLoadsHomeAndCategoriesFromAPI() async throws {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.protocolClasses = [StubURLProtocol.self]
        let api = ShoppingMallAPI(
            configuration: try APIConfiguration(baseURL: XCTUnwrap(URL(string: "https://api.test.example"))),
            session: URLSession(configuration: configuration)
        )
        let repository = LiveHomeRepository(api: api)

        let content = try await repository.fetchHome()

        XCTAssertEqual(content.categories.map(\.title), ["안전용품"])
        XCTAssertEqual(content.categories.first?.iconName, "CategoryHardHat")
        XCTAssertEqual(content.recommendedProducts.first?.title, "안전모")
        XCTAssertEqual(content.recommendedProducts.first?.price, "₩18,000")
        XCTAssertEqual(Set(StubURLProtocol.requests.compactMap { $0.url?.path }), ["/api/v1/home", "/api/v1/categories"])
    }
}

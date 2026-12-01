import Foundation

struct LiveHomeRepository: HomeRepository {
    private let api: ShoppingMallAPI?

    init(api: ShoppingMallAPI? = try? ShoppingMallAPI()) {
        self.api = api
    }

    func fetchHome() async throws -> HomeContent {
        guard let api else { throw APIClientError.missingBaseURL }
        async let homeResponse = api.storefront.home()
        async let categoryResponse = api.catalog.categories()
        let (home, categories) = try await (homeResponse, categoryResponse)

        let hero = home.heroSlides?.first.map { slide in
            HomeHeroContent(
                eyebrow: slide.eyebrow,
                title: slide.title.joined(separator: "\n"),
                subtitle: slide.description ?? slide.tagline?.joined(separator: " ") ?? "",
                imageName: "HomeHeroSafety",
                actionTitle: slide.ctaLabel
            )
        } ?? HomeHeroContent(
            eyebrow: "Safe Tomorrow",
            title: "사람이 있는 곳에,\n더 안전한 내일을.",
            subtitle: "현장의 안전이, 모두의 일상을 지킵니다.",
            imageName: "HomeHeroSafety",
            actionTitle: "제품 둘러보기"
        )

        return HomeContent(
            categories: categories.compactMap { category in
                guard category.parentId == nil, let id = category.id, let name = category.name else { return nil }
                let iconName = category.iconKey ?? (category.slug == "head-protection" ? "CategoryHardHat" : "CategoryAll")
                return HomeCategory(id: String(id), title: name, iconName: iconName)
            },
            hero: hero,
            recommendedProducts: (home.featuredProducts ?? []).map(HomeProduct.init(summary:)),
            bestSellerProducts: (home.newProducts ?? []).map(HomeProduct.init(summary:)),
            cartCount: 0
        )
    }
}

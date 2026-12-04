import Combine
import Foundation

struct ProductReviewItem: Identifiable, Equatable {
    let id: String
    let author: String
    let date: String
    let rating: Double
    let option: String
    let content: String
    let photoCount: Int
}

/// Product reviews: Figma samples in sample runs, `GET /products/{id}/reviews` in real runs.
@MainActor
final class ProductReviewsViewModel: ObservableObject {
    typealias Loaded = (APIPage<APIProductReviewResponse>, APIProductReviewSummaryResponse)
    typealias Load = (_ productID: Int64, _ sort: String) async throws -> Loaded

    let usesSamples: Bool
    private let productID: Int64?
    private let load: Load

    @Published private(set) var reviews: [ProductReviewItem]
    @Published private(set) var averageRating: Double?
    @Published private(set) var totalCount: Int
    @Published private(set) var isLoading = false

    init(product: HomeProduct, usesSamples: Bool? = nil, load: Load? = nil) {
        let usesSamples = usesSamples ?? CatalogRepository.usesLocalSamples
        self.usesSamples = usesSamples
        productID = Int64(product.id)
        self.load = load ?? { productID, sort in
            guard let api = AppServices.shared.api else { throw APIClientError.missingBaseURL }
            async let page = api.reviews.reviews(productID: productID, sort: sort, size: 50)
            async let summary = api.reviews.reviewSummary(productID: productID)
            return try await (page, summary)
        }
        reviews = usesSamples ? Self.samples : []
        averageRating = usesSamples ? 4.7 : nil
        totalCount = usesSamples ? Self.samples.count : 0
    }

    func reload(sort: String = "최신순") async {
        guard !usesSamples, let productID else { return }
        isLoading = true
        defer { isLoading = false }
        do {
            let (page, summary) = try await load(productID, Self.serverSort(sort))
            reviews = page.content.map(Self.item)
            averageRating = summary.averageRating
            totalCount = Int(summary.totalCount ?? Int64(reviews.count))
        } catch {
            reviews = []
        }
    }

    static func serverSort(_ title: String) -> String {
        switch title {
        case "평점 높은순": "rating,desc"
        case "평점 낮은순": "rating,asc"
        default: "createdAt,desc"
        }
    }

    static func item(_ review: APIProductReviewResponse) -> ProductReviewItem {
        ProductReviewItem(
            id: review.id.map(String.init) ?? UUID().uuidString,
            author: review.authorName ?? "구매자",
            date: LegalDocumentViewModel.dateText(review.createdAt) ?? "",
            rating: Double(review.rating ?? 0),
            option: review.optionLabel ?? "",
            content: review.content ?? "",
            photoCount: 0
        )
    }

    static let samples = [
        ProductReviewItem(
            id: "sample-1", author: "이*현", date: "2026.10.20", rating: 5, option: "화이트 · 조절형",
            content: "가볍고 튼튼해요. 내관 조절이 쉬워 현장에서 오래 착용해도 편합니다.", photoCount: 2
        ),
        ProductReviewItem(
            id: "sample-2", author: "박*은", date: "2026.10.12", rating: 4, option: "화이트",
            content: "마감이 깔끔하고 착용감이 안정적입니다. 배송도 빠르게 도착했어요.", photoCount: 0
        ),
        ProductReviewItem(
            id: "sample-3", author: "최*민", date: "2026.10.05", rating: 4, option: "화이트 · 조절형",
            content: "가볍고 착용과 조절이 편리해 작업할 때 유용합니다.", photoCount: 1
        )
    ]
}

/// Review writing: finds the delivered order item for this product, then `POST /products/{id}/reviews`.
@MainActor
final class ProductReviewRegistrationViewModel: ObservableObject {
    enum Eligibility: Equatable {
        case checking
        case eligible(orderItemID: Int64, option: String)
        case notEligible
    }

    let usesSamples: Bool
    private let productID: Int64?

    @Published private(set) var eligibility: Eligibility
    @Published private(set) var isSubmitting = false

    init(product: HomeProduct, usesSamples: Bool? = nil) {
        let usesSamples = usesSamples ?? CatalogRepository.usesLocalSamples
        self.usesSamples = usesSamples
        productID = Int64(product.id)
        eligibility = usesSamples ? .eligible(orderItemID: 0, option: "화이트 · 조절형") : .checking
    }

    func checkEligibility() async {
        guard !usesSamples else { return }
        guard let productID, let items = try? await AppServices.shared.myReviewableItems(),
              let item = items.first(where: { $0.productId == productID }), let orderItemID = item.orderItemId else {
            eligibility = .notEligible
            return
        }
        eligibility = .eligible(orderItemID: orderItemID, option: item.optionLabel ?? "")
    }

    /// Returns an error message, or nil when the review was saved.
    func submit(rating: Int, content: String) async -> String? {
        guard !usesSamples else { return nil }
        guard let productID, case let .eligible(orderItemID, _) = eligibility else {
            return "배송이 완료된 주문 상품만 리뷰를 작성할 수 있어요."
        }
        isSubmitting = true
        defer { isSubmitting = false }
        do {
            try await AppServices.shared.createReview(
                productID: productID,
                request: APIProductReviewCreateRequest(orderItemId: orderItemID, rating: rating, content: content)
            )
            return nil
        } catch {
            return PasswordLookupViewModel.message(for: error, fallback: "리뷰를 등록하지 못했어요. 잠시 후 다시 시도해 주세요.")
        }
    }
}

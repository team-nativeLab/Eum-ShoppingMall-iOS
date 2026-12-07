import SwiftUI

struct ProductDetailRelatedSection: View {
    @State private var favoriteProductIDs = Set<String>()

    /// Server related products (real runs); sample runs ignore it and keep the Figma cards.
    var liveProducts: [HomeProduct] = []
    let onProductTap: (HomeProduct) -> Void

    private var products: [HomeProduct] { CatalogRepository.usesLocalSamples ? sampleProducts : liveProducts }

    private let sampleProducts = [
        HomeProduct(
            id: "related-boots",
            title: "경량 안전화 4인치",
            price: "₩54,000",
            imageName: nil,
            isFavorite: false,
            isSoldOut: false,
            isPriceHidden: false,
            priceAmount: 54_000,
            brand: "브랜드 B",
            rating: 4.7,
            reviewCount: 6
        ),
        HomeProduct(
            id: "related-harness",
            title: "전신 안전벨트",
            price: nil,
            imageName: nil,
            isFavorite: false,
            isSoldOut: false,
            isPriceHidden: true,
            brand: "브랜드 C",
            rating: 0,
            reviewCount: 0
        ),
        HomeProduct(
            id: "related-gloves",
            title: "코팅 장갑 10켤레",
            price: "₩12,000",
            imageName: nil,
            isFavorite: false,
            isSoldOut: false,
            isPriceHidden: false,
            priceAmount: 12_000,
            brand: "브랜드 A",
            rating: 4.5,
            reviewCount: 3
        )
    ]

    var body: some View {
        if !products.isEmpty { content }
    }

    private var content: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("함께 보면 좋은 제품")
                .font(EUMTypography.labelLarge)
                .tracking(-0.16)
                .foregroundStyle(EUMColor.text1SwiftUI)
                .padding(.horizontal, 20)

            ScrollView(.horizontal) {
                HStack(alignment: .top, spacing: 12) {
                    ForEach(products) { product in
                        EUMProductCard(
                            title: product.title,
                            price: product.price,
                            layout: .carousel,
                            imageURL: product.imageURL,
                            isPriceHidden: product.isPriceHidden,
                            rating: product.rating,
                            reviewCount: product.reviewCount,
                            isFavorite: favoriteProductIDs.contains(product.id),
                            onFavoriteTap: { toggleFavorite(productID: product.id) },
                            onTap: { onProductTap(product) },
                            favoriteAccessibilityIdentifier: "related-favorite-\(product.id)"
                        )
                    }
                }
                .padding(.horizontal, 20)
            }
            .scrollIndicators(.hidden)
        }
        .padding(.top, 8)
        .padding(.bottom, 24)
        .id("related")
    }

    private func toggleFavorite(productID: String) {
        if favoriteProductIDs.contains(productID) {
            favoriteProductIDs.remove(productID)
        } else {
            favoriteProductIDs.insert(productID)
        }
    }
}

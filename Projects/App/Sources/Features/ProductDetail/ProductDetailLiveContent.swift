import SwiftUI

extension ProductDetailContent {
    /// Real-run detail built from `GET /products/{id}` and `GET /shipping-policy`. Empty server values are left out.
    @MainActor
    init(product: HomeProduct, server: APIProductDetail, shipping: APIShippingPolicyResponse?) {
        self.init(product: product)
        let brandName = server.brand.nonEmptyText ?? product.brand.nonEmptyText ?? ""
        brand = brandName
        title = server.name.nonEmptyText ?? product.title
        let fullDescription = server.description.nonEmptyText
        description = server.summary.nonEmptyText ?? fullDescription ?? ""
        longDescription = fullDescription
        rating = server.rating ?? product.rating
        reviewCount = server.reviewCount ?? reviewCount
        certification = (server.certifications ?? []).compactMap { $0.label.nonEmptyText }
            .joined(separator: ", ").nonEmptyText ?? "-"

        var rows: [ProductDetailSpecification] = []
        if let model = server.modelName.nonEmptyText {
            rows.append(ProductDetailSpecification(label: "모델명", value: model))
        }
        rows += (server.specifications ?? []).compactMap { row in
            guard let label = row.label.nonEmptyText, let value = row.value.nonEmptyText else { return nil }
            return ProductDetailSpecification(label: label, value: value)
        }
        if let origin = server.countryOfOrigin.nonEmptyText {
            rows.append(ProductDetailSpecification(label: "원산지", value: origin))
        }
        if !brandName.isEmpty {
            rows.append(ProductDetailSpecification(label: "제조사", value: brandName))
        }
        specifications = rows
        shippingPolicy = ProductShippingPolicy(server: shipping, estimate: server.shippingEstimate.nonEmptyText)
        detailImageURL = Self.imageURLs(server).dropFirst().first
    }

    /// Shipping policy only, for when the product detail itself could not be loaded.
    @MainActor
    init(product: HomeProduct, shipping: APIShippingPolicyResponse?) {
        self.init(product: product)
        shippingPolicy = ProductShippingPolicy(server: shipping, estimate: nil)
    }

    /// Gallery photos in order (`images`, then the main `imageUrl` when the gallery is empty).
    static func imageURLs(_ server: APIProductDetail) -> [URL] {
        let gallery = (server.images ?? []).compactMap { EUMImageURL.resolve($0.url) }
        if !gallery.isEmpty { return gallery }
        return EUMImageURL.resolve(server.imageUrl).map { [$0] } ?? []
    }
}

extension ProductDetailReview {
    @MainActor
    init(server: APIProductReviewResponse) {
        let item = ProductReviewsViewModel.item(server)
        self.init(author: item.author, date: item.date, rating: item.rating, title: item.option, content: item.content)
    }
}

extension ProductShippingPolicy {
    init(server: APIShippingPolicyResponse?, estimate: String?) {
        var parts = [estimate].compactMap { $0 }
        if let server {
            if server.shippingFee <= 0 {
                parts.append("무료 배송")
            } else if let threshold = server.freeShippingThreshold, threshold > 0 {
                parts.append("배송비 \(HomeProduct.wonText(server.shippingFee)) (\(HomeProduct.wonText(threshold)) 이상 무료)")
            } else {
                parts.append("배송비 \(HomeProduct.wonText(server.shippingFee))")
            }
        }
        delivery = parts.isEmpty ? "-" : parts.joined(separator: " · ")
        exchangeAndReturnPeriod = "수령 후 7일 이내 신청"
        if let fee = server?.returnShippingFee, fee > 0 {
            returnShippingFee = "편도 \(HomeProduct.wonText(fee))"
        } else {
            returnShippingFee = server == nil ? "-" : "무료"
        }
    }
}

/// Swipeable product photos with a "n / total" counter. Sample runs keep the Figma "1 / 5" look.
struct ProductDetailGallery: View {
    let urls: [URL]
    let showsSampleCounter: Bool
    @State private var index = 0

    private var total: Int { showsSampleCounter ? 5 : urls.count }

    var body: some View {
        ZStack(alignment: .bottomTrailing) {
            Group {
                if urls.count > 1 {
                    TabView(selection: $index) {
                        ForEach(urls.indices, id: \.self) { position in
                            photo(urls[position]).tag(position)
                        }
                    }
                    .tabViewStyle(.page(indexDisplayMode: .never))
                } else {
                    photo(urls.first)
                }
            }
            .frame(maxWidth: .infinity)
            .frame(height: 350)
            .clipShape(RoundedRectangle(cornerRadius: 12))

            if total > 1 {
                Text("\(index + 1) / \(total)")
                    .font(EUMTypography.captionMedium)
                    .foregroundStyle(EUMColor.inverseSwiftUI)
                    .padding(.horizontal, 10)
                    .frame(height: 24)
                    .background(EUMColor.text1SwiftUI.opacity(0.48), in: Capsule())
                    .padding(16)
            }
        }
        .padding(.horizontal, 20)
        .padding(.top, 8)
        .frame(height: 358, alignment: .top)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(total > 1 ? "상품 이미지, \(total)장 중 \(index + 1)장" : "상품 이미지")
        .accessibilityAdjustableAction { direction in
            guard urls.count > 1 else { return }
            switch direction {
            case .increment: index = min(index + 1, urls.count - 1)
            case .decrement: index = max(index - 1, 0)
            @unknown default: break
            }
        }
        .onChange(of: urls) { _, _ in index = 0 }
    }

    private func photo(_ url: URL?) -> some View {
        EUMRemoteImage(url: url) { ProductDetailImagePlaceholder() }
            .frame(maxWidth: .infinity)
            .frame(height: 350)
            .clipped()
    }
}

private extension Optional where Wrapped == String {
    var nonEmptyText: String? {
        guard let value = self?.trimmingCharacters(in: .whitespacesAndNewlines), !value.isEmpty else { return nil }
        return value
    }
}

private extension String {
    var nonEmptyText: String? { Optional(self).nonEmptyText }
}

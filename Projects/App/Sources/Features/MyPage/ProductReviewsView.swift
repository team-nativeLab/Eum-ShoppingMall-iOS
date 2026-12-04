import SwiftUI

struct ProductReviewsView: View {
    private typealias Review = ProductReviewItem

    private enum ReviewFilter: Equatable {
        case all
        case photos
    }

    private let product: HomeProduct
    let onBack: () -> Void
    let onSearch: () -> Void
    let onWriteReview: () -> Void

    @State private var selectedFilter = ReviewFilter.all
    @State private var selectedSort = "최신순"

    @StateObject private var viewModel: ProductReviewsViewModel

    init(product: HomeProduct, onBack: @escaping () -> Void, onSearch: @escaping () -> Void, onWriteReview: @escaping () -> Void) {
        self.product = product
        _viewModel = StateObject(wrappedValue: ProductReviewsViewModel(product: product))
        self.onBack = onBack
        self.onSearch = onSearch
        self.onWriteReview = onWriteReview
    }

    private var productDetail: ProductDetailContent { ProductDetailContent(product: product) }

    private var visibleReviews: [Review] {
        let reviews = viewModel.reviews
        let filtered = selectedFilter == .photos ? reviews.filter { $0.photoCount > 0 } : reviews
        guard viewModel.usesSamples else { return filtered }
        switch selectedSort {
        case "평점 높은순": return filtered.sorted { $0.rating > $1.rating }
        case "평점 낮은순": return filtered.sorted { $0.rating < $1.rating }
        default: return filtered
        }
    }

    var body: some View {
        VStack(spacing: 0) {
            EUMBackTopBar(
                title: "전체 리뷰",
                backAccessibilityLabel: "상품 상세로 돌아가기",
                backAccessibilityIdentifier: "product-reviews-back",
                onBack: onBack
            ) {
                Button(action: onSearch) {
                    Image("DesignSearch")
                        .resizable()
                        .scaledToFit()
                        .foregroundStyle(EUMColor.text1SwiftUI)
                        .frame(width: 24, height: 24)
                        .frame(width: 44, height: 44)
                }
                .accessibilityLabel("검색")
                .accessibilityIdentifier("product-reviews-search")
            }

            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    productSummary
                    ratingSummary
                    reviewControls
                    if viewModel.isLoading && visibleReviews.isEmpty {
                        ForEach(0..<3, id: \.self) { _ in ReviewSkeletonCard() }
                    } else if visibleReviews.isEmpty {
                        Text("아직 작성된 리뷰가 없어요.")
                            .font(EUMTypography.bodyMedium)
                            .foregroundStyle(EUMColor.text3SwiftUI)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 48)
                    }
                    ForEach(visibleReviews) { review in
                        reviewCard(review)
                    }
                }
                .padding(.horizontal, 20)
                .padding(.top, 16)
                .padding(.bottom, 16)
            }
            .scrollIndicators(.hidden)
        }
        .background(EUMColor.backgroundSubtleSwiftUI.ignoresSafeArea())
        .safeAreaInset(edge: .bottom, spacing: 0) {
            bottomAction
        }
        .task { await viewModel.reload(sort: selectedSort) }
        .onChange(of: selectedSort) { _, sort in
            Task { await viewModel.reload(sort: sort) }
        }
    }

    private var productSummary: some View {
        HStack(spacing: 12) {
            placeholderImage(size: 64, iconSize: 32)
            VStack(alignment: .leading, spacing: 2) {
                Text(productDetail.brand)
                    .font(EUMTypography.captionRegular)
                    .foregroundStyle(EUMColor.text3SwiftUI)
                Text(productDetail.title)
                    .font(EUMTypography.labelMedium)
                    .foregroundStyle(EUMColor.text1SwiftUI)
                    .lineLimit(1)
                Text("화이트 · 조절형")
                    .font(EUMTypography.captionRegular)
                    .foregroundStyle(EUMColor.text3SwiftUI)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(12)
        .frame(height: 88)
        .background(EUMColor.backgroundSwiftUI, in: RoundedRectangle(cornerRadius: 12))
        .overlay(RoundedRectangle(cornerRadius: 12).stroke(EUMColor.lineSwiftUI, lineWidth: 1))
    }

    private var ratingSummary: some View {
        HStack(spacing: 8) {
            Text(viewModel.averageRating.map { String(format: "%.1f", $0) } ?? "-")
                .font(EUMTypography.heading3)
                .tracking(-0.27)
                .foregroundStyle(EUMColor.text1SwiftUI)
                .frame(width: 50, alignment: .leading)
            HStack(spacing: 7) {
                ForEach(0..<5, id: \.self) { index in
                    Image(Double(index) < (viewModel.averageRating ?? 0).rounded() ? "RatingStarFilled" : "RatingStarOutline")
                        .resizable()
                        .frame(width: 28, height: 28)
                }
            }
            Text("리뷰 \(viewModel.totalCount)개")
                .font(EUMTypography.bodySmall)
                .tracking(-0.07)
                .foregroundStyle(EUMColor.text2SwiftUI)
                .lineLimit(1)
                .fixedSize()
        }
        .padding(.horizontal, 14)
        .frame(maxWidth: .infinity, minHeight: 72, alignment: .leading)
        .background(EUMColor.backgroundSwiftUI, in: RoundedRectangle(cornerRadius: 12))
        .overlay(RoundedRectangle(cornerRadius: 12).stroke(EUMColor.lineSwiftUI, lineWidth: 1))
    }

    private var reviewControls: some View {
        HStack(spacing: 8) {
            filterButton(title: "전체 \(viewModel.totalCount)", filter: .all)
            if viewModel.usesSamples {
                filterButton(title: "사진 리뷰", filter: .photos)
            }
            Spacer(minLength: 4)
            Menu {
                ForEach(["최신순", "평점 높은순", "평점 낮은순"], id: \.self) { sort in
                    Button(sort) { selectedSort = sort }
                }
            } label: {
                HStack(spacing: 4) {
                    Text(selectedSort)
                        .font(EUMTypography.labelMedium)
                        .tracking(-0.07)
                    Image(systemName: "chevron.down")
                        .font(.system(size: 12, weight: .medium))
                }
                .foregroundStyle(EUMColor.text1SwiftUI)
                .padding(.leading, 14)
                .padding(.trailing, 10)
                .frame(height: 32)
                .background(EUMColor.backgroundSwiftUI, in: Capsule())
                .overlay(Capsule().stroke(EUMColor.text1SwiftUI, lineWidth: 1))
            }
            .accessibilityIdentifier("product-reviews-sort")
        }
        .frame(height: 36)
    }

    private func filterButton(title: String, filter: ReviewFilter) -> some View {
        let isSelected = selectedFilter == filter
        return Button {
            selectedFilter = filter
        } label: {
            Text(title)
                .font(EUMTypography.captionMedium)
                .foregroundStyle(isSelected ? EUMColor.inverseSwiftUI : EUMColor.text2SwiftUI)
                .frame(width: 74, height: 36)
                .background(isSelected ? EUMColor.text1SwiftUI : EUMColor.backgroundSubtleSwiftUI, in: Capsule())
                .overlay(Capsule().stroke(isSelected ? Color.clear : EUMColor.lineSwiftUI, lineWidth: 1))
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier(filter == .all ? "product-reviews-filter-all" : "product-reviews-filter-photos")
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    private var bottomAction: some View {
        VStack(spacing: 0) {
            Rectangle().fill(EUMColor.lineSwiftUI).frame(height: 1)
            Button(action: onWriteReview) {
                Text("리뷰 작성")
                    .font(EUMTypography.labelLarge)
                    .tracking(-0.08)
                    .foregroundStyle(EUMColor.inverseSwiftUI)
                    .frame(maxWidth: .infinity)
                    .frame(height: 52)
                    .background(EUMColor.text1SwiftUI, in: RoundedRectangle(cornerRadius: EUMRadius.button))
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("product-reviews-write")
            .padding(.horizontal, 20)
            .padding(.top, 11)
            .padding(.bottom, 16)
        }
        .background(EUMColor.backgroundSwiftUI.ignoresSafeArea(edges: .bottom))
    }
}

private extension ProductReviewsView {
    private func reviewCard(_ review: Review) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            reviewHeader(review)
            reviewRating(review)
            reviewOptionAndText(review)
            if review.photoCount > 0 { reviewPhotos(review) }
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(EUMColor.backgroundSwiftUI, in: RoundedRectangle(cornerRadius: 12))
        .overlay(RoundedRectangle(cornerRadius: 12).stroke(EUMColor.lineSwiftUI, lineWidth: 1))
    }

    private func reviewHeader(_ review: Review) -> some View {
        HStack(spacing: 0) {
            HStack(spacing: 8) {
                ZStack {
                    Circle().fill(EUMColor.surfaceSecondarySwiftUI)
                    Image("MyPageProfile")
                        .renderingMode(.template)
                        .resizable()
                        .scaledToFit()
                        .frame(width: 24, height: 24)
                        .foregroundStyle(EUMColor.text1SwiftUI)
                }
                .frame(width: 32, height: 32)

                Text(review.author)
                    .font(EUMTypography.labelMedium)
                    .tracking(-0.07)
                    .foregroundStyle(EUMColor.text1SwiftUI)
                    .lineLimit(1)

                HStack(spacing: 4) {
                    Image("ProfileEditCheck")
                        .renderingMode(.template)
                        .resizable()
                        .scaledToFit()
                        .frame(width: 14, height: 14)
                    Text("구매 인증")
                        .font(EUMTypography.captionMedium)
                        .lineLimit(1)
                }
                .foregroundStyle(Color(red: 10 / 255, green: 110 / 255, blue: 87 / 255))
                .padding(.horizontal, 4)
                .frame(height: 22)
                .background(Color(red: 231 / 255, green: 245 / 255, blue: 241 / 255), in: Capsule())
            }
            Spacer(minLength: 4)
            Text(review.date)
                .font(EUMTypography.captionRegular)
                .foregroundStyle(EUMColor.text3SwiftUI)
                .lineLimit(1)
                .fixedSize()
        }
    }

    private func reviewRating(_ review: Review) -> some View {
        HStack(spacing: 8) {
            ProductDetailRatingStars(rating: review.rating)
            Text("\(review.rating, specifier: "%.1f")")
                .font(EUMTypography.captionMedium)
                .foregroundStyle(EUMColor.text1SwiftUI)
        }
    }

    private func reviewOptionAndText(_ review: Review) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(review.option)
                .font(EUMTypography.captionRegular)
                .foregroundStyle(EUMColor.text3SwiftUI)
            Text(review.content)
                .font(EUMTypography.bodySmall)
                .tracking(-0.07)
                .foregroundStyle(EUMColor.text1SwiftUI)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private func reviewPhotos(_ review: Review) -> some View {
        HStack(spacing: 8) {
            ForEach(0..<review.photoCount, id: \.self) { _ in
                placeholderImage(size: 52, iconSize: 32)
            }
        }
    }

    private func placeholderImage(size: CGFloat, iconSize: CGFloat) -> some View {
        ZStack {
            LinearGradient(
                colors: [EUMColor.imagePlaceholderSecondaryTopSwiftUI, EUMColor.imagePlaceholderSecondaryBottomSwiftUI],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            Image("ProductPlaceholder")
                .resizable()
                .scaledToFit()
                .frame(width: iconSize, height: iconSize)
        }
        .frame(width: size, height: size)
        .clipped()
    }
}

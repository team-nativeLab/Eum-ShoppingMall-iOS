import SwiftUI

struct EUMProductCard: View {
    enum Layout: Equatable {
        case carousel
        case grid

        var width: CGFloat { self == .carousel ? 148 : 169 }
        var imageSize: CGFloat { self == .carousel ? 132 : 153 }
    }

    let title: String
    let price: String?
    var layout: Layout = .grid
    var imageName: String?
    var imageURL: URL?
    var isSoldOut = false
    var isPriceHidden = false
    var rating: Double?
    var reviewCount: Int?
    var originalPrice: String?
    var discountPercentage: Int?
    var reservesPriceRows = false
    var hiddenPriceBadgeTitle = "금액 미표시"
    var isFavorite = false
    var showsFavoriteButton = true
    let onFavoriteTap: () -> Void
    let onTap: () -> Void
    var favoriteAccessibilityIdentifier: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
                productImage
                    .frame(width: layout.imageSize, height: layout.imageSize)
                    .clipShape(RoundedRectangle(cornerRadius: EUMRadius.medium))
                    .overlay {
                        if isSoldOut {
                            EUMColor.inverseSwiftUI.opacity(0.6)
                                .overlay {
                                    Text("품절")
                                        .font(EUMTypography.labelExtraSmall)
                                        .foregroundStyle(EUMColor.inverseSwiftUI)
                                        .padding(.horizontal, 6)
                                        .frame(height: 20)
                                        .background(EUMColor.text2SwiftUI, in: RoundedRectangle(cornerRadius: EUMRadius.small))
                                }
                        }
                    }
                    .overlay(alignment: .topLeading) {
                        if isPriceHidden {
                            Text(hiddenPriceBadgeTitle)
                                .font(EUMTypography.labelExtraSmall)
                                .foregroundStyle(EUMColor.text2SwiftUI)
                                .padding(.horizontal, 6)
                                .frame(height: 20)
                                .background(EUMColor.backgroundSwiftUI, in: RoundedRectangle(cornerRadius: EUMRadius.small))
                                .overlay {
                                    RoundedRectangle(cornerRadius: EUMRadius.small)
                                        .stroke(Color(uiColor: EUMColor.lineStrong), lineWidth: 1)
                                }
                                .padding(8)
                        }
                    }
                    .overlay(alignment: .topTrailing) {
                        if showsFavoriteButton {
                            Button(action: onFavoriteTap) {
                                Image(isFavorite ? "ProductFavoriteSelected" : "ProductFavorite")
                                    .renderingMode(.template)
                                    .resizable()
                                    .scaledToFit()
                                    .frame(width: 20, height: 20)
                                    // Figma hf/heart-active (#E5484D) / hf/heart-idle (#666666).
                                    .foregroundStyle(isFavorite ? EUMColor.heartActiveSwiftUI : EUMColor.text3SwiftUI)
                                    .frame(width: 44, height: 44)
                                    .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel(isFavorite ? "찜 취소" : "찜하기")
                            .accessibilityIdentifier(favoriteAccessibilityIdentifier ?? "")
                        }
                    }

                VStack(alignment: .leading, spacing: 4) {
                    Text(title)
                        .font(EUMTypography.bodySmall)
                        .tracking(-0.07)
                        .lineLimit(1)
                        .foregroundStyle(isSoldOut ? EUMColor.text3SwiftUI : EUMColor.text1SwiftUI)

                    if let rating, let reviewCount {
                        EUMRatingStars(rating: rating, reviewCount: reviewCount)
                    }

                    if isPriceHidden {
                        if reservesPriceRows {
                            VStack(alignment: .leading, spacing: 0) {
                                Color.clear.frame(height: 22)
                                Text("가격 문의")
                                    .font(EUMTypography.bodySmall)
                                    .foregroundStyle(EUMColor.text2SwiftUI)
                                    .frame(height: 22, alignment: .leading)
                            }
                        } else {
                            Text("가격 문의")
                                .font(EUMTypography.bodySmall)
                                .foregroundStyle(EUMColor.text2SwiftUI)
                        }
                    } else if let price {
                        if let originalPrice, let discountPercentage {
                            VStack(alignment: .leading, spacing: 0) {
                                Text(originalPrice)
                                    .font(EUMTypography.labelExtraSmall)
                                    .strikethrough()
                                    .foregroundStyle(EUMColor.text3SwiftUI)
                                    .frame(height: reservesPriceRows ? 22 : 20, alignment: .leading)

                                HStack(spacing: 2) {
                                    Text("\(discountPercentage)%")
                                        .font(Font.custom(EUMFontName.bold, size: 12, relativeTo: .caption))
                                    Text(price)
                                        .font(Font.custom(EUMFontName.bold, size: 16, relativeTo: .body))
                                }
                                .tracking(-0.08)
                                .foregroundStyle(isSoldOut ? EUMColor.text3SwiftUI : Color(red: 219 / 255, green: 33 / 255, blue: 41 / 255))
                                .frame(height: 22, alignment: .leading)
                            }
                        } else if reservesPriceRows {
                            VStack(alignment: .leading, spacing: 0) {
                                Color.clear.frame(height: 22)
                                Text(price)
                                    .font(Font.custom(EUMFontName.bold, size: 16, relativeTo: .body))
                                    .tracking(-0.08)
                                    .foregroundStyle(isSoldOut ? EUMColor.text3SwiftUI : EUMColor.text1SwiftUI)
                                    .frame(height: 22, alignment: .leading)
                            }
                        } else {
                            Text(price)
                                .font(Font.custom(EUMFontName.bold, size: 16, relativeTo: .body))
                                .tracking(-0.08)
                                .foregroundStyle(isSoldOut ? EUMColor.text3SwiftUI : EUMColor.text1SwiftUI)
                        }
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.horizontal, 8)
        .padding(.top, 8)
        .padding(.bottom, 10)
        .frame(width: layout.width, alignment: .topLeading)
        .background(EUMColor.backgroundSwiftUI)
        .overlay(RoundedRectangle(cornerRadius: EUMRadius.button).stroke(EUMColor.lineSwiftUI, lineWidth: 1))
        .clipShape(RoundedRectangle(cornerRadius: EUMRadius.button))
        .contentShape(RoundedRectangle(cornerRadius: EUMRadius.button))
        .onTapGesture(perform: onTap)
        .accessibilityElement(children: .contain)
    }

    private var productImage: some View {
        EUMRemoteImage(url: imageURL) { localImage }
    }

    @ViewBuilder
    private var localImage: some View {
        if let imageName {
            Image(imageName)
                .resizable()
                .scaledToFill()
        } else {
            ZStack {
                LinearGradient(
                    colors: [
                        Color(red: 0.949, green: 0.949, blue: 0.949),
                        Color(red: 0.91, green: 0.91, blue: 0.91)
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )

                Image("ProductPlaceholder")
                    .renderingMode(.original)
                    .resizable()
                    .scaledToFit()
                    .frame(width: 32, height: 32)
            }
        }
    }
}

struct EUMRatingStars: View {
    let rating: Double
    let reviewCount: Int

    var body: some View {
        HStack(spacing: 4) {
            if rating > 0 {
                HStack(spacing: 1) {
                    ForEach(0..<5, id: \.self) { index in
                        Image(index < Int(rating) ? "RatingStarFilled" : "RatingStarOutline")
                            .resizable()
                            .frame(width: 16, height: 16)
                    }
                }

                Text("\(rating, specifier: "%.1f") (\(reviewCount))")
                    .font(EUMTypography.labelExtraSmall)
                    .foregroundStyle(EUMColor.text3SwiftUI)
                    .fixedSize()
            } else {
                Text("평점 없음")
                    .font(EUMTypography.labelExtraSmall)
                    .foregroundStyle(EUMColor.text3SwiftUI)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(rating > 0 ? "평점 \(rating, specifier: "%.1f")점, 리뷰 \(reviewCount)개" : "평점 없음")
    }
}

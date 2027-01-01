import SwiftUI

struct CartItemRow: View {
    enum Layout {
        case standard
        case mixedPricing
    }

    let item: CartItem
    let layout: Layout
    let onToggleSelection: () -> Void
    let onQuantityChange: (Int) -> Void
    let onRemove: () -> Void
    let onOptionChange: () -> Void
    var onProductTap: () -> Void

    private var isDisabled: Bool { item.isSoldOut || item.isQuoteProduct }

    var body: some View {
        // Figma HF/CartItem: 44 pt check column (centered on the 80 pt thumbnail, top for quote items).
        HStack(alignment: .top, spacing: 12) {
            Button(action: onToggleSelection) {
                CartCheckbox(isSelected: item.isSelected, isDisabled: isDisabled)
                    .frame(width: 44, height: item.isQuoteProduct ? 44 : 80)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .disabled(isDisabled)
            .accessibilityLabel(selectionAccessibilityLabel)

            thumbnail

            VStack(alignment: .leading, spacing: 4) {
                if item.isQuoteProduct {
                    badge("견적 상품", foreground: EUMColor.text2SwiftUI, background: .clear, outlined: true)
                } else if item.isSoldOut {
                    badge("품절", foreground: EUMColor.dangerSwiftUI, background: EUMColor.dangerBackgroundSwiftUI, outlined: false)
                }
                productTitle

                Text("옵션: \(item.option)")
                    .font(EUMTypography.captionRegular)
                    .foregroundStyle(EUMColor.text3SwiftUI)
                    .eumLineHeight(16, fontName: EUMFontName.regular, size: 12)

                Button(action: onOptionChange) {
                    Text("옵션 변경")
                        .font(EUMTypography.captionMedium)
                        .foregroundStyle(EUMColor.text2SwiftUI)
                        .underline()
                        .eumLineHeight(16, fontName: EUMFontName.medium, size: 12)
                }
                .buttonStyle(.plain)

                // Figma bottom row: 54 pt with a struck-through price, 48 pt otherwise (8 pt top padding included).
                HStack {
                    priceView
                    Spacer(minLength: 4)
                    QuantityStepper(quantity: item.quantity, isDisabled: item.isSoldOut, onChange: onQuantityChange)
                }
                .frame(height: innerBottomRowHeight)
                .padding(.top, 8)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.horizontal, EUMSpacing.homeContentInset)
        .padding(.top, 16)
        .padding(.bottom, bottomPadding)
        .overlay(alignment: .bottom) {
            Rectangle().fill(EUMColor.lineSwiftUI).frame(height: 1).padding(.horizontal, EUMSpacing.homeContentInset)
        }
        .overlay(alignment: .topTrailing) {
            Button(action: onRemove) {
                Image("ProductOptionClose")
                    .resizable()
                    .scaledToFit()
                    .frame(width: 20, height: 20)
                    .frame(width: 44, height: 44)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("상품 삭제")
            .padding(.trailing, 8)
            .padding(.top, 8)
        }
    }

    private var thumbnail: some View {
        EUMRemoteImage(url: item.imageURL) {
            ZStack {
                LinearGradient(
                    colors: [EUMColor.imagePlaceholderTopSwiftUI, EUMColor.imagePlaceholderBottomSwiftUI],
                    startPoint: .top,
                    endPoint: .bottom
                )
                Image("ProductPlaceholder")
                    .resizable()
                    .scaledToFit()
                    .frame(width: 32, height: 32)
            }
        }
        .frame(width: 80, height: 80)
        .clipShape(RoundedRectangle(cornerRadius: EUMRadius.medium))
        .accessibilityHidden(true)
    }

    private var showsOriginalPrice: Bool {
        item.originalPrice != nil && item.price != nil && !item.isSoldOut && !item.isQuoteProduct
    }

    private var innerBottomRowHeight: CGFloat {
        switch layout {
        case .standard:
            item.isQuoteProduct ? 36 : showsOriginalPrice ? 42 : 36
        case .mixedPricing:
            item.isQuoteProduct ? 36 : showsOriginalPrice ? 46 : 40
        }
    }

    private var bottomPadding: CGFloat {
        if case .standard = layout, showsOriginalPrice { return 8 }
        return 16
    }

    @ViewBuilder
    private var priceView: some View {
        if item.isQuoteProduct {
            Text("가격 문의")
                .font(.custom(EUMFontName.bold, size: 16, relativeTo: .body))
                .tracking(-0.08)
                .foregroundStyle(EUMColor.text2SwiftUI)
        } else if let price = item.price, let originalPrice = item.originalPrice, !item.isSoldOut {
            VStack(alignment: .leading, spacing: 0) {
                Text(CartItem.wonText(originalPrice))
                    .font(.custom(EUMFontName.bold, size: 11, relativeTo: .caption2))
                    .strikethrough()
                    .foregroundStyle(EUMColor.strikePriceSwiftUI)
                    .frame(height: 18, alignment: .leading)
                Text(CartItem.wonText(price))
                    .font(.custom(EUMFontName.bold, size: 16, relativeTo: .body))
                    .foregroundStyle(EUMColor.salePriceSwiftUI)
                    .frame(height: 24, alignment: .leading)
            }
            .tracking(-0.08)
        } else {
            Text(item.price.map(CartItem.wonText) ?? "")
                .font(.custom(EUMFontName.bold, size: 16, relativeTo: .body))
                .tracking(-0.08)
                .foregroundStyle(item.isSoldOut ? EUMColor.text3SwiftUI : EUMColor.text1SwiftUI)
        }
    }

    private func badge(_ title: String, foreground: Color, background: Color, outlined: Bool) -> some View {
        Text(title)
            .font(EUMTypography.labelExtraSmall)
            .foregroundStyle(foreground)
            .padding(.horizontal, 6)
            .frame(height: 20)
            .background(background, in: RoundedRectangle(cornerRadius: EUMRadius.small))
            .padding(.trailing, 32)
            .overlay {
                if outlined {
                    RoundedRectangle(cornerRadius: EUMRadius.small).strokeBorder(EUMColor.lineStrongSwiftUI, lineWidth: 1)
                }
            }
    }

    private var productTitle: some View {
        Button(action: onProductTap) {
            Text(item.title)
                .font(EUMTypography.labelMedium)
                .tracking(-0.07)
                .foregroundStyle(item.isSoldOut ? EUMColor.text2SwiftUI : EUMColor.text1SwiftUI)
                .lineLimit(1)
                .eumLineHeight(20, fontName: EUMFontName.medium, size: 14)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        // Keeps the title clear of the remove button in the top-right corner.
        .padding(.trailing, 32)
        .accessibilityLabel("\(item.title) 상품 상세")
    }

    private var selectionAccessibilityLabel: String {
        if item.isQuoteProduct { return "견적 상품은 주문 선택에서 제외됩니다." }
        if item.isSoldOut { return "품절 상품" }
        return item.isSelected ? "선택됨" : "선택 안 됨"
    }
}

struct CartCheckbox: View {
    let isSelected: Bool
    let isDisabled: Bool

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: EUMRadius.small)
                .fill(isDisabled ? EUMColor.surfaceSecondarySwiftUI : isSelected ? EUMColor.text1SwiftUI : EUMColor.backgroundSwiftUI)
            if !isDisabled && isSelected {
                Image(systemName: "checkmark")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundStyle(EUMColor.inverseSwiftUI)
            }
        }
        .frame(width: 20, height: 20)
        .overlay {
            RoundedRectangle(cornerRadius: EUMRadius.small)
                .stroke(isSelected || isDisabled ? Color.clear : EUMColor.lineStrongSwiftUI, lineWidth: 1)
        }
        .accessibilityHidden(true)
    }
}

struct CartGuestNotice: View {
    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: "info.circle")
                .font(.system(size: 16, weight: .medium))
                .accessibilityHidden(true)
            Text("로그인하면 장바구니가 저장됩니다.")
                .font(EUMTypography.bodySmall)
                .tracking(-0.07)
            Spacer(minLength: 0)
        }
        .foregroundStyle(EUMColor.text2SwiftUI)
        .padding(.horizontal, 14)
        .frame(height: 44)
        .eumCardBackground()
    }
}

struct CartQuoteGroupHeader: View {
    let count: Int
    let onQuoteRequest: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text("주문할 수 없는 상품 (\(count))")
                    .font(EUMTypography.labelLarge)
                    .tracking(-0.16)
                    .foregroundStyle(EUMColor.text1SwiftUI)
                Spacer()
                Button("전체 견적 문의", action: onQuoteRequest)
                    .font(EUMTypography.labelMedium)
                    .tracking(-0.07)
                    .foregroundStyle(EUMColor.text1SwiftUI)
                    .underline()
                    .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, EUMSpacing.homeContentInset)
        .padding(.top, 24)
        .padding(.bottom, 12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .overlay(alignment: .top) {
            Rectangle().fill(EUMColor.lineSwiftUI).frame(height: 1)
        }
    }
}

private struct QuantityStepper: View {
    let quantity: Int
    let isDisabled: Bool
    let onChange: (Int) -> Void

    var body: some View {
        HStack(spacing: 0) {
            Button { onChange(-1) } label: {
                Image("ProductOptionMinus")
                    .renderingMode(.template)
                    .resizable()
                    .scaledToFit()
                    .frame(width: 16, height: 16)
                    .foregroundStyle(quantity <= 1 || isDisabled ? EUMColor.textDisabledSwiftUI : EUMColor.text1SwiftUI)
                    .frame(width: 36, height: 36)
            }
            .disabled(quantity <= 1 || isDisabled)
            .accessibilityLabel("수량 감소")

            Text("\(quantity)")
                .font(EUMTypography.labelMedium)
                .foregroundStyle(isDisabled ? EUMColor.textDisabledSwiftUI : EUMColor.text1SwiftUI)
                .frame(width: 40, height: 36)
                .accessibilityLabel("수량 \(quantity)")

            Button { onChange(1) } label: {
                Image("ProductOptionPlus")
                    .renderingMode(.template)
                    .resizable()
                    .scaledToFit()
                    .frame(width: 16, height: 16)
                    .foregroundStyle(isDisabled ? EUMColor.textDisabledSwiftUI : EUMColor.text1SwiftUI)
                    .frame(width: 36, height: 36)
            }
            .disabled(isDisabled)
            .accessibilityLabel("수량 증가")
        }
        .background(EUMColor.backgroundSwiftUI, in: RoundedRectangle(cornerRadius: EUMRadius.button))
        .overlay {
            RoundedRectangle(cornerRadius: EUMRadius.button)
                .stroke(isDisabled ? EUMColor.lineSwiftUI : EUMColor.lineStrongSwiftUI, lineWidth: 1)
        }
        .fixedSize()
    }
}

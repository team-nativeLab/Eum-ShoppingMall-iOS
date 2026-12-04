import SwiftUI

struct ProductOptionChoice: Identifiable, Equatable {
    let skuID: Int64?
    let name: String
    let price: Int64?
    let isSoldOut: Bool

    var id: String { skuID.map(String.init) ?? name }
}

struct ProductOptionSelection: Equatable {
    let skuID: Int64?
    let quantity: Int
}

@MainActor
final class ProductOptionsSheetViewModel: ObservableObject {
    @Published private(set) var options: [ProductOptionChoice]
    @Published private(set) var quantities: [String: Int]

    /// Product sale price used when an option has no price of its own (sample options).
    private let fallbackPrice: Int64?

    init(options: [ProductOptionChoice]? = nil, fallbackPrice: Int64? = nil) {
        self.fallbackPrice = fallbackPrice
        let resolvedOptions = options ?? Self.sampleOptions
        self.options = resolvedOptions
        quantities = options == nil ? ["L": 1, "XL": 1] : [:]
    }

    var selectedOptions: [ProductOptionChoice] {
        options.filter { quantities[$0.id] != nil }
    }

    var totalCount: Int { quantities.values.reduce(0, +) }

    var totalPrice: Int64 {
        selectedOptions.reduce(0) { $0 + (price(for: $1) ?? 0) * Int64(quantity(for: $1.id)) }
    }

    var selections: [ProductOptionSelection] {
        selectedOptions.map { ProductOptionSelection(skuID: $0.skuID, quantity: quantity(for: $0.id)) }
    }

    func configure(options: [ProductOptionChoice]) {
        guard !options.isEmpty, options != self.options else { return }
        self.options = options
        quantities = [:]
    }

    func add(optionID: String) {
        guard let option = options.first(where: { $0.id == optionID }), !option.isSoldOut,
              quantities[optionID] == nil else { return }
        quantities[optionID] = 1
    }

    func remove(optionID: String) { quantities[optionID] = nil }

    func increment(optionID: String) { quantities[optionID, default: 1] += 1 }

    func decrement(optionID: String) {
        guard let quantity = quantities[optionID], quantity > 1 else { return }
        quantities[optionID] = quantity - 1
    }

    func quantity(for optionID: String) -> Int { quantities[optionID, default: 1] }

    func price(for option: ProductOptionChoice) -> Int64? { option.price ?? fallbackPrice }

    private static let sampleOptions = ["S", "M", "L", "XL"].map {
        ProductOptionChoice(skuID: nil, name: $0, price: nil, isSoldOut: false)
    }
}

struct ProductOptionsSheet: View {
    @StateObject private var viewModel = ProductOptionsSheetViewModel()

    let onDismiss: () -> Void
    let onAddToCart: ([ProductOptionSelection]) async -> Bool
    let onPrimaryAction: ([ProductOptionSelection]) -> Void
    let isPriceHidden: Bool
    let options: [ProductOptionChoice]?

    init(
        onDismiss: @escaping () -> Void,
        onAddToCart: @escaping ([ProductOptionSelection]) async -> Bool,
        onPrimaryAction: @escaping ([ProductOptionSelection]) -> Void,
        isPriceHidden: Bool,
        options: [ProductOptionChoice]? = nil,
        fallbackPrice: Int64? = nil
    ) {
        self.onDismiss = onDismiss
        self.onAddToCart = onAddToCart
        self.onPrimaryAction = onPrimaryAction
        self.isPriceHidden = isPriceHidden
        self.options = options
        _viewModel = StateObject(wrappedValue: ProductOptionsSheetViewModel(options: options, fallbackPrice: fallbackPrice))
    }

    var body: some View {
        VStack(spacing: 0) {
            header

            VStack(spacing: 20) {
                optionGroup
                totalGroup
            }
            .padding(20)

            bottomActions
        }
        // Figma BottomSheet: white panel with 12 pt top corners that runs under the home indicator.
        .background {
            UnevenRoundedRectangle(topLeadingRadius: 12, topTrailingRadius: 12)
                .fill(EUMColor.backgroundSwiftUI)
                .shadow(color: EUMColor.text1SwiftUI.opacity(0.16), radius: 16, x: 0, y: -8)
                .ignoresSafeArea(edges: .bottom)
        }
        .onChange(of: options) { _, newOptions in
            if let newOptions { viewModel.configure(options: newOptions) }
        }
        .accessibilityAddTraits(.isModal)
    }

    private var header: some View {
        VStack(spacing: 0) {
            Capsule()
                .fill(EUMColor.lineStrongSwiftUI)
                .frame(width: 36, height: 4)
                .padding(.top, 8)

            HStack {
                Text("옵션 선택")
                    .font(EUMTypography.labelLarge)
                    .tracking(-0.16)
                    .foregroundStyle(EUMColor.text1SwiftUI)
                    .accessibilityAddTraits(.isHeader)

                Spacer()

                Button {
                    onDismiss()
                } label: {
                    Image("ProductOptionClose")
                        .resizable()
                        .scaledToFit()
                        .frame(width: 24, height: 24)
                        .frame(width: 44, height: 44)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("옵션 창 닫기")
            }
            .padding(.leading, 20)
            .padding(.trailing, 8)
            .frame(height: 56)
        }
    }

    private var optionGroup: some View {
        VStack(alignment: .leading, spacing: 16) {
            sizePicker

            VStack(spacing: 8) {
                ForEach(viewModel.selectedOptions) { option in
                    optionCard(option: option)
                }
            }
        }
    }

    private var sizePicker: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("사이즈")
                .font(EUMTypography.labelMedium)
                .tracking(-0.07)
                .foregroundStyle(EUMColor.text1SwiftUI)

            Menu {
                ForEach(viewModel.options) { option in
                    Button("\(option.name)\(option.isSoldOut ? " (품절)" : "")") {
                        viewModel.add(optionID: option.id)
                    }
                    .disabled(option.isSoldOut || viewModel.selectedOptions.contains(option))
                }
            } label: {
                HStack(spacing: 8) {
                    Text("사이즈를 선택해 주세요")
                        .font(EUMTypography.bodyMedium)
                        .tracking(-0.075)
                        .foregroundStyle(EUMColor.text3SwiftUI)
                        .frame(maxWidth: .infinity, alignment: .leading)

                    Image("ProductOptionChevron")
                        .resizable()
                        .scaledToFit()
                        .frame(width: 20, height: 20)
                }
                .padding(.horizontal, 14)
                .frame(height: 48)
                .background(EUMColor.backgroundSwiftUI)
                .overlay(RoundedRectangle(cornerRadius: 8).strokeBorder(EUMColor.lineControlSwiftUI, lineWidth: 1))
                .clipShape(RoundedRectangle(cornerRadius: 8))
            }
            .accessibilityLabel("사이즈 선택")
        }
    }

    private func optionCard(option: ProductOptionChoice) -> some View {
        VStack(spacing: 12) {
            HStack {
                Text(option.name)
                    .font(EUMTypography.labelMedium)
                    .tracking(-0.07)
                    .foregroundStyle(EUMColor.text1SwiftUI)

                Spacer()

                Button {
                    viewModel.remove(optionID: option.id)
                } label: {
                    Image("ProductOptionClose")
                        .resizable()
                        .scaledToFit()
                        .frame(width: 20, height: 20)
                        .frame(width: 32, height: 32)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("옵션 \(option.name) 삭제")
            }

            HStack {
                quantityStepper(option: option)
                Spacer()
                if !isPriceHidden {
                    Text(viewModel.price(for: option).map { "₩\($0.formatted())" } ?? "가격 정보 없음")
                        .font(Font.custom(EUMFontName.bold, size: 16, relativeTo: .body))
                        .tracking(-0.08)
                        .foregroundStyle(EUMColor.text1SwiftUI)
                }
            }
        }
        .padding(16)
        .frame(height: 106)
        .background(EUMColor.backgroundSwiftUI)
        .overlay(RoundedRectangle(cornerRadius: 12).stroke(EUMColor.lineSwiftUI, lineWidth: 1))
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }

    private func quantityStepper(option: ProductOptionChoice) -> some View {
        HStack(spacing: 0) {
            Button {
                viewModel.decrement(optionID: option.id)
            } label: {
                Image("ProductOptionMinus")
                    .resizable()
                    .scaledToFit()
                    .frame(width: 16, height: 16)
                    .frame(width: 40, height: 40)
            }
            // Figma keeps the minus icon at full contrast; only the tap is ignored at quantity 1.
            .buttonStyle(.plain)
            .allowsHitTesting(viewModel.quantity(for: option.id) > 1)
            .accessibilityLabel("옵션 \(option.name) 수량 감소")

            Text("\(viewModel.quantity(for: option.id))")
                .font(EUMTypography.labelMedium)
                .foregroundStyle(EUMColor.text1SwiftUI)
                .frame(width: 40, height: 40)
                .accessibilityLabel("수량 \(viewModel.quantity(for: option.id))")

            Button {
                viewModel.increment(optionID: option.id)
            } label: {
                Image("ProductOptionPlus")
                    .resizable()
                    .scaledToFit()
                    .frame(width: 16, height: 16)
                    .frame(width: 40, height: 40)
            }
            .buttonStyle(.plain)
            .accessibilityLabel("옵션 \(option.name) 수량 증가")
        }
        .overlay(RoundedRectangle(cornerRadius: 8).stroke(EUMColor.lineStrongSwiftUI, lineWidth: 1))
        .background(EUMColor.backgroundSwiftUI, in: RoundedRectangle(cornerRadius: 8))
    }

    private var totalGroup: some View {
        VStack(spacing: 16) {
            EUMColor.lineSwiftUI.frame(height: 1)

            HStack(alignment: .center) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(isPriceHidden ? "선택 수량" : "총 금액")
                        .font(EUMTypography.bodySmall)
                        .foregroundStyle(EUMColor.text2SwiftUI)
                    if !isPriceHidden {
                        Text("총 \(viewModel.totalCount)개")
                            .font(EUMTypography.captionMedium)
                            .foregroundStyle(EUMColor.text3SwiftUI)
                    }
                }

                Spacer()

                if isPriceHidden {
                    Text("\(viewModel.totalCount)개")
                        .font(Font.custom(EUMFontName.bold, size: 24, relativeTo: .title))
                        .tracking(-0.36)
                        .foregroundStyle(EUMColor.text1SwiftUI)
                } else {
                    Text("₩\(viewModel.totalPrice.formatted())")
                        .font(Font.custom(EUMFontName.bold, size: 24, relativeTo: .title))
                        .tracking(-0.36)
                        .foregroundStyle(EUMColor.text1SwiftUI)
                }
            }

            if isPriceHidden {
                HStack(spacing: 6) {
                    Image(systemName: "info.circle")
                        .font(.system(size: 14, weight: .medium))
                        .foregroundStyle(EUMColor.dangerSwiftUI)
                    Text("가격 문의 상품은 견적 문의로 구매할 수 있습니다.")
                        .font(EUMTypography.labelExtraSmall)
                        .foregroundStyle(EUMColor.dangerSwiftUI)
                        .lineLimit(1)
                        .minimumScaleFactor(0.9)
                }
                .padding(.horizontal, 8)
                .frame(maxWidth: .infinity, minHeight: 24, alignment: .leading)
                .background(EUMColor.dangerBackgroundSwiftUI, in: RoundedRectangle(cornerRadius: 4))
            }
        }
        .frame(height: isPriceHidden ? 81 : 59, alignment: .top)
    }

    private var bottomActions: some View {
        HStack(spacing: 8) {
            EUMButton(
                title: "장바구니 담기",
                kind: .secondary,
                size: .large
            ) {
                guard !viewModel.selections.isEmpty else { return }
                Task {
                    if await onAddToCart(viewModel.selections) {
                        onDismiss()
                    }
                }
            }
            .disabled(viewModel.selections.isEmpty || (options != nil && viewModel.selections.contains(where: { $0.skuID == nil })))
            .accessibilityIdentifier("product-options-add-to-cart")

            EUMButton(
                title: isPriceHidden ? "견적 문의" : "바로 구매",
                kind: .primary,
                size: .large
            ) {
                onPrimaryAction(viewModel.selections)
                onDismiss()
            }
            .accessibilityIdentifier("product-options-primary-action")
        }
        .padding(.horizontal, 20)
        .padding(.top, 12)
        .padding(.bottom, 12)
        .overlay(alignment: .top) { EUMColor.lineSwiftUI.frame(height: 1) }
        .background(EUMColor.backgroundSwiftUI)
    }
}

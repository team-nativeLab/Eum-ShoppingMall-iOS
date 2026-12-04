import SwiftUI

/// 주문서 배송지 카드: 회원의 기본 배송지, 없으면 등록 안내.
struct CheckoutLiveAddressCard: View {
    let address: CheckoutDeliveryAddress?
    let emptyText: String
    let onAddressChange: () -> Void

    var body: some View {
        if let address {
            VStack(alignment: .leading, spacing: 6) {
                HStack(spacing: 8) {
                    Text(address.recipient)
                        .font(EUMTypography.labelLarge)
                        .tracking(-0.16)
                        .foregroundStyle(EUMColor.text1SwiftUI)
                    Text(address.phone)
                        .font(EUMTypography.bodySmall)
                        .tracking(-0.07)
                        .foregroundStyle(EUMColor.text2SwiftUI)
                    Spacer(minLength: 0)
                    EUMButton(title: "변경", kind: .secondary, size: .small) {
                        onAddressChange()
                    }
                    .fixedSize()
                }
                if address.isDefault {
                    Text("기본 배송지")
                        .font(EUMTypography.labelExtraSmall)
                        .foregroundStyle(EUMColor.inverseSwiftUI)
                        .padding(.horizontal, 6)
                        .frame(height: 20)
                        .background(EUMColor.text1SwiftUI, in: RoundedRectangle(cornerRadius: EUMRadius.small))
                }
                Text("(\(address.zipCode)) \(address.fullAddress)")
                    .font(EUMTypography.bodySmall)
                    .tracking(-0.07)
                    .lineSpacing(2)
                    .foregroundStyle(EUMColor.text1SwiftUI)
                    .fixedSize(horizontal: false, vertical: true)
            }
        } else {
            HStack(spacing: 8) {
                Text(emptyText)
                    .font(EUMTypography.bodySmall)
                    .tracking(-0.07)
                    .foregroundStyle(EUMColor.text2SwiftUI)
                Spacer(minLength: 0)
                EUMButton(title: "배송지 등록", kind: .secondary, size: .small) {
                    onAddressChange()
                }
                .fixedSize()
            }
        }
    }
}

struct CheckoutProgress: View {
    let currentStep: Int
    var marksCurrentStepComplete = false

    private let titles = ["배송지", "결제", "완료"]

    var body: some View {
        HStack(alignment: .top, spacing: 8) {
            ForEach(titles.indices, id: \.self) { index in
                if index > 0 {
                    Rectangle()
                        .fill(index + 1 <= currentStep ? EUMColor.text1SwiftUI : EUMColor.lineSwiftUI)
                        .frame(height: 1.5)
                        .frame(maxWidth: .infinity)
                        .padding(.top, 11.25)
                }
                VStack(spacing: 6) {
                    let isComplete = index + 1 < currentStep || (marksCurrentStepComplete && index + 1 == currentStep)
                    Group {
                        if isComplete {
                            Image(systemName: "checkmark")
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundStyle(EUMColor.inverseSwiftUI)
                        } else {
                            Text("\(index + 1)")
                                .font(EUMTypography.captionMedium)
                                .foregroundStyle(index + 1 == currentStep ? EUMColor.inverseSwiftUI : EUMColor.text3SwiftUI)
                        }
                    }
                    .frame(width: 24, height: 24)
                    .background(
                        isComplete || index + 1 == currentStep ? EUMColor.text1SwiftUI : EUMColor.backgroundSwiftUI,
                        in: Circle()
                    )
                    .overlay {
                        Circle().strokeBorder(
                            isComplete || index + 1 == currentStep ? Color.clear : EUMColor.lineStrongSwiftUI,
                            lineWidth: 1.5
                        )
                    }
                    Text(titles[index])
                        .font(index + 1 <= currentStep ? EUMTypography.captionMedium : EUMTypography.captionRegular)
                        .foregroundStyle(index + 1 <= currentStep ? EUMColor.text1SwiftUI : EUMColor.text3SwiftUI)
                }
                .fixedSize()
            }
        }
        .padding(.horizontal, 40)
        .padding(.top, 12)
        .frame(height: 72, alignment: .top)
        .frame(maxWidth: .infinity)
        .background(EUMColor.backgroundSwiftUI)
    }
}

struct CheckoutOrderItemRow: View {
    let item: CheckoutOrderItem

    var body: some View {
        HStack(alignment: .center, spacing: 12) {
            RoundedRectangle(cornerRadius: EUMRadius.medium)
                .fill(EUMColor.surfaceSecondarySwiftUI)
                .frame(width: 56, height: 56)
                .overlay {
                    Image("ProductPlaceholder")
                        .resizable()
                        .scaledToFit()
                        .frame(width: 20, height: 20)
                }
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: 2) {
                Text(item.title)
                    .font(EUMTypography.bodySmall)
                    .tracking(-0.07)
                    .foregroundStyle(EUMColor.text1SwiftUI)
                Text("\(item.option) · \(item.quantity)개")
                    .font(EUMTypography.captionRegular)
                    .foregroundStyle(EUMColor.text3SwiftUI)
                Text(item.price)
                    .font(EUMTypography.labelMedium)
                    .tracking(-0.07)
                    .foregroundStyle(EUMColor.text1SwiftUI)
            }
            Spacer(minLength: 0)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }
}

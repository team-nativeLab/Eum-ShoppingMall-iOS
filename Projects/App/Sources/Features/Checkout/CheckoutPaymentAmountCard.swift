import SwiftUI

/// 결제 금액 카드: 상품금액·배송비·할인과 최종 결제금액.
struct CheckoutPaymentAmountCard: View {
    let itemTotal: String
    let shippingFee: String
    let total: String

    var body: some View {
        VStack(spacing: 0) {
            VStack(spacing: 8) {
                amountRow(title: "상품금액", amount: itemTotal)
                amountRow(title: "배송비", amount: shippingFee)
                amountRow(title: "할인", amount: "-₩0")
            }
            Rectangle()
                .fill(EUMColor.lineSwiftUI)
                .frame(height: 1)
                .padding(.vertical, 12)
            HStack {
                Text("최종 결제금액")
                    .font(EUMTypography.labelMedium)
                    .tracking(-0.07)
                    .foregroundStyle(EUMColor.text1SwiftUI)
                Spacer()
                Text(total)
                    .font(.custom(EUMFontName.bold, size: 24, relativeTo: .title))
                    .tracking(-0.6)
                    .foregroundStyle(EUMColor.text1SwiftUI)
            }
        }
        .padding(20)
        .background(EUMColor.backgroundSwiftUI, in: RoundedRectangle(cornerRadius: EUMRadius.large))
        .overlay(RoundedRectangle(cornerRadius: EUMRadius.large).stroke(EUMColor.lineSwiftUI, lineWidth: 1))
    }

    private func amountRow(title: String, amount: String) -> some View {
        HStack {
            Text(title)
                .foregroundStyle(EUMColor.text2SwiftUI)
            Spacer()
            Text(amount)
                .foregroundStyle(EUMColor.text1SwiftUI)
        }
        .font(EUMTypography.bodySmall)
        .tracking(-0.07)
    }
}

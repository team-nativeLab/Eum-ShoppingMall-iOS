import Combine
import SwiftUI

/// Customer-center phone and hours from `GET /api/v1/company`, loaded once per app run.
@MainActor
final class CustomerCenterContactStore: ObservableObject {
    static let shared = CustomerCenterContactStore()

    @Published private(set) var phoneNumber: String?
    @Published private(set) var operatingHours: String?
    private var hasLoaded = false

    func loadIfNeeded() async {
        guard !hasLoaded, !CatalogRepository.usesLocalSamples,
              let company = try? await AppServices.shared.companyInfo() else { return }
        hasLoaded = true
        apply(phone: company.customerCenterPhone, tel: company.customerCenterTel, hours: company.customerCenterHours)
    }

    func apply(phone: String?, tel: String?, hours: String?) {
        phoneNumber = Self.text(phone) ?? Self.text(tel)
        operatingHours = Self.text(hours)
    }

    /// `tel:` link with digits only, or nil when there is no number to dial.
    static func callURL(for phoneNumber: String?) -> URL? {
        let digits = (phoneNumber ?? "").filter(\.isNumber)
        return digits.isEmpty ? nil : URL(string: "tel:\(digits)")
    }

    private static func text(_ value: String?) -> String? {
        guard let value = value?.trimmingCharacters(in: .whitespacesAndNewlines), !value.isEmpty else { return nil }
        return value
    }
}

struct CustomerCenterContactCard: View {
    let viewModel: CustomerCenterViewModel
    let onCall: () -> Void
    let onContact: () -> Void

    @ObservedObject private var store = CustomerCenterContactStore.shared
    @Environment(\.openURL) private var openURL

    private var usesSamples: Bool { CatalogRepository.usesLocalSamples }
    /// Sample runs keep the Figma placeholders; real runs show the server values or a "not ready" note.
    private var phoneText: String { usesSamples ? viewModel.phoneNumber : store.phoneNumber ?? "전화 상담 준비 중" }
    private var hoursText: String {
        usesSamples ? viewModel.operatingHours : store.operatingHours ?? "1:1 문의는 언제든 남겨 주세요."
    }
    private var callURL: URL? { usesSamples ? nil : CustomerCenterContactStore.callURL(for: store.phoneNumber) }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("고객센터")
                .font(EUMTypography.captionMedium)
                .foregroundStyle(EUMColor.text3SwiftUI)
                .frame(minHeight: 16)

            Text(phoneText)
                .font(EUMTypography.heading2)
                .tracking(-0.44)
                .foregroundStyle(EUMColor.text1SwiftUI)
                .frame(minHeight: 30)

            Text(hoursText)
                .font(EUMTypography.captionRegular)
                .foregroundStyle(EUMColor.text2SwiftUI)
                .frame(minHeight: 16)

            HStack(spacing: 8) {
                EUMButton(title: "전화 걸기", kind: .secondary, size: .medium) {
                    if let callURL { openURL(callURL) } else { onCall() }
                }
                .disabled(!usesSamples && callURL == nil)
                EUMButton(title: "1:1 문의하기", kind: .primary, size: .medium, action: onContact)
            }
        }
        .padding(20)
        .frame(maxWidth: .infinity, alignment: .leading)
        .eumCardBackground(cornerRadius: 12)
        .task { await store.loadIfNeeded() }
    }
}

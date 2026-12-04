import Foundation
import Combine

struct QuoteInquiryProduct: Identifiable, Equatable {
    let id: String
    let name: String
    let option: String
    let quantity: Int

    static let sample = QuoteInquiryProduct(
        id: "quote-product-sample",
        name: "제품명",
        option: "L",
        quantity: 300
    )
}

struct QuoteInquiryCompletionDetails {
    let inquiryNumber: String
    let inquiryType: String
    let companyName: String
    let contactName: String
    let productSummary: String
    let deliveryDate: String
}

enum QuoteInquiryType: String, CaseIterable, Identifiable {
    case custom = "맞춤 제작"
    case bulk = "대량 구매"
    case regularSupply = "정기 납품"
    case other = "기타"

    var id: String { rawValue }
}

@MainActor
final class QuoteInquiryViewModel: ObservableObject {
    @Published private(set) var products: [QuoteInquiryProduct]
    @Published var inquiryType = QuoteInquiryType.custom
    @Published var company = "회사명"
    @Published var contactName = AccountStore.shared.displayName ?? "홍길동"
    @Published var phoneNumber = "010-0000-0000"
    @Published var email = "example@email.com"
    @Published var deliveryDate = ""
    @Published var deliveryArea = ""
    @Published var details = ""
    @Published private(set) var attachmentNames: [String] = []
    @Published private(set) var agreedToPrivacy = false
    @Published private(set) var submittedQuote: APIQuote?
    @Published private(set) var isSubmitting = false

    private let productID: Int64?

    init(product: HomeProduct? = nil) {
        productID = product.flatMap { Int64($0.id) }
        // A signed-in member starts from their own contact details instead of the Figma placeholders.
        if let profile = AccountStore.shared.profile {
            company = ""
            phoneNumber = profile.phone ?? ""
            email = profile.email ?? ""
        }
        if let product {
            products = [QuoteInquiryProduct(
                id: product.id,
                name: product.title,
                option: "L",
                quantity: 300
            )]
        } else {
            products = [.sample]
        }
    }

    var canSubmit: Bool {
        !products.isEmpty && !company.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            && !contactName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            && phoneNumber.filter(\.isNumber).count >= 10
            && email.contains("@") && email.contains(".") && agreedToPrivacy
            && details.count <= 1_000
    }

    var completionDetails: QuoteInquiryCompletionDetails {
        let productSummary = products.first.map { product in
            "\(product.name) 외 \(max(products.count - 1, 0))건"
        } ?? "제품 없음"
        return QuoteInquiryCompletionDetails(
            inquiryNumber: submittedQuote?.id.map { "Q-\($0)" } ?? "Q-00000000-000",
            inquiryType: inquiryType.rawValue,
            companyName: company,
            contactName: contactName,
            productSummary: productSummary,
            deliveryDate: deliveryDate.isEmpty ? "0000.00.00" : deliveryDate
        )
    }

    /// `POST /api/v1/quotes`. The server keeps one free-text `content`, so the form's
    /// type, products, delivery date / area and attachment names are written into it.
    func submit() async throws {
        isSubmitting = true
        defer { isSubmitting = false }
        let trimmedEmail = email.trimmingCharacters(in: .whitespacesAndNewlines)
        submittedQuote = try await AppServices.shared.submitQuote(APIQuoteCreateRequest(
            productId: productID,
            companyName: company.trimmingCharacters(in: .whitespacesAndNewlines),
            managerName: contactName.trimmingCharacters(in: .whitespacesAndNewlines),
            phone: phoneNumber.trimmingCharacters(in: .whitespacesAndNewlines),
            email: trimmedEmail.isEmpty ? nil : trimmedEmail,
            content: requestContent,
            privacyAgreed: agreedToPrivacy
        ))
    }

    var requestContent: String {
        var sections = ["[문의 유형] \(inquiryType.rawValue)"]
        if !products.isEmpty {
            let lines = products.map { "- \($0.name) / 옵션 \($0.option) / \($0.quantity)개" }
            sections.append((["[문의 상품]"] + lines).joined(separator: "\n"))
        }
        if !deliveryDate.isEmpty { sections.append("[납품 희망일] \(deliveryDate)") }
        if !deliveryArea.isEmpty { sections.append("[납품 지역] \(deliveryArea)") }
        if !attachmentNames.isEmpty { sections.append("[첨부 파일] \(attachmentNames.joined(separator: ", "))") }
        let trimmedDetails = details.trimmingCharacters(in: .whitespacesAndNewlines)
        if !trimmedDetails.isEmpty { sections.append("[상세 내용]\n\(trimmedDetails)") }
        return sections.joined(separator: "\n\n")
    }

    func addSampleProduct() {
        let product = QuoteInquiryProduct(
            id: "quote-product-\(products.count + 1)",
            name: "제품명",
            option: "L",
            quantity: 300
        )
        products.append(product)
    }

    func removeProduct(id: String) {
        products.removeAll { $0.id == id }
    }

    func addAttachments(_ names: [String]) {
        attachmentNames.append(contentsOf: names)
    }

    func togglePrivacyAgreement() {
        agreedToPrivacy.toggle()
    }
}

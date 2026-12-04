import Combine
import SwiftUI

/// Loads a published legal document (`GET /api/v1/legal-documents/{type}`) for real runs.
@MainActor
final class LegalDocumentViewModel: ObservableObject {
    enum State: Equatable {
        case loading
        case loaded(effectiveDate: String?, body: String)
        case unavailable
    }

    typealias Load = (_ type: String) async throws -> APILegalDocumentResponse

    let type: String
    @Published private(set) var state: State = .loading
    private let load: Load

    init(type: String, load: @escaping Load = { type in
        guard let api = AppServices.shared.api else { throw APIClientError.missingBaseURL }
        return try await api.legalDocuments.legalDocument(type: type)
    }) {
        self.type = type
        self.load = load
    }

    func reload() async {
        state = .loading
        do {
            let document = try await load(type)
            let body = document.body?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
            state = body.isEmpty ? .unavailable : .loaded(effectiveDate: Self.dateText(document.effectiveAt), body: body)
        } catch {
            state = .unavailable
        }
    }

    /// `2026-12-01` or `2026-12-01T00:00:00+09:00` → `2026.12.01`.
    static func dateText(_ value: String?) -> String? {
        guard let value, value.count >= 10 else { return nil }
        return String(value.prefix(10)).replacingOccurrences(of: "-", with: ".")
    }
}

/// Server-backed document body. Shows a short notice while the document is not published yet.
struct LegalDocumentContent: View {
    @StateObject private var viewModel: LegalDocumentViewModel
    let unavailableMessage: String

    init(type: String, unavailableMessage: String) {
        _viewModel = StateObject(wrappedValue: LegalDocumentViewModel(type: type))
        self.unavailableMessage = unavailableMessage
    }

    var body: some View {
        Group {
            switch viewModel.state {
            case .loading:
                EUMSkeletonDocument()
            case let .loaded(effectiveDate, body):
                VStack(alignment: .leading, spacing: 20) {
                    if let effectiveDate {
                        Text("시행일 \(effectiveDate)")
                            .font(EUMTypography.captionMedium)
                            .foregroundStyle(EUMColor.text2SwiftUI)
                    }
                    Text(Self.attributed(body))
                        .font(EUMTypography.bodyMedium)
                        .tracking(-0.075)
                        .foregroundStyle(EUMColor.text2SwiftUI)
                        .lineSpacing(6)
                        .fixedSize(horizontal: false, vertical: true)
                        .textSelection(.enabled)
                }
            case .unavailable:
                VStack(spacing: 12) {
                    Text(unavailableMessage)
                        .font(EUMTypography.bodyMedium)
                        .foregroundStyle(EUMColor.text2SwiftUI)
                        .multilineTextAlignment(.center)
                        .fixedSize(horizontal: false, vertical: true)
                    EUMButton(title: "다시 불러오기", kind: .secondary, size: .medium) {
                        Task { await viewModel.reload() }
                    }
                    .frame(maxWidth: 160)
                }
                .frame(maxWidth: .infinity)
                .padding(.top, 40)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .task { await viewModel.reload() }
    }

    private static func attributed(_ body: String) -> AttributedString {
        let options = AttributedString.MarkdownParsingOptions(interpretedSyntax: .inlineOnlyPreservingWhitespace)
        return (try? AttributedString(markdown: body, options: options)) ?? AttributedString(body)
    }
}

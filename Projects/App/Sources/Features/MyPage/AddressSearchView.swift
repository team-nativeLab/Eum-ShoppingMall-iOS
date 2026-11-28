import SwiftUI

struct AddressSearchResult: Identifiable, Equatable {
    let postalCode: String
    let address: String
    var jibunAddress = ""

    var id: String { postalCode + address }
}

@MainActor
final class AddressSearchViewModel: ObservableObject {
    static let mockResults = [
        AddressSearchResult(postalCode: "13529", address: "경기 성남시 분당구 판교역로 235", jibunAddress: "경기 성남시 분당구 백현동 532"),
        AddressSearchResult(postalCode: "06236", address: "서울 강남구 테헤란로 152", jibunAddress: "서울 강남구 역삼동 737"),
        AddressSearchResult(postalCode: "05551", address: "서울 송파구 올림픽로 300", jibunAddress: "서울 송파구 신천동 29")
    ]

    @Published var query = ""
    @Published private(set) var results: [AddressSearchResult]
    @Published var selectedResult: AddressSearchResult?
    @Published private(set) var hasSearched = false

    init() {
        results = Self.mockResults
    }

    var noResultsMessage: String? {
        hasSearched && results.isEmpty ? "검색 결과가 없어요. 주소를 다시 확인해 주세요." : nil
    }

    func search() {
        let normalizedQuery = query
            .lowercased()
            .filter { !$0.isWhitespace }
        hasSearched = true
        guard !normalizedQuery.isEmpty else {
            results = Self.mockResults
            selectedResult = results.first
            return
        }
        results = Self.mockResults.filter { result in
            let searchable = (result.address + result.jibunAddress).lowercased().filter { !$0.isWhitespace }
            return searchable.contains(normalizedQuery) || result.postalCode.contains(normalizedQuery)
        }
        selectedResult = results.first
    }

    func select(_ result: AddressSearchResult) {
        selectedResult = result
    }
}

struct AddressSearchView: View {
    @Environment(\.dismiss) private var dismiss
    @StateObject private var viewModel = AddressSearchViewModel()

    let onSelect: (AddressSearchResult) -> Void

    var body: some View {
        VStack(spacing: 0) {
            topBar
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    searchField
                    Text("예) 판교역로 235, 백현동 532")
                        .font(EUMTypography.captionRegular)
                        .foregroundStyle(EUMColor.text3SwiftUI)
                        .eumNormalLineHeight(fontName: EUMFontName.regular, size: 12)
                    if let noResultsMessage = viewModel.noResultsMessage {
                        Text(noResultsMessage)
                            .font(EUMTypography.bodySmall)
                            .foregroundStyle(EUMColor.text3SwiftUI)
                            .frame(maxWidth: .infinity, minHeight: 80, alignment: .center)
                            .accessibilityIdentifier("address-search-empty")
                    } else {
                        resultList
                    }
                }
                .padding(.horizontal, 20)
                .padding(.top, 16)
                .padding(.bottom, 32)
            }
            .scrollIndicators(.hidden)
        }
        .background(EUMColor.backgroundSubtleSwiftUI.ignoresSafeArea())
    }

    private var topBar: some View {
        ZStack {
            Text("주소 검색")
                .font(EUMTypography.labelLarge)
                .tracking(-0.16)
                .foregroundStyle(EUMColor.text1SwiftUI)
            HStack {
                Button { dismiss() } label: {
                    Image("ProductListBack")
                        .resizable()
                        .scaledToFit()
                        .frame(width: 24, height: 24)
                        .frame(width: 44, height: 44)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("배송지 편집으로 돌아가기")
                Spacer()
            }
            .padding(.horizontal, 8)
        }
        .frame(height: 56)
        .background(EUMColor.backgroundSubtleSwiftUI)
    }

    private var searchField: some View {
        TextField(
            "도로명, 건물명, 지번으로 검색",
            text: $viewModel.query,
            prompt: Text("도로명, 건물명, 지번으로 검색").foregroundColor(EUMColor.placeholderMutedSwiftUI)
        )
        .font(EUMTypography.bodySmall)
        .foregroundStyle(EUMColor.text1SwiftUI)
        .padding(.horizontal, 14)
        .frame(height: 50)
        .background(EUMColor.backgroundSwiftUI, in: RoundedRectangle(cornerRadius: EUMRadius.button))
        .overlay {
            RoundedRectangle(cornerRadius: EUMRadius.button)
                .strokeBorder(EUMColor.lineSwiftUI, lineWidth: 1)
        }
        .submitLabel(.search)
        .onSubmit(viewModel.search)
        .onChange(of: viewModel.query) { _, _ in viewModel.search() }
        .accessibilityIdentifier("address-search-query")
    }

    private var resultList: some View {
        VStack(spacing: 0) {
            ForEach(Array(viewModel.results.enumerated()), id: \.element.id) { index, result in
                if index > 0 {
                    Rectangle().fill(EUMColor.dividerSoftSwiftUI).frame(height: 1)
                }
                resultRow(result)
            }
        }
        .padding(.horizontal, 16)
        .background(EUMColor.backgroundSwiftUI, in: RoundedRectangle(cornerRadius: EUMRadius.button))
    }

    private func resultRow(_ result: AddressSearchResult) -> some View {
        Button {
            viewModel.select(result)
            onSelect(result)
            dismiss()
        } label: {
            VStack(alignment: .leading, spacing: 4) {
                Text(result.address)
                    .font(EUMTypography.labelMedium)
                    .foregroundStyle(EUMColor.text1SwiftUI)
                    .eumNormalLineHeight(fontName: EUMFontName.medium, size: 14)
                if !result.jibunAddress.isEmpty {
                    Text("[지번] \(result.jibunAddress)")
                        .font(EUMTypography.captionRegular)
                        .foregroundStyle(EUMColor.text3SwiftUI)
                        .eumNormalLineHeight(fontName: EUMFontName.regular, size: 12)
                }
            }
            .padding(.vertical, 12)
            .frame(maxWidth: .infinity, alignment: .leading)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("address-search-result-\(result.postalCode)")
    }
}

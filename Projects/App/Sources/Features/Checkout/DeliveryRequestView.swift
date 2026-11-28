import SwiftUI

@MainActor
final class DeliveryRequestViewModel: ObservableObject {
    static let directEntryOption = "직접 입력"
    static let options = ["문 앞에 놓아 주세요", "경비실에 맡겨 주세요", "택배함에 넣어 주세요", directEntryOption]
    static let placeholder = "선택해 주세요"
    static let customTextLimit = 100

    @Published private(set) var selectedOption: String
    @Published var customText: String

    init(initialSelection: String) {
        if Self.options.contains(initialSelection) {
            selectedOption = initialSelection
            customText = ""
        } else if initialSelection == Self.placeholder {
            // Figma A-47 opens with the first request selected.
            selectedOption = Self.options[0]
            customText = ""
        } else {
            selectedOption = Self.directEntryOption
            customText = String(initialSelection.prefix(Self.customTextLimit))
        }
    }

    /// The request shown on the address screen: the chosen option, or the typed text for direct entry.
    var selection: String {
        let detail = customText.trimmingCharacters(in: .whitespacesAndNewlines)
        if selectedOption == Self.directEntryOption {
            return detail.isEmpty ? Self.placeholder : detail
        }
        return detail.isEmpty ? selectedOption : "\(selectedOption) (\(detail))"
    }

    func select(_ option: String) {
        selectedOption = option
    }

    func limitCustomText() {
        if customText.count > Self.customTextLimit {
            customText = String(customText.prefix(Self.customTextLimit))
        }
    }
}

struct DeliveryRequestView: View {
    @Environment(\.dismiss) private var dismiss
    @StateObject private var viewModel: DeliveryRequestViewModel

    let onComplete: (String) -> Void

    init(initialSelection: String, onComplete: @escaping (String) -> Void) {
        _viewModel = StateObject(wrappedValue: DeliveryRequestViewModel(initialSelection: initialSelection))
        self.onComplete = onComplete
    }

    var body: some View {
        VStack(spacing: 0) {
            topBar
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    Text("선택한 요청 사항은 배송 기사님께 전달됩니다.")
                        .font(EUMTypography.captionRegular)
                        .foregroundStyle(EUMColor.text3SwiftUI)
                        .eumNormalLineHeight(fontName: EUMFontName.regular, size: 12)
                    optionList
                    Text("상세 요청 (선택)")
                        .font(.custom(EUMFontName.medium, size: 13, relativeTo: .subheadline))
                        .foregroundStyle(EUMColor.text1SwiftUI)
                        .eumNormalLineHeight(fontName: EUMFontName.medium, size: 13)
                    detailEditor
                    Text("\(viewModel.customText.count)/\(DeliveryRequestViewModel.customTextLimit)")
                        .font(EUMTypography.captionRegular)
                        .foregroundStyle(EUMColor.text3SwiftUI)
                        .eumNormalLineHeight(fontName: EUMFontName.regular, size: 12)
                        .frame(maxWidth: .infinity, alignment: .trailing)
                }
                .padding(.horizontal, 20)
                .padding(.top, 16)
                .padding(.bottom, 32)
            }
            .scrollIndicators(.hidden)
        }
        .background(EUMColor.backgroundSubtleSwiftUI.ignoresSafeArea())
        .safeAreaInset(edge: .bottom, spacing: 0) { bottomAction }
    }

    private var topBar: some View {
        ZStack {
            Text("배송 요청사항")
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
                .accessibilityLabel("이전 화면")
                Spacer()
            }
            .padding(.horizontal, 8)
        }
        .frame(height: 56)
        .background(EUMColor.backgroundSubtleSwiftUI)
    }

    private var optionList: some View {
        VStack(spacing: 0) {
            ForEach(Array(DeliveryRequestViewModel.options.enumerated()), id: \.element) { index, option in
                if index > 0 {
                    Rectangle().fill(EUMColor.dividerSoftSwiftUI).frame(height: 1)
                }
                optionRow(option)
            }
        }
        .padding(.horizontal, 16)
        .background(EUMColor.backgroundSwiftUI, in: RoundedRectangle(cornerRadius: EUMRadius.button))
    }

    private func optionRow(_ option: String) -> some View {
        let isSelected = viewModel.selectedOption == option
        return Button { viewModel.select(option) } label: {
            HStack {
                Text(option)
                    .font(EUMTypography.bodySmall)
                    .foregroundStyle(EUMColor.text1SwiftUI)
                Spacer(minLength: 8)
                EUMRadioIndicator(isSelected: isSelected)
            }
            .frame(height: 52)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(option)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    private var detailEditor: some View {
        TextField(
            "배송 기사님께 전달할 내용을 입력해 주세요",
            text: $viewModel.customText,
            prompt: Text("배송 기사님께 전달할 내용을 입력해 주세요").foregroundColor(EUMColor.placeholderMutedSwiftUI),
            axis: .vertical
        )
        .font(EUMTypography.bodySmall)
        .foregroundStyle(EUMColor.text1SwiftUI)
        .padding(14)
        .frame(maxWidth: .infinity, minHeight: 120, maxHeight: 120, alignment: .topLeading)
        .background(EUMColor.backgroundSwiftUI, in: RoundedRectangle(cornerRadius: EUMRadius.button))
        .overlay {
            RoundedRectangle(cornerRadius: EUMRadius.button)
                .strokeBorder(EUMColor.lineSwiftUI, lineWidth: 1)
        }
        .onChange(of: viewModel.customText) { _, _ in viewModel.limitCustomText() }
        .accessibilityLabel("배송 요청사항 상세 입력")
        .accessibilityIdentifier("delivery-request-custom-input")
    }

    private var bottomAction: some View {
        EUMButton(title: "저장", size: .large) {
            onComplete(viewModel.selection)
            dismiss()
        }
        .accessibilityIdentifier("delivery-request-complete")
        .padding(.horizontal, 20)
        .padding(.vertical, 12)
        .background(EUMColor.backgroundSwiftUI.ignoresSafeArea(edges: .bottom))
        .overlay(alignment: .top) { Rectangle().fill(EUMColor.lineSwiftUI).frame(height: 1) }
    }
}

/// Figma radio (20 pt): filled text-1 when selected, white with a muted 1.5 pt ring otherwise.
struct EUMRadioIndicator: View {
    let isSelected: Bool

    var body: some View {
        Circle()
            .fill(isSelected ? EUMColor.text1SwiftUI : EUMColor.backgroundSwiftUI)
            .overlay {
                Circle().strokeBorder(isSelected ? EUMColor.text1SwiftUI : EUMColor.placeholderMutedSwiftUI, lineWidth: 1.5)
            }
            .frame(width: 20, height: 20)
            .accessibilityHidden(true)
    }
}

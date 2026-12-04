import SwiftUI

/// Gray placeholder blocks with a soft shimmer, shown while server data loads so screens feel faster than a spinner.
struct EUMSkeletonBlock: View {
    var width: CGFloat?
    var height: CGFloat
    var cornerRadius: CGFloat = 6

    var body: some View {
        RoundedRectangle(cornerRadius: cornerRadius)
            .fill(EUMColor.surfaceSwiftUI)
            .frame(width: width, height: height)
            .frame(maxWidth: width == nil ? .infinity : nil, alignment: .leading)
            .eumShimmer()
    }
}

private struct EUMShimmerModifier: ViewModifier {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var phase: CGFloat = -1

    func body(content: Content) -> some View {
        content
            .overlay {
                if !reduceMotion {
                    GeometryReader { proxy in
                        LinearGradient(
                            colors: [.clear, EUMColor.backgroundSwiftUI.opacity(0.55), .clear],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                        .frame(width: proxy.size.width * 0.6)
                        .offset(x: phase * proxy.size.width * 1.6)
                    }
                    .mask(content)
                    .allowsHitTesting(false)
                }
            }
            .onAppear {
                guard !reduceMotion else { return }
                withAnimation(.linear(duration: 1.2).repeatForever(autoreverses: false)) { phase = 1 }
            }
    }
}

extension View {
    func eumShimmer() -> some View { modifier(EUMShimmerModifier()) }
}

/// A card-shaped list row placeholder (orders, addresses, announcements, events).
struct EUMSkeletonListRow: View {
    var showsThumbnail = false

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            if showsThumbnail {
                EUMSkeletonBlock(width: 64, height: 64, cornerRadius: 8)
            }
            VStack(alignment: .leading, spacing: 10) {
                EUMSkeletonBlock(width: 120, height: 12)
                EUMSkeletonBlock(height: 16)
                EUMSkeletonBlock(width: 180, height: 12)
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(EUMColor.backgroundSwiftUI, in: RoundedRectangle(cornerRadius: 12))
        .overlay(RoundedRectangle(cornerRadius: 12).stroke(EUMColor.lineSwiftUI, lineWidth: 1))
    }
}

/// A vertical stack of list row placeholders that fills the screen.
struct EUMSkeletonList: View {
    var rows = 5
    var showsThumbnail = false

    var body: some View {
        ScrollView {
            VStack(spacing: 12) {
                ForEach(0..<rows, id: \.self) { _ in
                    EUMSkeletonListRow(showsThumbnail: showsThumbnail)
                }
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 16)
        }
        .scrollDisabled(true)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("불러오는 중")
    }
}

/// A two-column product card grid placeholder.
struct EUMSkeletonProductGrid: View {
    var items = 4

    var body: some View {
        LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)], spacing: 20) {
            ForEach(0..<items, id: \.self) { _ in
                VStack(alignment: .leading, spacing: 8) {
                    EUMSkeletonBlock(height: 160, cornerRadius: 10)
                    EUMSkeletonBlock(width: 60, height: 10)
                    EUMSkeletonBlock(height: 14)
                    EUMSkeletonBlock(width: 80, height: 14)
                }
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("상품을 불러오는 중")
    }
}

/// Home screen placeholder: banner, category row, and a product grid.
struct EUMSkeletonHome: View {
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                EUMSkeletonBlock(height: 180, cornerRadius: 12)
                HStack(spacing: 16) {
                    ForEach(0..<5, id: \.self) { _ in
                        VStack(spacing: 6) {
                            EUMSkeletonBlock(width: 48, height: 48, cornerRadius: 24)
                            EUMSkeletonBlock(width: 40, height: 10)
                        }
                        .frame(maxWidth: .infinity)
                    }
                }
                EUMSkeletonBlock(width: 140, height: 18)
                EUMSkeletonProductGrid()
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 16)
        }
        .scrollDisabled(true)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("홈 화면을 불러오는 중")
    }
}

/// Text document placeholder (terms, privacy).
struct EUMSkeletonDocument: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            EUMSkeletonBlock(width: 110, height: 12)
            ForEach(0..<3, id: \.self) { _ in
                EUMSkeletonBlock(width: 160, height: 18)
                    .padding(.top, 12)
                EUMSkeletonBlock(height: 14)
                EUMSkeletonBlock(height: 14)
                EUMSkeletonBlock(width: 220, height: 14)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("문서를 불러오는 중")
    }
}

/// Review card placeholder.
struct ReviewSkeletonCard: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                EUMSkeletonBlock(width: 60, height: 12)
                Spacer()
                EUMSkeletonBlock(width: 70, height: 12)
            }
            EUMSkeletonBlock(width: 100, height: 14)
            EUMSkeletonBlock(height: 14)
            EUMSkeletonBlock(width: 200, height: 14)
        }
        .padding(16)
        .background(EUMColor.backgroundSwiftUI, in: RoundedRectangle(cornerRadius: 12))
        .overlay(RoundedRectangle(cornerRadius: 12).stroke(EUMColor.lineSwiftUI, lineWidth: 1))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("리뷰를 불러오는 중")
    }
}

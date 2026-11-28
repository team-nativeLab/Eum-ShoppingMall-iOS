import SwiftUI
import UIKit

extension View {
    /// Applies a Figma fixed line height (e.g. HF/Body M = 15 pt on 24 pt) to Noto Sans KR text.
    /// The difference from the font's natural line height becomes line spacing plus half-leading on each side.
    func eumLineHeight(_ lineHeight: CGFloat, fontName: String, size: CGFloat) -> some View {
        let natural = UIFont(name: fontName, size: size)?.lineHeight ?? size * 1.448
        let extra = lineHeight - natural
        return lineSpacing(max(0, extra)).padding(.vertical, extra / 2)
    }
}

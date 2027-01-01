import Kingfisher
import SwiftUI

/// Turns a server image path into a loadable URL.
/// - Absolute https URLs (S3/CDN uploads) and scheme-relative `//host/...` are used as-is.
/// - `/files/...` is the server's local upload storage, served by the API host, so it is joined to the API base URL.
/// - Other relative paths such as `/assets/web/...` are web-only static files the app cannot reach → placeholder.
enum EUMImageURL {
    private static let defaultAPIBaseURL = try? APIConfiguration().baseURL

    static func resolve(_ raw: String?, apiBaseURL: URL? = defaultAPIBaseURL) -> URL? {
        guard let raw = raw?.trimmingCharacters(in: .whitespacesAndNewlines), !raw.isEmpty else { return nil }
        if raw.hasPrefix("/files/") {
            guard let apiBaseURL else { return nil }
            return URL(string: apiBaseURL.absoluteString.replacingOccurrences(of: "/+$", with: "", options: .regularExpression) + raw)
        }
        let absolute = raw.hasPrefix("//") ? "https:" + raw : raw
        guard let url = URL(string: absolute), url.scheme?.lowercased() == "https", url.host?.isEmpty == false else {
            return nil
        }
        return url
    }
}

/// Loads a remote product image through Kingfisher (memory + disk cache, downsampling) and shows
/// `placeholder` while loading, on failure, or when there is no URL.
struct EUMRemoteImage<Placeholder: View>: View {
    /// Longest edge, in pixels, an image is decoded at. Keeps large originals from filling memory.
    private static var maxPixelSide: CGFloat { 1200 }

    let url: URL?
    @ViewBuilder let placeholder: () -> Placeholder

    @State private var didFail = false

    var body: some View {
        if let url, !didFail {
            KFImage(url)
                .setProcessor(DownsamplingImageProcessor(size: CGSize(width: Self.maxPixelSide, height: Self.maxPixelSide)))
                .cacheOriginalImage()
                .fade(duration: 0.2)
                .placeholder { placeholder() }
                .onFailure { _ in didFail = true }
                .resizable()
                .scaledToFill()
        } else {
            placeholder()
                .onChange(of: url) { didFail = false }
        }
    }
}

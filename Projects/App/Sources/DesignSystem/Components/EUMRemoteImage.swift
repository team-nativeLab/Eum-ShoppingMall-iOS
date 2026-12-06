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

/// Loads a remote product image and shows `placeholder` while loading, on failure, or when there is no URL.
struct EUMRemoteImage<Placeholder: View>: View {
    let url: URL?
    @ViewBuilder let placeholder: () -> Placeholder

    var body: some View {
        if let url {
            AsyncImage(url: url, transaction: Transaction(animation: .easeOut(duration: 0.2))) { phase in
                if case let .success(image) = phase {
                    image
                        .resizable()
                        .scaledToFill()
                } else {
                    placeholder()
                }
            }
        } else {
            placeholder()
        }
    }
}

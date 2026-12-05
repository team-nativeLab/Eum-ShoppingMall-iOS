import SwiftUI

/// Turns a server image path into a loadable URL.
/// Only absolute https URLs (or scheme-relative `//host/...`) are used; relative paths such as
/// `/assets/web/...` point at web-only static files the app cannot reach, so they fall back to the placeholder.
enum EUMImageURL {
    static func resolve(_ raw: String?) -> URL? {
        guard let raw = raw?.trimmingCharacters(in: .whitespacesAndNewlines), !raw.isEmpty else { return nil }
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

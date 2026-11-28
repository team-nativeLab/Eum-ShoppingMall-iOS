import Foundation

/// Checks the debug-only `-debug-screen <Figma code>` argument so a screen can open in a specific state.
/// Always false in release builds.
enum DebugLaunchState {
    static func matches(_ codes: String...) -> Bool {
        #if DEBUG
        guard let code = DebugScreenLaunch.requestedCode() else { return false }
        return codes.contains(code)
        #else
        return false
        #endif
    }
}

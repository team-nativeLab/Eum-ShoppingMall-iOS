import SwiftUI

struct AuthenticationFlowView: View {
    private enum Screen {
        case login
        case signUp
        case emailLookup
        case emailLookupResult(String)
        case emailLookupEmpty
        case passwordLookup
        case passwordReset
        case passwordResetComplete
    }

    @State private var screen = Self.initialScreen
    @State private var passwordLookupOrigin = Screen.login
    @State private var passwordReset = (email: "", code: "")
    @State private var presentedMessage: String?
    let onClose: () -> Void
    var onLoginSuccess: (() -> Void)?

    /// Debug builds can open a specific auth screen with `-debug-screen <Figma code>`.
    private static var initialScreen: Screen {
        #if DEBUG
        switch DebugScreenLaunch.requestedCode() {
        case "A-14", "A-14b", "A-39", "A-39p", "A-56": return .signUp
        case "A-27": return .emailLookup
        case "A-27r": return .emailLookupResult("exam***@email.com")
        case "A-27z": return .emailLookupEmpty
        case "A-28": return .passwordLookup
        case "A-28n": return .passwordReset
        case "A-28d": return .passwordResetComplete
        default: return .login
        }
        #else
        return .login
        #endif
    }

    var body: some View {
        Group {
            switch screen {
            case .login:
                LoginView(
                    onClose: onClose,
                    onSignUpTap: { screen = .signUp },
                    onEmailLookupTap: { screen = .emailLookup },
                    onPasswordLookupTap: showPasswordLookup,
                    onLoginSuccess: onLoginSuccess,
                    initialErrorState: DebugLaunchState.matches("A-13e")
                )
            case .signUp:
                SignUpView(onBack: { screen = .login })
            case .emailLookup:
                EmailLookupView(
                    onBack: { screen = .login },
                    onPasswordLookup: showPasswordLookup,
                    onFindEmail: { email in
                        if let email {
                            screen = .emailLookupResult(email)
                        } else {
                            screen = .emailLookupEmpty
                        }
                    }
                )
            case let .emailLookupResult(email):
                EmailLookupResultView(
                    email: email,
                    onClose: onClose,
                    onLogin: { screen = .login },
                    onPasswordLookup: showPasswordLookup
                )
            case .emailLookupEmpty:
                EmailLookupEmptyView(
                    onClose: onClose,
                    onFindAgain: { screen = .emailLookup },
                    onSignUp: { screen = .signUp }
                )
            case .passwordLookup:
                PasswordLookupView(
                    onBack: { screen = passwordLookupOrigin },
                    onContinue: { email, code in
                        passwordReset = (email, code)
                        screen = .passwordReset
                    }
                )
            case .passwordReset:
                PasswordResetView(
                    email: passwordReset.email,
                    code: passwordReset.code,
                    onBack: { screen = .passwordLookup },
                    onContinue: { screen = .passwordResetComplete }
                )
            case .passwordResetComplete:
                PasswordResetCompleteView(
                    onClose: onClose,
                    onLogin: { screen = .login }
                )
            }
        }
        .alert("안내", isPresented: messagePresented) {
            Button("확인", role: .cancel) { presentedMessage = nil }
        } message: {
            Text(presentedMessage ?? "")
        }
    }

    private func showPasswordLookup() {
        passwordLookupOrigin = screen
        screen = .passwordLookup
    }

    private var messagePresented: Binding<Bool> {
        Binding(get: { presentedMessage != nil }, set: { if !$0 { presentedMessage = nil } })
    }
}

struct AuthenticationFlowViewPreview: PreviewProvider {
    static var previews: some View {
        AuthenticationFlowView(onClose: {})
    }
}

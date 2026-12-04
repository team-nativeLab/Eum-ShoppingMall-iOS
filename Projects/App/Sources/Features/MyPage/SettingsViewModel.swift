import Combine
import Foundation
import UserNotifications

@MainActor
final class SettingsViewModel: ObservableObject {
    enum MarketingChannel: String, CaseIterable {
        case appPush = "앱 푸시"
        case sms = "문자(SMS)"
        case email = "이메일"
        case nightBenefits = "야간 혜택 알림"
    }

    @Published var appPushEnabled = true
    @Published private(set) var deviceNotificationsAllowed = true
    @Published var marketingAppPushEnabled = true
    @Published var marketingSMSEnabled = false
    @Published var marketingEmailEnabled = true
    @Published var nightMarketingEnabled = false
    @Published private(set) var marketingChangeToast: String?

    private var toastDismissTask: Task<Void, Never>?

    let lastUpdatedDate = "0000.00.00"
    /// 앱 번들의 표시 버전(Project.swift의 MARKETING_VERSION).
    let appVersion = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "1.0.0"

    init() {
        if DebugLaunchState.matches("A-35t") {
            marketingAppPushEnabled = false
            marketingChangeToast = "\(lastUpdatedDate) 마케팅 앱 푸시 수신 거부가 처리되었습니다."
        }
    }

    func refreshDeviceNotificationAuthorization() async {
        // Figma captures assume device notifications are allowed, except the A-35p state.
        if DebugLaunchState.matches("A-35", "A-35g", "A-35t", "A-35l") {
            deviceNotificationsAllowed = true
            return
        }
        let status = await UNUserNotificationCenter.current().notificationSettings().authorizationStatus
        deviceNotificationsAllowed = Self.allowsNotifications(status: status)
    }

    static func allowsNotifications(status: UNAuthorizationStatus) -> Bool {
        switch status {
        case .authorized, .provisional, .ephemeral:
            true
        case .denied, .notDetermined:
            false
        @unknown default:
            false
        }
    }

    func marketingSetting(for channel: MarketingChannel) -> Bool {
        switch channel {
        case .appPush: marketingAppPushEnabled
        case .sms: marketingSMSEnabled
        case .email: marketingEmailEnabled
        case .nightBenefits: nightMarketingEnabled
        }
    }

    func setMarketingSetting(_ isEnabled: Bool, for channel: MarketingChannel) {
        guard marketingSetting(for: channel) != isEnabled else { return }

        switch channel {
        case .appPush:
            marketingAppPushEnabled = isEnabled
            // Night benefits are delivered by marketing push, so they turn off together.
            if !isEnabled { nightMarketingEnabled = false }
        case .sms: marketingSMSEnabled = isEnabled
        case .email: marketingEmailEnabled = isEnabled
        case .nightBenefits: nightMarketingEnabled = isEnabled
        }

        let decision = isEnabled ? "동의" : "거부"
        showMarketingToast("\(lastUpdatedDate) 마케팅 \(channel.rawValue) 수신 \(decision)가 처리되었습니다.")
    }

    func dismissMarketingToast() {
        toastDismissTask?.cancel()
        toastDismissTask = nil
        marketingChangeToast = nil
    }

    private func showMarketingToast(_ message: String) {
        toastDismissTask?.cancel()
        marketingChangeToast = message
        toastDismissTask = Task { [weak self] in
            try? await Task.sleep(nanoseconds: 3_000_000_000)
            guard !Task.isCancelled else { return }
            self?.marketingChangeToast = nil
        }
    }
}

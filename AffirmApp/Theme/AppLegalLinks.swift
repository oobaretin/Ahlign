import Foundation

/// Public legal pages. Enable GitHub Pages: repo Settings → Pages → Build from `main` / `docs`.
/// Or replace with your custom domain before App Store submission.
enum AppLegalLinks {
    static let privacyPolicyURL = URL(string: "https://oobaretin.github.io/Halignd/privacy")
    static let termsOfUseURL = URL(string: "https://oobaretin.github.io/Halignd/terms")

    static var hasHostedLegalPages: Bool {
        privacyPolicyURL != nil && termsOfUseURL != nil
    }
}
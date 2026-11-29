import Foundation

/// Host these documents on a public HTTPS URL before App Store submission, then update the URLs below.
/// Default links point at the GitHub repo docs until you publish your own domain.
enum AppLegalLinks {
    static let privacyPolicyURL = URL(string: "https://github.com/oobaretin/Ahlign/blob/main/docs/privacy.md")
    static let termsOfUseURL = URL(string: "https://github.com/oobaretin/Ahlign/blob/main/docs/terms.md")

    static var hasHostedLegalPages: Bool {
        privacyPolicyURL != nil && termsOfUseURL != nil
    }
}
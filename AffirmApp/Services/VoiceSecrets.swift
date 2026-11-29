import Foundation

/// Production ElevenLabs key: set `ElevenLabsAPIKey` in the target’s Info (xcconfig / build setting).
/// Never shown in Settings for release builds.
enum VoiceSecrets {
  private static var embeddedSecrets: [String: Any]? {
        guard let url = Bundle.main.url(forResource: "ElevenLabsSecrets", withExtension: "plist"),
              let data = try? Data(contentsOf: url),
              let plist = try? PropertyListSerialization.propertyList(from: data, options: [], format: nil),
              let dict = plist as? [String: Any]
        else { return nil }
        return dict
    }

    static var elevenLabsAPIKey: String {
        let fromEmbed = (embeddedSecrets?["ElevenLabsAPIKey"] as? String)?
            .trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        if !fromEmbed.isEmpty { return fromEmbed }
        return (Bundle.main.object(forInfoDictionaryKey: "ElevenLabsAPIKey") as? String)?
            .trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
    }

    static var hasBundledAPIKey: Bool {
        isPlausibleAPIKey(elevenLabsAPIKey)
    }

    /// ElevenLabs **user** API keys from the dashboard are `sk_…` strings (not 64-char hex hashes).
    static func isPlausibleAPIKey(_ key: String) -> Bool {
        let trimmed = key.trimmingCharacters(in: .whitespacesAndNewlines)
        guard trimmed.count >= 20 else { return false }
        return trimmed.hasPrefix("sk_")
    }

    /// Bundled xcconfig key present but rejected by `isPlausibleAPIKey`.
    static var bundledKeyRejectedForFormat: Bool {
        let bundled = elevenLabsAPIKey
        return !bundled.isEmpty && !isPlausibleAPIKey(bundled)
    }

    /// Voice ID from xcconfig (`ElevenLabsVoiceID` in Info) or app default.
    static var elevenLabsVoiceID: String {
        let fromEmbed = (embeddedSecrets?["ElevenLabsVoiceID"] as? String)?
            .trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let bundled = !fromEmbed.isEmpty
            ? fromEmbed
            : ((Bundle.main.object(forInfoDictionaryKey: "ElevenLabsVoiceID") as? String)?
                .trimmingCharacters(in: .whitespacesAndNewlines) ?? "")
        guard !bundled.isEmpty,
              bundled.count <= 64,
              bundled.allSatisfy({ $0.isLetter || $0.isNumber })
        else {
            return ElevenLabsDefaults.voiceID
        }
        return bundled
    }
}
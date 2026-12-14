# Halignd (AffirmApp)

Guided **Root → Crown** meditation for **iOS 17+**: affirmations, pulse-and-glow visuals, optional **ElevenLabs** voice (premium), and a completion moment with all centers lit.

## Requirements

- **Xcode 15+** (project is `AffirmApp.xcodeproj`)
- **iOS 17+**
- [ElevenLabs](https://elevenlabs.io) API key for affirmation voice when subscribed (no system TTS fallback)

## Open & run

1. Open **`AffirmApp.xcodeproj`** in Xcode (not only the repo folder — otherwise the toolbar may show **No Scheme**).
2. Set your **Team** on the AffirmApp target if needed.
3. Choose the **AffirmApp** scheme and an iPhone simulator.
4. Run (⌘R).

**CLI build:**

```bash
xcodebuild -scheme AffirmApp -destination 'generic/platform=iOS Simulator' build
```

## ElevenLabs (shipping)

End users do not enter API keys in release. The target links **`Configuration/Secrets.xcconfig`** (gitignored):

1. Copy `Configuration/Secrets.example.xcconfig` → `Secrets.xcconfig` if needed.
2. Set `INFOPLIST_KEY_ElevenLabsAPIKey = sk_…` (no quotes) from [ElevenLabs API keys](https://elevenlabs.io/app/settings/api-keys).
3. **Product → Clean Build Folder**, then run. Voice uses the embedded key when premium is active.

**Voice ID** defaults to `45UYeUCUrGxt4rWuj2Ir`. **Debug:** Settings → *Advanced audio* can override via Keychain. Never commit `Secrets.xcconfig`.

Playback prefers **AVAudioPlayer**, then **AVPlayer**, then **AVAudioEngine** (engine waits for an IO cycle before `play()`). Audio is cached under Caches.

## Subscriptions (StoreKit 2)

Local testing: **`Configuration/Products.storekit`** (3-day trial on monthly & yearly). In **Scheme → Run → Options**, set **StoreKit Configuration** to that file.

| Product ID | Notes |
|------------|--------|
| `com.halignd.app.premium.monthly` | 3-day trial, then monthly |
| `com.halignd.app.premium.yearly` | 3-day trial, then yearly |

Bundle ID: **`com.halignd.app`**. Subscription group: **`halignd_premium`**.

**Begin journey** and **ElevenLabs voice** require an active subscription or trial. Use a Sandbox Apple ID for purchase tests.

## App flow

| Screen | What you do |
|--------|-------------|
| **Launch splash** | Short breathe on return visits |
| **Onboarding** | First run only — Listen / Glow / Ready (skippable) |
| **Home** | Streak + last journey, preview figure, **Begin journey** (bottom); **slider** = customize, **gear** = settings |
| **Customize** | One center at a time — affirmation, repetitions; **Save & continue** |
| **Session** | Pulse, voice, pause / next; dimmed chrome during pulse |
| **Complete** | Mask reveal, journey count, **Done** or **Journey again** |
| **Paywall** | Plans + single subscribe CTA; redacted loading while StoreKit loads |
| **Settings → Habit** | Optional **daily reminder** (local notification) |

## UI / UX

Shared tokens live under **`AffirmApp/Theme/`**:

- **`DesignTokens.swift`** — spacing, type, surfaces, touch targets (44pt / 52pt primary buttons)
- **`MotionTokens.swift`** + **`A11y`** — durations, springs, **Reduce Motion** helpers
- **`HapticFeedback.swift`** — success / light feedback on key actions

Principles used across screens: one primary CTA per screen, thumb-zone bottom bars, staged focus, `.redacted` while subscription metadata loads, VoiceOver labels on main actions.

## Project layout

```
affirmapp/
├── AffirmApp.xcodeproj
├── Configuration/          # Secrets (gitignored), StoreKit config
├── README.md
└── AffirmApp/
    ├── AffirmAppApp.swift
    ├── Models/
    ├── ViewModels/
    ├── Services/
    ├── Theme/
    ├── Views/
    ├── Scripts/            # embed-elevenlabs-secrets.sh
    └── Resources/Assets.xcassets
```

## Release path

Follow in order: [`docs/testflight-checklist.md`](docs/testflight-checklist.md) → **ASC copy** [`docs/app-store-metadata.md`](docs/app-store-metadata.md) → **screenshots** [`docs/screenshots-workflow.md`](docs/screenshots-workflow.md) → privacy [`docs/app-privacy-asc.md`](docs/app-privacy-asc.md) → review notes [`docs/app-review-notes.md`](docs/app-review-notes.md). Key rotation: [`docs/key-rotation.md`](docs/key-rotation.md).

## Legal (App Store)

- Draft policies: [`docs/privacy.md`](docs/privacy.md), [`docs/terms.md`](docs/terms.md)
- In-app links use `AppLegalLinks.swift` — **replace URLs** with your hosted HTTPS pages before submission (GitHub `blob` links are OK for early TestFlight only).

## Security & privacy

- **On-device** session data: `UserDefaults` + Keychain (`SessionStore`); no account server.
- **ElevenLabs:** affirmation text is sent to `api.elevenlabs.io` over HTTPS when premium voice runs.
- Keys in the binary can be extracted — use a **backend TTS proxy** for high-assurance production.
- Never commit `Secrets.xcconfig`, `.env`, or live API keys.
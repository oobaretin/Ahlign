# App Store Privacy questionnaire (draft)

Use this when filling **App Privacy** in App Store Connect. Adjust if your practices change.

## Data collection

| Category | Collected? | Linked to user? | Used for tracking? | Notes |
|----------|------------|-----------------|--------------------|--------|
| **Purchases** | Yes | Apple handles | No | StoreKit subscriptions only |
| **User ID / email** | No | — | No | No accounts |
| **Contact info** | No | — | No | |
| **Health / Fitness** | No | — | No | Wellness content, not HealthKit |
| **Other data** | Optional | See below | No | Affirmation **text** sent to ElevenLabs when premium voice is on |
| **Product interaction** (optional) | No server | — | No | Streak/journey stats and reminder prefs stay **on device** only |

## Third-party data sharing

- **ElevenLabs** — affirmation strings for TTS when premium voice is enabled (HTTPS). Not linked to Apple ID in the app.
- **Apple** — payments and subscriptions.

## Privacy Policy URL

https://oobaretin.github.io/Halignd/privacy

(Enable GitHub Pages from `/docs` — see `testflight-checklist.md`.)

## Nutrition label tips

- Do **not** claim “Data Not Collected” if voice sends text to ElevenLabs.
- Typical choice for ElevenLabs text: **Data Used to Provide Product Features**, not used for tracking, **not linked** to identity in your app.
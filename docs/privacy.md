# Halignd Privacy Policy

**Last updated:** December 12, 2025

Halignd (“the app”) is a meditation and affirmations app for iOS. This policy describes what data the app handles.

## Summary

- We do **not** operate user accounts or a login server.
- Journey preferences (affirmations, repetitions, settings) are stored **on your device**.
- **Subscriptions** are processed by **Apple**; we do not receive your payment card details.
- With **Premium voice** enabled, affirmation **text** is sent to **ElevenLabs** over HTTPS to generate audio. We do not send your name, email, or Apple ID to ElevenLabs.

## Data stored on your device

- Chakra journey configuration and app settings (`UserDefaults`)
- Journey statistics (completed journeys, streak count, last journey date) — **local only**
- Optional debug API key override (`Keychain`, debug builds only)
- Cached voice audio files (`Caches`)

## Third-party services

| Service | Purpose | Data shared |
|---------|---------|-------------|
| **Apple App Store / StoreKit** | Subscriptions and restore | Handled under Apple’s privacy policy |
| **ElevenLabs** | Text-to-speech for affirmations | Affirmation text and voice settings needed for synthesis |

## Your choices

- Turn off **Voice during session** in Settings to avoid sending text to ElevenLabs.
- **Daily reminders** are optional local notifications; reminder scheduling stays on your device — we do not run a reminder server.
- Delete the app to remove on-device data.
- Manage or cancel subscriptions in **Settings → Apple ID → Subscriptions**.

## Children

The app is not directed at children under 13.

## Contact

For privacy questions, contact the developer at the email listed on the App Store product page.

## Changes

We may update this policy; the “Last updated” date will change when we do.
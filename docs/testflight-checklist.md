# TestFlight checklist (step 1)

## Before you archive

- [ ] **Rotate ElevenLabs key** if the old key was ever committed to git ([elevenlabs.io](https://elevenlabs.io/app/settings/api-keys)).
- [ ] `Configuration/Secrets.xcconfig` has the new `sk_…` key (not committed).
- [ ] **Product → Clean Build Folder**, then build once on a **physical iPhone** (voice is most reliable on device).
- [ ] Signing: **AffirmApp** target → **Automatically manage signing** → Team **WKDVVK3M56** (already set in project).

## Archive & upload

1. Select **Any iOS Device (arm64)** (not a simulator).
2. **Product → Archive**.
3. **Distribute App** → **App Store Connect** → **Upload**.
4. Wait for processing in [App Store Connect](https://appstoreconnect.apple.com) → **TestFlight**.

## App Store Connect (first time)

Create the app record:

| Field | Value |
|--------|--------|
| Name | Ahlign |
| Bundle ID | `com.affirmapp.ChakraAffirmations` |
| SKU | e.g. `ahlign-ios-001` |

**Subscriptions** — group `ahlign_premium`:

| Product ID |
|------------|
| `com.affirmapp.ChakraAffirmations.premium.monthly` |
| `com.affirmapp.ChakraAffirmations.premium.yearly` |

Match **3-day free trial** and prices to `Configuration/Products.storekit`.

## GitHub Pages (legal URLs)

Repo **Settings → Pages → Build and deployment → Source: Deploy from branch `main` / folder `/docs`**.

After deploy (~2 min), verify:

- https://oobaretin.github.io/Ahlign/privacy
- https://oobaretin.github.io/Ahlign/terms

## Internal TestFlight test (5 min)

- [ ] Onboarding skip / complete
- [ ] Start **free trial** (Sandbox Apple ID on device)
- [ ] **Begin journey** → voice plays
- [ ] **Restore purchases**
- [ ] Privacy / Terms links open in Safari
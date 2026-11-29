# ElevenLabs API key rotation (security step 1)

If a key was ever committed to git (`Secrets.example.xcconfig` in commit `d038bf5`), treat it as **compromised**:

1. [ElevenLabs → Profile → API Keys](https://elevenlabs.io/app/settings/api-keys) — **revoke** the old key, **create** a new `sk_…` key.
2. Update **local only** `Configuration/Secrets.xcconfig` (never commit).
3. **Clean Build Folder** and rebuild.
4. Optional: scrub git history with `git filter-repo` if the key was live (advanced).

App does not phone home with the key except to `api.elevenlabs.io` for TTS.
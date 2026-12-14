# Screenshots workflow (App Store Connect)

Capture **portrait** frames that show real UI (not empty loaders). Prefer **status bar clean** (9:41 AM, full signal) via Xcode simulator defaults.

---

## 1. Prepare Xcode

1. Open **`AffirmApp.xcodeproj`**.
2. **Scheme → Edit Scheme → Run → Options**  
   - **StoreKit Configuration:** `Configuration/Products.storekit`  
   (So paywall shows **$9.99 / $59.99** and trial text.)
3. **Simulator** device for each size class (see table below).
4. **Run (⌘R)** once; complete **Sandbox trial** or use StoreKit testing transaction so **Begin journey** works and paywall shows prices.

### Reset first-run (fresh onboarding / splash)

**Simulator → Device → Erase All Content and Settings**, or delete the app icon and reinstall.

---

## 2. Devices to use (simulators)

| ASC slot | Simulator (examples) | Notes |
|----------|----------------------|--------|
| **6.7" Display** | iPhone 16 Pro Max | Primary iPhone set |
| **6.5" Display** | iPhone 15 Plus / 14 Plus | If ASC still asks for this class |
| **6.1" Display** | iPhone 16 / 15 | Second iPhone set |
| **12.9" iPad Pro** | iPad Pro 13-inch (M4) | App supports iPad (`TARGETED_DEVICE_FAMILY = 1,2`) |

List installed runtimes:

```bash
xcrun simctl list devices available | grep -E 'iPhone 16 Pro Max|iPad Pro'
```

Boot a device (example):

```bash
xcrun simctl boot "iPhone 16 Pro Max" 2>/dev/null || true
open -a Simulator
```

In Xcode, select that simulator as run destination before ⌘R.

---

## 3. Shot list (5–8 frames per device size)

Capture the **same story** on each required size; iPad can use fewer if ASC allows subset (upload at least Home + Session).

| # | Screen | How to get there | Why |
|---|--------|------------------|-----|
| 1 | **Home** | Launch after splash | Hero figure + Begin journey |
| 2 | **Customize** | Tap sliders on Home | Shows depth / personalization |
| 3 | **Paywall** | Log out premium or new install → Begin journey | **Prices + trial** (required for sub review too) |
| 4 | **Session** | Begin journey (with trial) — mid **pulse** on step 1–3 | Core experience |
| 5 | **Complete** | Finish journey (tap through faster or shorten reps in Setup) | “Aligned” payoff |
| 6 | **Settings** (optional) | Gear icon | Voice + subscription state |

**Order for ASC:** Apple shows screenshots in **upload order** — put **Home** first, **Session** or **Complete** second.

---

## 4. Capture methods

### A. Simulator menu (easiest)

With Simulator focused: **File → Save Screen** (or **⌘S**).  
Saves PNG at native resolution to Desktop.

### B. Helper script (named files)

From repo root, app running in booted simulator:

```bash
./AffirmApp/Scripts/capture-screenshot.sh home
./AffirmApp/Scripts/capture-screenshot.sh session
```

Files go to **`docs/screenshots/export/`** (gitignored).

### C. Physical device

**Side button + volume up** → add to Photos → AirDrop to Mac.  
Ensure resolution matches an accepted class (modern iPhones map to 6.7"/6.1").

---

## 5. Post-processing (light)

- **Crop:** None if full-screen simulator PNGs.
- **No marketing frames required** unless you want App Store marketing templates in Figma/Sketch.
- **Avoid:** personal notifications, real phone numbers, debug banners.

Optional resize (only if a shot is wrong size — prefer correct simulator):

```bash
# Example — avoid unless needed
sips -z 2796 1290 wrong-size.png --out 01-home-6.7.png
```

---

## 6. Upload in App Store Connect

1. **My Apps → Halignd → iOS App → 1.0 Prepare for Submission**
2. **App Previews and Screenshots** → select **iPhone 6.7"** (and other sizes).
3. Drag PNGs in story order (01 Home → …).
4. Repeat for **iPad Pro 12.9"** if listing on iPad.
5. For **each subscription**, **Subscription → App Review Information → Screenshot** → use paywall frame with visible prices.

---

## 7. Quick QA before upload

- [ ] Paywall shows **Monthly + Yearly** and **prices** (not redacted forever)
- [ ] No Xcode “Debug” chrome
- [ ] Text readable at thumbnail size
- [ ] Same **dark** aesthetic across frames

See also: [`screenshots-checklist.md`](screenshots-checklist.md).
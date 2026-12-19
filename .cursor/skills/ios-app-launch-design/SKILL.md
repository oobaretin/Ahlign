---
name: ios-app-launch-design
description: Design guidance for making a mobile app look intentionally designed and convert well. Use this skill whenever the user is picking a visual style for an app, says an app looks "AI slop" or "vibecoded", wants to polish or redesign screens, or is designing onboarding, a paywall, a subscription trial flow, a free trial screen, App Store screenshots, or an App Store listing. Also use it when the user pastes tips about conversion psychology, onboarding flows, or screenshot layouts and wants them applied, even if they never say "skill". Works for SwiftUI/iOS first, and for any mobile or web app UI.
---

# iOS App Launch Design

Turns a working app into one that looks designed, onboards well, and sells itself in the App Store.

## How to use this skill

1. Work out which job the user needs, then read ONLY the matching reference file:

| Job | Read |
|---|---|
| Choose or change a visual style | `references/styles.md` |
| App looks generic, "AI slop", or "vibecoded"; polish pass | `references/not-vibecoded.md` |
| Onboarding flow, paywall, trial, sign-in, conversion | `references/onboarding-paywall.md` |
| App Store screenshots or listing visuals | `references/appstore-screenshots.md` |

2. If a request spans jobs (e.g. "launch prep"), read each relevant file, in the order above.
3. Look at what exists first (screens, code, screenshots) before recommending anything. Name specific problems on specific screens, not generic advice.
4. Give a short plan before building. Change one screen or flow at a time and keep the app buildable.

## Core principles (apply to every job)

- **One idea per screen.** One hero, one primary action.
- **One palette, every color has a job.** One brand color, used only where eyes should go.
- **Cut anything that is only decoration.** Keep details that carry data.
- **Consistency beats variety.** Same spacing, radii, type scale, and icon style everywhere. Define tokens once.
- **Show the outcome, not the feature list.**
- **Native first on iOS.** Follow Apple HIG, use SF Symbols, system text styles (Dynamic Type), and respect Reduce Motion and contrast (WCAG AA).

## Guardrails (read before recommending conversion tactics)

Many popular conversion tips are creator claims, not proven facts. Treat each as a hypothesis to A/B test, never as a guarantee.

- No fake testimonials, fake reviews, fake counters, or fake scarcity. They break App Review rules, consumer-protection law, and user trust.
- Paywalls must show the price, billing period, trial length, and when the first charge happens, in plain words. Include Restore Purchases and an easy close button. Check the current App Review guidelines on subscriptions before shipping.
- Do not ask for sign-in before the user has seen value unless the app truly needs an account. Make it optional where possible.
- For apps touching children, health, or family routines, skip loss-framing, guilt, and fake-effort tactics (see `onboarding-paywall.md`). Trust matters more than a few points of conversion.
- Never invent statistics. If a number is not from the user's own data, say it is unverified.

## Output format

When advising: a short list of specific fixes per screen, ordered by impact.
When building: a Cursor/SwiftUI-ready prompt or the code change itself, scoped to one step.
When the user pastes a list of tips: map each tip to the screen it affects, mark which are worth doing now, and flag any that conflict with the guardrails.

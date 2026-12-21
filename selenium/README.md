# Selenium Phone Operator

Selenium is an Android-first bilingual voice assistant foundation with an iOS Flutter project scaffold exported by CI.

## Current capabilities
- Flutter dark interface with selectable English (India) and Hindi (India) speech recognition and spoken responses. Availability depends on installed device speech/TTS services.
- Offline commands for time/date/help, opening a supported installed app, going back, and tapping visible text.
- Hindi/English aliases for common app names and basic command phrases.
- Multi-step command parsing for supported sequences separated by “then”, “and then”, “after that”, semicolons, “phir”, “fir”, and “उसके बाद”. Selenium validates every step before starting, then asks for confirmation step-by-step. A failed step stops the remaining plan.
- Android native bridge and opt-in Accessibility Service. The user must enable it in Android Settings.
- Cloudflare Worker template for an OpenAI-compatible online assistant endpoint.
- GitHub Actions builds a debug APK and packages the generated iOS project source.

## Build artifacts
Open **Actions → Selenium Android APK and iOS project** and download:
- `selenium-debug-apk` — Android debug APK.
- `selenium-ios-project` — Flutter iOS project source archive.

The iOS source archive is not an installable iOS app. Building/signing/running iOS requires macOS with Xcode and Apple signing setup.

## Android setup
Install the debug APK, tap the accessibility icon, and enable **Selenium Operator** in Android Accessibility settings. You can disable it there at any time. Android may show additional permission prompts depending on device and OS version.

## Online AI backend
Deploy `backend/worker.js` as a Cloudflare Worker. Configure Worker secrets/variables:
- `AI_BASE_URL` — OpenAI-compatible chat completions endpoint.
- `AI_API_KEY` — provider API key (keep this server-side).
- `AI_MODEL` — model identifier.

Build the app with `--dart-define=SELENIUM_API_URL=https://YOUR-WORKER.workers.dev`. The Worker is only a template until you deploy it and configure a provider. Provider free quotas and terms vary. Do not put provider keys in the mobile app or commit them to Git.

## Important limitations
This is **not yet a full autonomous phone operator**. Multi-step execution is currently limited to the supported open-app, back, and visible-text tap actions; it does not yet have a general-purpose AI planning/execution engine, continuous wake-word listening, notification reading, WhatsApp message sending, calling, alarm creation, or broad device-setting controls. The current online AI endpoint returns text; it cannot directly execute AI-generated device actions.

Android app control is limited to the supported app-launch, back, and visible-text tap bridge. Other apps can block accessibility automation; banking/payment screens, CAPTCHA, protected apps, and some games are not supported. Consequential actions such as sending messages, purchases, payments, and deleting data need dedicated user-confirmed flows and are intentionally not implemented.

iOS does not permit unrestricted cross-app UI automation. A future iOS version must use supported App Intents, Shortcuts, URL schemes, and app APIs. The exported iOS folder is only the Flutter platform scaffold, not a completed iOS operator.

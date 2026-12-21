# Selenium Phone Operator

Selenium is an Android-first bilingual voice assistant foundation with an iOS Flutter project scaffold exported by CI.

## Current capabilities
- Flutter dark interface with selectable English (India) and Hindi (India) speech recognition and spoken responses. Availability depends on installed device speech/TTS services.
- Offline commands for opening supported installed apps, going back, tapping visible text, typing into an editable field, and scrolling.
- Hindi/English aliases for common app names and basic command phrases.
- Multi-step command parsing for supported sequences separated by “then”, “and then”, “after that”, semicolons, “phir”, “fir”, and “उसके बाद”. Selenium validates every step before starting, then asks for confirmation step-by-step. A failed step stops the remaining plan.
- Android native bridge and opt-in Accessibility Service. The user must enable it in Android Settings.
- GitHub Actions builds a debug APK and packages the generated iOS project source.

## Build artifacts
Open **Actions → Selenium Android APK and iOS project** and download:
- `selenium-debug-apk` — Android debug APK.
- `selenium-ios-project` — Flutter iOS project source archive.

The iOS source archive is not an installable iOS app. Building/signing/running iOS requires macOS with Xcode and Apple signing setup.

## Android setup
Install the debug APK, tap the accessibility icon, and enable **Selenium Operator** in Android Accessibility settings. You can disable it there at any time. Android may show additional permission prompts depending on device and OS version.

## Network and API use

Selenium's current command-processing and phone-control path is fully offline: it does not call Gemini, Cloudflare Workers, or any external API. Speech recognition and text-to-speech use the Android device's installed speech services; offline availability depends on the language packs and device configuration. No API key or backend deployment is required.

## Important limitations
This is **not yet a full autonomous phone operator**. Multi-step execution is limited to supported open-app, back, visible-text tap, type-text and scroll actions. It does not yet have a general-purpose AI action planner, continuous wake-word listening, notification reading, WhatsApp message sending, calling, alarm creation, or broad device-setting controls.

Android Accessibility can interact only with UI elements exposed by the active app. Apps may block automation, change their interface, or expose incomplete labels. Banking/payment screens, CAPTCHA, protected apps, and some games are not supported. Sending messages/comments, purchases, payments, and deleting data require dedicated user-confirmed flows and are not implemented as final actions.

iOS does not permit unrestricted cross-app UI automation. A future iOS version must use supported App Intents, Shortcuts, URL schemes, and app APIs. The exported iOS folder is only the Flutter platform scaffold, not a completed iOS operator.

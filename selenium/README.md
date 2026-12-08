# Selenium Phone Operator
Android-first bilingual voice assistant foundation.

## Included
- Flutter UI with speech-to-text and spoken replies (device speech services required).
- Offline commands for time/date/help, supported app launches, back, and confirmed visible-text taps.
- Android native bridge and opt-in Accessibility Service.
- Cloudflare Worker template for an OpenAI-compatible AI endpoint.
- GitHub Actions debug APK build.

## Build
Open **Actions → Selenium Android APK → Run workflow**. Download artifact `selenium-debug-apk` from the completed run. Pushes touching `selenium/**` also trigger a build.

## Android setup
Install the APK, tap the accessibility icon, and enable **Selenium Operator** in Android Accessibility settings. You can disable it there at any time.

## AI backend
Deploy `backend/worker.js` as a Cloudflare Worker. Set Worker variables/secrets `AI_BASE_URL`, `AI_API_KEY`, and `AI_MODEL`. Build with `--dart-define=SELENIUM_API_URL=https://YOUR-WORKER.workers.dev`. Keep provider keys server-side. Free provider quotas vary.

## Limitations
This is not an unrestricted autonomous agent. App control depends on Android Accessibility permission and target-app behavior. Banking/payment screens, CAPTCHA, protected apps, and some games may block automation. Sending messages, purchases, payments, and deleting data are not implemented. iOS requires a separate Shortcuts/App Intents integration; this implementation is Android-only.

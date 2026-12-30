# Aira Flutter app

Cross-platform Aira assistant foundation for Android and iOS.

## Included
- Dark futuristic Aira chat interface and animated-ready assistant orb.
- Short voice-input sessions using the device speech recognition service.
- Spoken assistant replies using device text-to-speech.
- Configurable AI backend endpoint; no provider secret is stored in the app.

## Run locally
Install Flutter SDK, then:

```bash
cd aira_flutter
flutter create . --platforms=android,ios
flutter pub get
flutter run
```

To connect a backend that implements `POST /chat` and returns JSON such as `{"reply":"Hello" }`:

```bash
flutter run --dart-define=AI_API_BASE_URL=https://YOUR-BACKEND-DOMAIN
```

The backend must keep AI provider keys server-side, authenticate requests, apply rate limits, and return a `reply` string. Never put an API key in Dart code or a mobile app build.

## Permissions
- Android: add microphone permission to `android/app/src/main/AndroidManifest.xml`.
- iOS: add `NSMicrophoneUsageDescription` and `NSSpeechRecognitionUsageDescription` to `ios/Runner/Info.plist`.

Voice input is user-started and intended for short commands/conversations. The speech plugin does not provide a reliable always-on wake-word service. A true Android "Hey Aira" mode needs a separately engineered native foreground service and explicit microphone consent; iOS should use in-app voice or Shortcuts rather than promising a third-party always-on wake word.

## Not yet production-ready
No live AI backend, calling/SMS/WhatsApp device actions, wake-word service, signing, or physical-device QA is included yet. Device actions must be permission-gated and confirm sensitive actions before execution.

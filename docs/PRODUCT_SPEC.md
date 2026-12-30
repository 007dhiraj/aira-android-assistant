# Aira — Cross-platform AI Assistant Product Brief

## Product identity
- Name: Aira
- Wake phrase: "Hey Aira"
- Visual direction: futuristic, premium, clean AI assistant
- Platforms: Android and iPhone
- Primary experience: ChatGPT-style conversational AI plus an opt-in personal voice assistant that can perform supported device actions.

## Product principles
1. Voice and text are first-class; users can switch between them at any time.
2. Ask for platform permissions only when a feature is first used, and explain why.
3. Confirm consequential actions (placing calls, sending messages, deleting data, purchases) before execution unless the user has explicitly enabled a safe, narrow automation.
4. Never pretend an action succeeded. Report permission, connectivity, or platform limitations clearly.
5. Keep user data private; store only what is needed and provide controls to clear chat history and memory.

## Core experience
- Chat: streaming conversational responses, conversation history, rename/delete chats, regenerate/copy responses.
- Voice: speech-to-text, spoken responses, interruptible playback, Hindi/English/Hinglish language handling.
- Wake phrase: "Hey Aira", with opt-in activation and visible microphone state.
- Device actions: open apps, open contacts/dialer, initiate calls through platform-supported flows, compose SMS/messages, set alarms/timers, check battery/time, and open navigation.
- Messaging: use supported share sheets, app links, or compose intents; do not claim silent WhatsApp sending where the OS/app does not permit it.
- AI tools: web search, image generation, and document/PDF analysis as separately permissioned capabilities.
- Personalization: user-controlled preferences and optional saved facts.

## Cross-platform architecture
- Shared app UI and business logic: Flutter (Dart).
- Platform-specific integrations: Kotlin on Android and Swift on iOS through platform channels/plugins.
- AI gateway: secure server-side API proxy; never ship provider secrets in the mobile app. Support provider/model abstraction so models can be changed without a client release.
- Backend: Firebase or Supabase for authentication, profile, synced conversation metadata, and secure storage. Final provider selection remains an implementation decision.
- Local storage: encrypted platform storage for tokens and sensitive settings.
- Observability: crash reporting and privacy-conscious diagnostics; never log raw microphone audio or private prompts by default.

## Platform reality and constraints
- Android: app intents can open apps and hand off calls/messages. Background wake-word listening requires an explicit foreground-service design, microphone permission, notification, battery testing, and device-specific validation. Android/OEM restrictions can affect reliability.
- iPhone: iOS does not allow a third-party app to behave exactly like Siri or continuously listen for a custom wake phrase in the background. Aira should support push-to-talk, app-open voice sessions, Shortcuts/App Intents where available, and clearly communicate this limitation.
- Calls and messaging must use OS-supported flows and user authorization. Sensitive actions require confirmation or device authentication.

## Delivery milestones
### M0 — Foundation
- Flutter app shell, responsive design system, onboarding, permission education, chat screen, settings.
- Platform build setup for Android and iOS.
### M1 — AI chat
- Secure AI gateway integration, streaming replies, chat history, model/provider abstraction.
### M2 — Voice
- Speech recognition, text-to-speech, interruption, language selection, voice UI.
### M3 — Device actions
- Contacts/dialer, app launch, SMS compose, alarms/timers, battery/time, maps links.
- Explicit action confirmation and permission handling.
### M4 — Wake phrase and platform integrations
- Android wake-phrase prototype with foreground service and battery/device testing.
- iOS Shortcuts/App Intents and in-app voice activation; no promise of Siri-equivalent background wake phrase.
### M5 — Hardening
- Security review, privacy controls, accessibility, offline/error states, automated tests, Android/iOS device testing, release builds.

## Acceptance criteria for first usable build
- User can open Aira, type a prompt, and receive an AI response.
- User can start a voice session, speak in Hindi/English/Hinglish, and hear Aira respond.
- Aira can open selected apps and hand off a call/message action through the supported OS UI.
- Permission-denied and unavailable-feature states are explained.
- No API secret is embedded in the client.
- Android and iOS build instructions and known platform limitations are documented.

## Existing project continuity
The existing Kotlin/Jetpack Compose Android implementation remains on `main`. This cross-platform work is isolated on `feature/cross-platform-aira` so the existing Android baseline is not overwritten.

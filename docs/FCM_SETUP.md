# Firebase Cloud Messaging — deferred setup

Remote push is intentionally not wired into this development release. Local notifications are implemented. Do not add Firebase credentials to Flutter until the app and Supabase flows have passed regression tests.

When ready:

1. Create a Firebase project and register the Android application using the final application ID.
2. Run `dart pub global activate flutterfire_cli` and `flutterfire configure` from the project root. Add the generated Firebase platform configuration files through the official FlutterFire workflow.
3. Add compatible `firebase_core` and `firebase_messaging` dependencies, initialize Firebase before `runApp`, request notification permission, and handle foreground/background/opened-message states.
4. Add a `device_tokens` table keyed by user ID and token with RLS. Users may register/remove only their own tokens. Handle token rotation and logout cleanup.
5. Send FCM HTTP v1 messages only from a trusted Edge Function or server. Store service-account credentials as backend secrets and mint OAuth access tokens server-side. Never embed an FCM server key or service-account JSON in the mobile app.
6. Avoid putting sensitive task descriptions or event details in push payloads. Use opaque IDs and fetch authorized content after the user opens the app.
7. Test Android 13+ permission denial/grant, token rotation, app foreground/background/terminated states, notification taps, logout, and multi-account device behavior.

Remote push must coexist with local scheduled reminders rather than replacing them. The current code has no FCM token table, Firebase configuration, background message handler, or remote notification sender.

# iOS share extension — planned integration, not implemented

The Flutter app does not currently receive iOS share-sheet items. A working implementation requires a native Share Extension target and an App Group shared container; a Dart MethodChannel alone cannot register an iOS share extension.

Recommended implementation when iOS support is scheduled:

1. Add an iOS Share Extension target in Xcode and enable the same App Group entitlement on the extension and containing app.
2. In the extension, accept public URL and plain-text UTIs, validate item-provider payload sizes, and write a small JSON payload plus timestamp into the App Group container.
3. Present a clear “Open HackMate” completion action. Use a registered custom URL scheme or universal link to activate the containing app; do not assume the extension can directly execute Flutter code.
4. In the host iOS app, read and validate the shared payload from the App Group container during launch/resume, then pass it to the existing Add Hackathon route through a platform channel.
5. Clear the shared payload after successful handoff, handle duplicate delivery, and retain a manual fallback if the extension or host app is unavailable.
6. Test cold start, warm start, text, URL, large payload, extension cancellation, and multiple-item share on physical iOS devices.

This document is architecture guidance only. There is no iOS extension target, entitlement, native handler, or tested iOS share workflow in this release.

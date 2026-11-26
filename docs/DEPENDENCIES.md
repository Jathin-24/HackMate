# Direct dependency constraints

The following direct dependency constraints are committed in `pubspec.yaml`. They are compatibility constraints, not a resolved lockfile. Resolve and inspect the exact transitive versions on the Windows/Flutter release environment, then commit `pubspec.lock`.

| Package | Constraint | Purpose |
|---|---:|---|
| `supabase_flutter` | `^2.8.0` | Auth, Postgres, Storage, Edge Functions |
| `flutter_riverpod` | `^2.6.1` | State management |
| `go_router` | `^14.8.1` | Navigation |
| `google_fonts` | `^6.2.1` | Typography |
| `intl` | `^0.19.0` | Date formatting |
| `uuid` | `^4.5.1` | Private storage object names |
| `file_picker` | `^8.3.7` | PDF selection |
| `url_launcher` | `^6.3.1` | Open external resources |
| `flutter_local_notifications` | `^18.0.1` | On-device deadline reminders |
| `timezone` | `^0.10.0` | Zoned notification scheduling |
| `shared_preferences` | `^2.3.5` | Device-local reminder preferences |
| `cupertino_icons` | `^1.0.8` | Icon font |

Dart SDK constraint: `>=3.7.0 <4.0.0` (Flutter 3.29+). No Firebase package is added because remote FCM is explicitly deferred. No `receive_sharing_intent` package is used; Android sharing uses the included native MethodChannel bridge.

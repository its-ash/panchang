# Panchang (store id: almanac / package: com.itsash.panchang)

Unified offline Hindu lunar calendar, daily panchang, muhurat timings, fasting dates and festival reminders (combines former `panchang` and `vrat`). Keeps Android `applicationId` `com.itsash.panchang` so existing installs update in place.

## Layout

- `lib/engine/`: Meeus Sun & Moon, mean Lahiri ayanamsa, sunrise/sunset/moonrise, tithi/nakshatra/yoga/karana segments, muhurat & choghadiya, DST rules.
- `lib/vrat/`: Declarative observance rules, Smarta Ekadashi / Bhadra / parana calculator (`VratCalendar`), bilingual catalog (`catalog.dart`).
- `lib/notify/`: `planReminders` + `Reminders` (`flutter_local_notifications`), `HomeWidgetSync` for `VratWidget`.
- `lib/app/`: `AppModel` + `AppScope`, `WidgetSync` for `PanchangWidget`.
- `lib/ui/`: 4-tab `UiShell` (`Today`, `Calendar`, `Fasts`, `Muhurat`), `detail_screen.dart`, `follow_screen.dart`, `location_screen.dart`, `settings_screen.dart`.

## Commands

- `make run`, `make test`, `make build`, `make clean`, `make deploy` (via `store.mk`).

# Coast/Field for iPhone

Native SwiftUI app for Coast. The user-facing name is Coast/Field. Session 1 brought the coastal panel and weekly planning view onto iPhone. Session 2 adds black-and-white display, current location, inland spots, storm data, weekend notifications and term explainers.

Design decisions are recorded in `docs/design-spec.md`.

The existing Omarchy plugin and Scriptable `ios/` files are unchanged.

## Open and run

```bash
cd ios-app
xcodegen generate
open Coast.xcodeproj
```

Or from the repository root:

```bash
xcodebuild -project ios-app/Coast.xcodeproj -scheme Coast -destination 'platform=iOS Simulator,name=iPhone 27.2' -derivedDataPath ios-app/DerivedData build
```

The project targets iOS 17+ and signs for Simulator with the local ad-hoc identity. A paid Apple Developer account is not required.

Simulator screenshots from Session 1 are in `docs/screenshots/`.

## What Session 1 includes

- **Week**: “Best windows this week” from saved spots and the photographer’s own “conditions line up” rules. No 1–10 score.
- **Beach**: live glance view with offshore current, next tide and cosine curve, Light (golden hour, blue hour, sunrise/sunset, azimuth/elevation, countdown), temperatures, weather, wind and waves.
- **Spots**: per-spot facing, ideal tide, subject and notes, plus the rules editor.
- **Settings**: ADMIRALTY key in the iOS Keychain, °C/°F, sample-tide preview.

UK tides use the ADMIRALTY UK Tidal API behind a `TideProvider` protocol. Discovery terms forbid caching tide data, so events stay in memory only. Without a key, the app shows labelled sample tides and live Open-Meteo weather so Simulator review still works.

Default location is Bournemouth, BH2 5HA · Pier & bay.

## Tests

```bash
xcodebuild test -project ios-app/Coast.xcodeproj -scheme Coast -destination 'platform=iOS Simulator,name=iPhone 27.2' -derivedDataPath ios-app/DerivedData
```

Covered: NWS wind chill, tide-curve interpolation, solar / golden-hour / azimuth, and conditions matching.

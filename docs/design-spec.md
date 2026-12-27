# Coast/Field design spec

Concise record of the decisions behind the iPhone app, written so the Omarchy panel can later follow the same rules. The repository name, `ios-app/` folder and bundle identifier stay `coast` / `uk.coast.app`. The user-facing iOS name is **Coast/Field**.

## Purpose

Coast/Field helps a landscape photographer decide **when it is worth going**. The opening view is a weekly plan. The live view is a 3-second glance for when they are already out.

## Design principles

- Planning view first: “Best windows this week”.
- Tactical glance: most decision-critical information first; secondary detail can sit below.
- Monospace, bold numbers, dark Tokyo Night field.
- Colour only ever means something: gold for golden hour and lined-up windows, blue for blue hour, sea cyan for tide and current, temperature colour as a scale.
- Black-and-white mode keeps that meaning readable through labels, filled versus hollow marks, and contrast. Gradients become shades of grey.
- No built-in 1–10 condition score. The photographer sets “conditions line up” rules. A window is flagged only when every enabled rule matches.
- Per-spot profiles store facing, ideal tide, subject and notes.
- UK tides only in v1, behind `TideProvider`, so a worldwide provider can slot in later.
- ADMIRALTY Discovery tide data is fetched live and held in memory only. It is never cached or stored on disk.
- Readings only. No swimming, safety or “go / don’t go” advice.
- British English in the iOS UI.

## Views

1. **Week** — ranked upcoming light windows for saved spots, with each rule shown as lined up or not.
2. **Live** — “On the beach” at a coastal spot, or “On location” inland. Light, weather and storm sit here. Tide, offshore current, waves and sea temperature appear only when the spot is coastal.
3. **Spots** — profiles and the rules editor.
4. **Settings** — ADMIRALTY key in the Keychain, °C/°F, sample tides, weekend mode.

## Location

- Default saved spot: Bournemouth, BH2 5HA · Pier & bay.
- The photographer can switch to the iPhone’s current location and back to saved spots.
- If location permission is denied or a fix is unavailable, the app says so and keeps the saved spot.
- Inland spots hide tide and marine sections. Tide rules are skipped inland so they neither break nor falsely fail.

## Light

Sunrise, sunset, golden hour, blue hour, sun azimuth and elevation, countdown to golden hour. Golden hour is sun elevation from about −4° to +6°. Blue hour is about −6° to −4°.

## Weather and storm

Open-Meteo supplies air, feels-like, wind, weather code, cloud, sea-level pressure, gusts, precipitation, CAPE, and low/mid/high cloud.

Storm phases used for photographers:

- **Building** — pressure falling with rising gusts, CAPE or heavy cloud.
- **Storm** — thunderstorm codes, heavy precipitation, or strong gusts with rain.
- **Clearing** — rain easing and pressure rising.
- **Quiet** — none of the above.

Storm detail stays below the first glance. A storm-phase rule can be enabled in “conditions line up”.

## Weekend notifications

Optional. The photographer picks Wednesday, Thursday or Friday as the start day. From that day through Sunday, Coast/Field can notify when a Saturday or Sunday window lines up. Each window is notified once.

Local notifications are scheduled after a forecast refresh. iOS background refresh is best-effort and is not guaranteed without a server. Opening the app remains the reliable check. No paid Apple Developer account is required for this Simulator build.

## Term explainers

Short photographer notes for pressure, pressure trend, CAPE, gusts, cloud layers, wind chill, azimuth, golden hour and blue hour. They open from a small “i” control and stay off the main glance.

## Data

- Open-Meteo weather, marine and geocoding. Marine readings more than 30 km from the spot are withheld.
- ADMIRALTY UK Tidal API, nearest station within 30 km, key in the Keychain.
- NWS wind chill only at air ≤ 10°C and wind > 3 mph.
- Without an ADMIRALTY key, labelled sample tides keep coastal review possible.

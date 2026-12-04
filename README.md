# Rash Hour: Boston

An original combat motorcycle racing game for iPhone, set entirely in Boston.

Race real Boston streets on a superbike — and fight while you ride. Punch,
kick, block, and grab weapons from rival riders at speed, dodge traffic,
outrun the cops, earn cash, and buy faster bikes as the league gets nastier.

> Original game in the combat-racing genre. Not affiliated with EA or
> Road Rash — all names, riders, bikes, art, and music in this project are
> our own. Boston street names and road layouts are real geography
> (stylised and compressed for 3–4 minute races); no map tiles or assets
> are copied from any mapping provider.

## V1 scope (locked)

- **1 full route: Storrow Drive** — Charles River, Hatch Shell, Mass Ave
  bridge, sunset opener. Start to finish, fully playable.
- Combat racing core: punch / kick / block / grab, dropped weapons
  (chain, pipe, bottle), rival riders, traffic cars, police chases, nitro.
- Portrait **and** landscape play, layouts and controls adapted per
  orientation.
- Steering: touch **and** tilt-to-steer (with calibration and a
  Touch / Tilt / Both setting — tilt is an option, never forced).
- Garage with the starting bike; cash earned in races.
- Art direction: full-colour sunset Boston — deep teal, river navy,
  amber. Rich on-screen world: bikes, cars, people, real streets.

The other four planned routes (Commonwealth Ave, Memorial Drive,
Seaport → South Boston, Mass Pike → Big Dig → Zakim Bridge), the full
bike roster, and league progression are post-V1 — see `docs/SPEC.md`.

## Project facts

| Field | Value |
| --- | --- |
| Display name | Rash Hour: Boston |
| Bundle ID | `com.parthey.rashhourboston` |
| SKU | `rashhourboston-ios-001` |
| Platform | iPhone (iOS) |
| GitHub repo | https://github.com/beastmodepk/rash-hour-boston/ |

## Docs

- `docs/SPEC.md` — locked V1 game spec
- `docs/TEST_ACCESS.md` — how testers get in (read this before any build)
- `docs/PUBLISHING.md` — owner-only Apple / GitHub setup checklist

## Status

Native iOS build started 2026-12-04: Swift + SceneKit (true 3D) project
in `ios/` with Route 1 (Storrow Drive) fully playable — see `ios/README.md`.
Compile status: **structurally validated only** on this machine (no Xcode
here); the GitHub Actions "Build Check" workflow on a macOS runner gives
the real compile verdict, and the "Release to TestFlight" workflow
(tag `v*`) archives and uploads using the repo's ASC secrets.

Earlier design/prototype work (Muse apps, not part of this repo's code):
concept/wireframes `rash-hour-boston-wireframes` (v0.3 approved
2026-12-04) and the playable web prototype of Route 1,
`rash-hour-boston-playable-route-1`. The web prototype proved the ride;
the native build in `ios/` is the production path.

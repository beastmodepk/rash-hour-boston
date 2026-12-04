# Rash Hour: Boston — Native iOS (Route 1)

Swift + SceneKit (true 3D, Metal-backed) iPhone game. No web-view wrapper.

- **Project:** `RashHourBoston.xcodeproj` — open in Xcode 16+, scheme `RashHourBoston`
- **Bundle ID:** `com.parthey.rashhourboston` · **Version:** 0.1.0 (1)
- **Deployment target:** iOS 17.0 · iPhone only · Portrait + landscape
- **Encryption:** `ITSAppUsesNonExemptEncryption = NO` (in Info.plist)

## What's in Route 1

Storrow Drive at sunset, start to finish (Leverett Connector → Hatch Shell
→ Mass Ave Bridge → Kenmore → BU Bridge finish):

- 3D segmented road with curves, lane dashes, Esplanade grass + people,
  Charles River, skyline towers, lamps, Hatch Shell and bridge set pieces,
  landmark sign gantries, sunset directional light + fog
- Player motorcycle + rider built from SceneKit geometry with PBR
  materials, headlight/taillight, lean physics, spinning wheels
- 7 rival riders who rubber-band, fight back, and can be punched/kicked
  into wrecks; traffic cars; a police cruiser (flashing light bar) that
  appears at 2+ heat stars
- Controls: touch steering buttons, on-screen Punch / Kick / Block /
  Nitro / Brake, tilt steering via CoreMotion with a Touch / Tilt / Both
  setting on the start screen, live tilt gauge
- HUD: position, speed (MPH), health + bike bars, cash, heat stars,
  next-landmark readout, route progress; 3-2-1-GO countdown; results
  screen with full standings

## Code layout

| File | Role |
| --- | --- |
| `RashHourBostonApp.swift` | SwiftUI app entry, hosts the game controller |
| `GameViewController.swift` | Scene, game loop, entities, controls, HUD, results |
| `GameLogic.swift` | Pure logic (race state, scoring, damage, heat, standings) — unit tested |
| `Track.swift` | Route 1 segments, landmarks, road math |
| `VehicleFactory.swift` | SceneKit builders for bikes, cars, cruiser, scenery |

Tests: `RashHourBostonTests` (XCTest over the pure logic).

## CI / Release

- `.github/workflows/build.yml` — macOS runner, `build-for-testing` with
  signing disabled; this is the real compile check.
- `.github/workflows/release.yml` — on tag `v*`: archives with automatic
  signing using the repo's App Store Connect API key secrets
  (`ASC_KEY_ID`, `ASC_ISSUER_ID`, `ASC_KEY_P8`, `ASC_TEAM_ID` — names
  only in the workflow) and uploads to TestFlight via export with
  `destination=upload` in `ExportOptions.plist`.

## Compile status

Structurally validated only from the Linux VM (no Xcode available there):
project file object graph checked (every object defined once, no dangling
references, all referenced files present). First real compile verdict
comes from the Build Check workflow.

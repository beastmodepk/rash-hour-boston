# Rash Hour: Boston — V1 Spec (locked 2026-12-04)

Concept approved by Parthey through v0.3 of the Muse concept app
(`rash-hour-boston-wireframes`). This spec locks V1; anything not listed
here is post-V1.

## The game in one line

Original Road Rash-style combat motorcycle racing — race and fight at
speed through real Boston streets, in 3–4 minute races, built phone-first.

## Routes — Boston only, real streets

All routes use real Boston street layouts and names, stylised and
compressed for race length. No copied map data or tiles.

| # | Route | Setting | Status |
| --- | --- | --- | --- |
| 1 | **Storrow Drive** | Charles River, Hatch Shell, Mass Ave bridge — sunset | **V1 — the one full route** |
| 2 | Commonwealth Ave, Back Bay | Brownstones, green mall, Citgo sign in the distance | Planned |
| 3 | Memorial Drive / Cambridge side | MIT, Harvard Bridge, skyline across the river — night + rain | Planned |
| 4 | Seaport → Summer St → South Boston | Bridges, warehouses, waterfront — cop-heavy | Planned |
| 5 | Mass Pike → Big Dig tunnel → Zakim Bridge | Tunnel lights into the cable-bridge reveal — league finale | Planned |

## Core loop

1. Pick route / race from the Boston map.
2. Race 8 rival riders through traffic over ~3–4 minutes.
3. Fight while riding (below), dodge traffic, manage bike damage and
   rider health, escape or outrun cops.
4. Finish position + takedowns earn cash.
5. Cash buys bikes and upgrades in the garage; league difficulty rises.

## Combat

- **Punch** and **kick** rivals alongside you; timed hits can knock a
  rider off their bike.
- **Block** incoming attacks.
- **Grab** — steal a weapon from a rival mid-ride, or pick up dropped
  weapons: chain, pipe, bottle. Weapons can be dropped and re-stolen.
- Rider health and bike damage are separate; a wreck costs time, not an
  instant race-over.

## Opponents & world

- **Rival riders** — 8 per race in V1, distinct colours/personalities.
- **Traffic** — cars (and other vehicles) travelling the same streets;
  a real hazard, not decoration.
- **Cops** — police bikes/cars that ram and pursue; heat escalates with
  takedowns and race progress.
- **People** — pedestrians/spectators on sidewalks and landmarks; part
  of the living street scene (not targets).

## Controls — portrait AND landscape

- The game is playable **vertically (portrait) and horizontally
  (landscape)**. Every screen — Home, Boston Map, Garage, Race HUD,
  Results, Pause — has a layout designed for each orientation; menus
  re-flow, the race HUD re-stacks. Rotating mid-menu adapts the layout.
- **Steering options (Settings ▸ Steering): Touch / Tilt / Both.**
  - Touch steering: on-screen steer zones/buttons under the thumbs.
  - Tilt steering: tilt the phone left/right to lean and steer, with a
    live on-screen tilt/lean gauge in the **same position in both
    orientations** (centred under the route bar in the Race HUD), and
    one-tap calibration (also available from Pause).
  - Tilt is always an option, never forced.
- Combat controls sit on the screen edges within thumb reach in both
  orientations: punch, kick, block, grab, nitro.

## Screens (from approved concept v0.3)

Home · Boston Map (route/league select) · Garage · Race HUD · Results ·
Pause — each in portrait and landscape.

## Art direction

- Full-colour sunset Boston: **deep teal, river navy, amber** — dusk
  sky, river light, brick, green trees, headlights.
- **No red/white/black theme** — that palette belongs to a different
  project (Daily Games) and must not be carried into this game.
- The world must read rich on screen: detailed bikes and riders, traffic
  cars, people, buildings, trees, signs, sky. No empty placeholder
  scenery in shipped screens.
- Graphics target: NFS/GTA-level look achieved by small, polished scope
  (one route done perfectly before more routes are added).

## V1 definition of done

- Route 1 (Storrow Drive) playable start → finish in the prototype.
- Combat (punch/kick/block/grab + dropped weapons), traffic, and cops
  working in that route.
- Portrait + landscape, touch + tilt steering with calibration.
- Results screen with cash earned; garage with the starting bike.
- No account or login required to play (see `docs/TEST_ACCESS.md`).

## Explicitly out of V1

- Routes 2–5, full bike roster (8–10 bikes), full league ladder.
- Multiplayer, leaderboards, cloud accounts.
- On-foot / open-world play.
- Any use of the "Road Rash" name, or EA art/music/assets.

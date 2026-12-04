# Rash Hour: Boston — Test Access Pack

Prepared FIRST, before any build, per Parthey's standing new-app rule
(2026-11-26): tester entry, demo access, copy-ready TestFlight /
App Review fields, and a copy-paste tester invite — all settled before
design/build work starts.

## How testers get in (in order)

1. **Muse playable prototype — first.** No login, no account, opens
   instantly from the Muse app. This is where the Storrow Drive route
   is proven fun before any native build.
2. **TestFlight internal group — "Rash Hour Testers"** — once the
   native iOS build exists. Internal group avoids external-review delay
   while the game is still being proven. Parthey creates the group in
   App Store Connect (account-holder step, see `docs/PUBLISHING.md`).

## Demo access

- **No demo account. No password.** The game has no accounts and no
  server sign-in by design.
- **Demo mode = guest play:** open the game and play. All V1 content
  (Route 1, starting bike) is available immediately; nothing is behind
  a login or paywall for testers.
- Nothing about this access is a secret, so it is safe to print in
  TestFlight / App Review fields exactly as written below.

## Copy-ready: TestFlight Test Information

```
App name: Rash Hour: Boston
Bundle ID: com.parthey.rashhourboston

What to test:
Route 1 — Storrow Drive — is fully playable start to finish. Please
test: (1) racing and combat (punch, kick, block, grab a weapon),
(2) traffic and police chases, (3) playing in BOTH portrait and
landscape, (4) steering set to Touch, then Tilt, in Settings >
Steering (use Calibrate before a tilt race).

Sign-in: NONE. This game has no accounts. Just open it and tap Race.

Feedback: please note your phone model, orientation used, and
steering mode with any issue you report.
```

## Copy-ready: App Review notes

```
Demo account: Not applicable — this app has no accounts, no login,
and no server sign-in. All features are available immediately on
launch as a guest player; no credentials are required to review
every part of the app.

To review: launch the app > tap Race > Route 1 (Storrow Drive).
Combat controls are on the screen edges. Portrait and landscape are
both supported; steering can be switched between Touch and Tilt in
Settings > Steering.
```

## Copy-paste tester invite message

```
🏍️ You're invited to test Rash Hour: Boston!

Combat bike racing on real Boston streets — punch, kick and outrun
the cops down Storrow Drive at sunset.

1. Install TestFlight from the App Store (free, by Apple).
2. Open this invite link on your iPhone and tap Accept / Install.
3. Open Rash Hour: Boston and just tap Race — no account, no
   password, nothing to sign up for.

Please try it both ways up (portrait and landscape), and try tilt
steering once: Settings > Steering > Tilt, tap Calibrate, then race.

Tell me what felt good, what felt broken, and your phone model.
Thank you!
```

_(Parthey pastes the TestFlight invite link into step 2 when he sends
this — the link is created when the internal group is set up.)_

## What is NOT wired yet (honest status)

- No native iOS build exists yet, so the TestFlight group, invite link,
  and the fields above become usable only after Parthey's owner steps in
  `docs/PUBLISHING.md` and the first build is uploaded.
- The Muse prototype needs no test access at all — it is the day-one
  testable surface.

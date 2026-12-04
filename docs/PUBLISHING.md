# Rash Hour: Boston — Publishing / Owner Setup Checklist

Owner-only steps for **Parthey** (Apple account holder). Alfred cannot
do these — they require Parthey's Apple ID / GitHub account. Nothing
here contains secret values; secrets are named only, and their values
go directly into GitHub's secret fields, never into chat, email, or
this repo.

## App facts (use exactly these)

| Field | Value |
| --- | --- |
| Display name | Rash Hour: Boston |
| Bundle ID | `com.parthey.rashhourboston` |
| SKU | `rashhourboston-ios-001` |
| GitHub repo URL | `________________________________` _(Parthey fills this in)_ |
| GitHub repo name | `________________________________` _(Parthey fills this in)_ |

## 1) GitHub repo — Parthey creates this

- [ ] Create the GitHub repo under **beastmodepk** (Parthey does this
      himself and provides the URL — Alfred does not create it).
- [ ] Fill in the repo URL / name in the table above.
- [ ] Tell Alfred the repo is ready (in the Rash Hour chat) — only then
      does Alfred add the remote and push this local scaffold.
- [ ] GitHub SSH note for this VM: pushes go over ssh.github.com:443
      with the per-repo deploy-key / Host-block recipe already proven on
      other repos — Alfred handles this when the repo exists.

## 2) Apple — register the bundle ID

- [ ] Go to https://developer.apple.com/account/resources/identifiers/list
- [ ] **+** → App IDs → App → register:
  - Description: Rash Hour Boston
  - Bundle ID (Explicit): `com.parthey.rashhourboston`
  - No special capabilities needed for V1.

## 3) Apple — create the App Store Connect record

- [ ] Go to https://appstoreconnect.apple.com → Apps → **+** → New App
- [ ] Fill in exactly:
  - Platform: iOS
  - Name: Rash Hour: Boston _(if Apple says the name is taken, stop and
    tell Alfred — the bundle ID does not change)_
  - Primary language: English (U.S.)
  - Bundle ID: `com.parthey.rashhourboston`
  - SKU: `rashhourboston-ios-001`
  - User access: Full Access

## 4) Apple — API key (reuse the existing one)

- [ ] Reuse the existing **Alfred CI** App Store Connect API key — the
      same key used by Parthey's other apps. **Do not create a new key**
      unless Alfred asks for one.
- [ ] If a new key ever is needed: App Store Connect → Users and Access
      → Integrations → App Store Connect API → generate with **Admin**
      access, download the `.p8` once, and hand it over only via the
      Secure Vault — never in chat.

## 5) GitHub — add the 4 repo secrets

On the new repo: Settings → Secrets and variables → Actions →
New repository secret. Add these four **names** — the values are the
same Alfred CI values used on Parthey's other repos (GitHub never
shows existing secrets back, so copy them from the original source,
not from another repo):

- [ ] `ASC_KEY_ID`
- [ ] `ASC_ISSUER_ID`
- [ ] `ASC_KEY_P8`
- [ ] `ASC_TEAM_ID`

## 6) TestFlight — after the first signed build uploads

- [ ] App Store Connect → Rash Hour: Boston → TestFlight →
      answer the export-compliance step (Missing Compliance → None /
      no non-exempt encryption) when the build appears.
- [ ] Create the internal tester group **"Rash Hour Testers"** and add
      testers (see `docs/TEST_ACCESS.md` for the invite message).
- [ ] Paste the TestFlight Test Information from `docs/TEST_ACCESS.md`.

## After these steps

Alfred wires the release pipeline (tag → signed archive → TestFlight
upload), and each merged build lands in the "Rash Hour Testers"
internal group automatically.

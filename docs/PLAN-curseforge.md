# Plan: Automated CurseForge releases

**Status: live (Dec 13 2026).** Project 1873136, token in the `CF_API_KEY` secret, v0.9.0-beta1 uploaded. Release = push a tag (docs/instructions/curseforge-release.md).
account, project, token. Step-by-step: [instructions/curseforge-release.md](instructions/curseforge-release.md).

## How it will work

```
git tag v1.0.0 && git push origin v1.0.0
        │
        ▼
GitHub Action (BigWigsMods/packager)
  - builds PartyTargetMaster-v1.0.0.zip (replaces @project-version@ in the TOC)
  - uploads to CurseForge (CF_API_KEY secret)
  - creates a GitHub Release with the same zip
```

Release type comes from the tag: `v1.0.0` → release, `v1.1.0-beta1` → beta, `v1.1.0-alpha1` → alpha.
Untagged pushes upload nothing.

## Scope: WoW Forever only

The addon targets the WoW Forever client (`## Interface: 16001`). The description and the
CurseForge game-version selection say so. Supporting other clients later would mean extra
`.toc` files (one per client) plus testing on each; see `PLAN-multi-client.md` (the addon
already detects the client and shows it).

## Step 1 — Accounts *(you)*

1. Create the CurseForge account.
2. Create the project: World of Warcraft → Addons → "Party Target Master". Pick a license. Categories:
   **Raid Frames** (main), plus **Unit Frames** and **Healer**, the same as Grid2. There is no party-frames category. First upload may go through moderation review.
3. Note the **Project ID** (shown on the project's About panel).
4. Create an **API token** in CurseForge account settings → API Tokens.

## Step 2 — GitHub repo secrets *(you, or me with `gh`)*

```bash
gh secret set CF_API_KEY      # paste the CurseForge token
```
`GITHUB_TOKEN` is provided automatically for creating GitHub Releases.
Optional later: `WAGO_API_TOKEN` (Wago Addons), `WOWI_API_TOKEN` (WoWInterface).

## Step 3 — Repo changes *(me)*

1. **Layout**: no restructure. `.pkgmeta` uses `move-folders` to lift `PartyTargetMaster/` to the zip
   root (the same setup Does It Die uses for its Forever releases). ✅
2. **TOC**: add `## X-Curse-Project-ID: <id>`.
3. **`.pkgmeta`**:
   ```yaml
   package-as: PartyTargetMaster
   manual-changelog:
     filename: CHANGELOG.md
     markup-type: markdown
   ignore:
     - README.md
     - docs
     - scripts
     - docker
     - Makefile
     - .github
     - .luacheckrc
     - .editorconfig
   ```
4. **`.github/workflows/release.yml`**:
   ```yaml
   name: Release
   on:
     push:
       tags: ["v*"]
     workflow_dispatch:   # manual dry run
   jobs:
     release:
       runs-on: ubuntu-latest
       permissions:
         contents: write
       steps:
         - uses: actions/checkout@v4
           with: { fetch-depth: 0 }
         - run: scripts/check.sh   # same Docker lint as local; a bad build never ships
         - uses: BigWigsMods/packager@v2
           with:
             args: ${{ github.event_name == 'workflow_dispatch' && '-d' || '' }}
           env:
             CF_API_KEY: ${{ secrets.CF_API_KEY }}
             GITHUB_OAUTH: ${{ secrets.GITHUB_TOKEN }}
         - uses: actions/upload-artifact@v4
           with: { name: package, path: .release/*.zip }
   ```
   `-d` skips uploads, so a manual run just builds the zip as a downloadable artifact.

## Step 4 — Verify before the first real upload

1. Run the workflow manually (dry run), download the zip, unzip into AddOns, `/reload`, check it
   loads and `## Version` shows the tag.
2. **Game version check**: CurseForge maps `## Interface: 16001` to a game version. A Forever flavor exists:
   Does It Die ships `Interface: 16001` with the same packager and lands under Forever 1.60.1. Still confirm on the first upload; if not, set it explicitly with the
   packager's `-g <version>` arg or select it in the project settings.
3. Push a `v0.9.0-beta1` tag → confirm a beta file appears on CurseForge and a GitHub Release.

## Step 5 — Routine release

1. Move "Unreleased" entries in `CHANGELOG.md` under the new version.
2. `git tag vX.Y.Z && git push origin vX.Y.Z`
3. Watch: `gh run watch`

## Open decisions

- ~~License~~: MIT (`LICENSE`).
- Also publish to Wago / WoWInterface? (Same workflow, just more secrets.)
- Ship `TestData.lua`? Current answer: yes — TEST mode is a user-facing feature.

# Publishing to CurseForge

One-time setup (parts 1-4, **done Dec 13 2026**: project 1873136, ID in the TOC, token in `CF_API_KEY`), then every release is a single git tag (part 5).
Everything on the repo side is already in place: `.pkgmeta` and `.github/workflows/release.yml`.

How it works:

```
git tag v1.0.0 && git push origin v1.0.0
        │
        ▼
GitHub Action "Release"
  1. lints the addon (scripts/check.sh, same as make check)
  2. runs the unit tests (scripts/test.sh, same as make test)
  3. BigWigsMods/packager builds PartyTargetMaster-v1.0.0-forever.zip
     (fills in @project-version@, uses CHANGELOG.md as the release notes)
  4. uploads the zip to CurseForge and creates a GitHub Release with it
```

Tag name decides the release type: `v1.0.0` = release, `v1.0.0-beta1` = beta, `v1.0.0-alpha1` = alpha.
Plain pushes to `main` never upload anything.

---

## 1. Create the CurseForge account

1. Go to https://www.curseforge.com and sign up (or sign in with Google/Discord/Twitch).
2. Go to https://authors.curseforge.com, the author portal where projects are managed. Accept the author terms if asked.
3. **Change the username.** Sign-up gives a random one (`user_...`), and the username is the author name shown on
   the project page. Set a real one in account settings before creating the project.

## 2. Create the project

1. In the author portal: **Create Project** → game **World of Warcraft** → class **Addons**.
2. Fill in:
   - **Name:** Party Target Master
   - **Summary:** *"Switch party groups in a raid with one key, then target that group's members your way: keybinds, clicks, or mouseover. Healer frames included. WoW Forever."*
   - **Description:** paste `docs/curseforge-description.md`.
   - **Main category: Raid Frames.** Additional categories: **Unit Frames** and **Healer**.
     CurseForge has no separate "party frames" category.
   - **License:** MIT (matches the repo's `LICENSE` file).
   - **Logo / avatar:** any square image (`art/icon-400.png`).
3. Save. New projects can wait for moderation before they're public. That's normal; uploads still work.
4. Open the project's page: the right-hand **About Project** box shows the **Project ID** (a number).
   Write it down.

## 3. Create the API token

1. https://authors.curseforge.com/account/api-tokens (author portal → your avatar → **API Tokens**).
2. Name it e.g. `party-keybind-master github`, then **Generate token**.
3. Copy the token right away. It's shown only once, and it's a password: never paste it into
   chat, issues or files.

## 4. Connect the repo

Store the token as a GitHub secret (it's then only visible to the workflow):

```bash
gh secret set CF_API_KEY --repo revainisdead/party-keybind-master
# paste the token when asked, Enter
```

Add the Project ID to the TOC (`PartyTargetMaster/PartyTargetMaster.toc`), under `## Version`:

```
## X-Curse-Project-ID: 123456
```

(Or give me the ID and I'll add it.) Commit and push that.

### Dry run (uploads nothing)

1. GitHub → repo → **Actions** → **Release** → **Run workflow** (on `main`).
2. When it finishes, open the run and download the **package** artifact
   (`PartyTargetMaster-<commit>-forever.zip`; a tagged build is named after the tag).
3. Unzip it into `World of Warcraft/_forever_/Interface/AddOns/`. You should get one folder,
   `PartyTargetMaster`, with the `.toc`, `Events.lua` and the app folders (`core`, `styles`, `auras`, `frames`,
   `settings`, `debug`, `Media`) directly inside. `/reload` and check it loads.

Or from the terminal: `gh workflow run release.yml` and then `gh run watch`.

## 5. Release

1. In `CHANGELOG.md`, rename `## [Unreleased]` to the version, e.g. `## [1.0.0] - 2027-01-15`. Don't add a new
   `## [Unreleased]` yet: the whole file becomes the release notes. Add it with the next change.
2. Commit, then push `main` and the tag:
   ```bash
   git push origin main
   git tag v1.0.0
   git push origin v1.0.0
   gh run watch          # follow the build
   ```
3. The file appears on CurseForge (Files tab) and as a GitHub Release.
4. The project page doesn't update itself: paste `docs/curseforge-description.md` into the description again if it
   changed, and check the images load.

The first public beta (`v0.9.0-beta1`) is out. For a big change, a beta tag first (`v0.9.0-beta2`) keeps a mistake
from going out as a full release.

## Game version (WoW Forever)

The packager reads `## Interface: 16001` from the TOC and tags the upload for the matching CurseForge
game version. **Confirmed by our own dry run (Dec 12 2026):** it reports `Build type: ... version-forever`,
`Game version: 1.60.1`. CurseForge has a **Forever** flavor: files with
`Interface: 16001` are listed under it (game version 1.60.1).
If an upload ever lands without a game version, set it on the file in the author portal, or ask me to pin
it in the workflow.

## Troubleshooting

| Problem | Fix |
|---|---|
| Workflow fails at "Lint" or "Unit tests" | Same errors as `make check` / `make test` locally. Fix them, then delete and re-push the tag: `git tag -d v1.0.0; git push origin :v1.0.0`. |
| "No CurseForge project id" / nothing uploaded | `## X-Curse-Project-ID` missing from the TOC. |
| 401 / 403 from CurseForge | Token wrong or revoked: generate a new one and run `gh secret set CF_API_KEY` again. |
| Zip has a nested `PartyTargetMaster/PartyTargetMaster` folder | `.pkgmeta`'s `move-folders` line is wrong. |
| File stuck "Under review" | First uploads are moderated by CurseForge. Wait. |

## Later (optional)

Wago Addons and WoWInterface can be added to the same workflow: one more secret each
(`WAGO_API_TOKEN`, `WOWI_API_TOKEN`) plus an ID line in the TOC.

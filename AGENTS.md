# AGENTS.md — SuperShooter / Dead Letter

Godot 4.7.2 game. Players download it from https://cartridgecode.com/dead-letter (site repo
`../web-platform/cartridgecode.com`, GitLab `web-platform/cartridgecode.com`). README.md covers the game,
controls and CI; this file covers how a new version reaches players. We release often.

## Repositories

- GitLab `dstrejc/supershooter` (project 1219) is the source of truth: push here, CI runs here.
- GitHub `david-strejc/supershooter` (private) is a mirror of the whole repo, artwork included. GitLab
  push-mirrors every branch to it over SSH (remote mirror 6, write deploy key on GitHub), so never push
  to GitHub directly. Check it with `glab api projects/1219/remote_mirrors/6` (`update_status`
  `finished`, `last_error` null).

## Release a new build

A build number is the GitLab pipeline IID of `main`; CI stamps it into `config/version`. Only a green
`main` pipeline is ever published, and a published number is never reused or overwritten.

1. Push the finished change to `main` and wait for its pipeline:
   `mr-wait --project dstrejc/supershooter main`. The `game` job must pass: it imports, plays the
   campaign, tests the dispatch board and the updater, and exports all three builds.
2. Note the pipeline IID (`glab api "projects/1219/pipelines?ref=main&per_page=1"`, field `iid`) and the
   `game` job id (`glab api "projects/1219/pipelines/<id>/jobs"`).
3. Download that job's artifact into a new empty directory. `glab api` writes 0 bytes for binaries, so use
   curl with the token from glab and never print it:
   ```sh
   mkdir -p /tmp/dl<IID> && cd /tmp/dl<IID>
   tok=$(glab config get token --host gitlab.apertia.cz)
   curl -fsSL -H "PRIVATE-TOKEN: $tok" "https://gitlab.apertia.cz/api/v4/projects/1219/jobs/<job>/artifacts" -o art.zip
   unset tok
   unzip -q art.zip 'build/DeadLetter*' macos.plist
   ```
   Expect `build/DeadLetter.x86_64`, `build/DeadLetter.exe`, `build/DeadLetter-macOS.zip`;
   `macos.plist` must show `CFBundleVersion` = the IID.
4. Publish from the site repo (it signs here, verifies the signature against the key the game embeds,
   uploads the builds to `cartridgecode.com@6.davidstrejc.cz:shared/releases/` and switches
   `release.json` last):
   ```sh
   cd ../web-platform/cartridgecode.com
   sh deploy/publish-release.sh <IID> /tmp/dl<IID>/build/DeadLetter.x86_64 /tmp/dl<IID>/build/DeadLetter.exe /tmp/dl<IID>/build/DeadLetter-macOS.zip
   ```
   It must print `Verified OK` and `published build <IID>`. It refuses a number already on the host.
5. Verify what players get:
   ```sh
   curl -s https://cartridgecode.com/api/release        # "version": <IID>, with "windows" and "macos"
   for p in windows macos linux; do curl -sI https://cartridgecode.com/download/dead-letter/$p | grep -i content-disposition; done
   curl -s https://cartridgecode.com/download/dead-letter/macos | sha256sum   # equals the artifact's zip
   ```
6. Delete `/tmp/dl<IID>`.

## What players see

- Linux: on launch the game downloads the signed build, checks its SHA-256 and replaces itself for the
  next start ("Update installed · restart to play"); the old binary stays as `.previous`.
- Windows and macOS cannot replace themselves: the title and pause menus show
  "Build N is out · press U to download", and U opens the download page. Builds before 71 do not do this.
- Every build checks only at launch.

## Rules

- The signing key is `~/.config/dead-letter/release.pem` on David's workstation. Never copy, print or
  commit it; the game embeds only the public key (`scripts/release_key.gd`).
- Never edit files on the host by hand. Builds go only through `publish-release.sh`; site code goes through
  the site repo's `main` (its CI deploys it).
- Roll back with a new number: revert on `main`, wait for green, publish that build. Players never go to a
  lower version, because the updater ignores a manifest that is not newer than the running build.
- Windows is not Authenticode-signed (SmartScreen asks once) and macOS is ad-hoc signed, not notarized
  (Gatekeeper asks once). Both are open items in the site repo's `.plan/TODO.md`.
- Export templates (Linux, Windows, macOS) come from the project package registry `godot/4.7.2`. A new
  Godot version needs its templates uploaded there first.
- `main` is shared with other sessions: pull before you push, and if a push is rejected, rebase onto
  `origin/main` and push again. Never force-push.

# HANDOFF.md

## Completed (2026-12-25)
- Playnite's own updater ran and undid the view button patch. `fix` now installs a launcher (`start-playnite.sh` in the prefix) that reapplies it at every start (`install_launcher`).

## Completed (2026-12-24)
- `fix` registers `steam://` links in the prefix, so Playnite's Link actions reach native Steam (`install_bridge`).

## Completed (2026-12-18)
- Owner tested the HowLongToBeat, GameActivity and Playtime Insights add-ons from Playnite's add-on browser: they install and work. Listed as tested in `README.md` (with Ludusavi). Docs only, no script change.
- Earlier today: FFXVI add-on history restored from the Windows backup; animated description clips shown as a still frame (add-on v1.3); AVIF description images converted to PNG (v1.2); Ludusavi bridge confirmed.
- Files: `README.md`, `TASKS.md`, `HANDOFF.md`.

## Current State
- `main` pushed, no uncommitted changes, no known bugs.
- Tested only on Fedora 45, Wine 11.23 Staging, AMD GPU.
- Not tested: script add-ons in the interface, Flatpak Steam (not installed on this PC).
- QUBE's description stills (add-on v1.3) not yet confirmed by the owner: restart Playnite and download QUBE's metadata again.
- Game icons are 32x32 (what native Steam caches); larger `.ico` files would need `appinfo.vdf` parsing.
- Backup `~/Games/playnite-backup-before-powershell` (3 GB) must not be deleted without asking the owner.

## Next Step
- Owner confirms QUBE's description stills.
- If the owner imports the full Steam library, remap the rest of the Windows add-on history (113 GameActivity games, 580 Playtime Insights sessions) the same way (LiteDB tip in `AGENTS.md`).
- Flatpak Steam support: `find_steam_dir` and `STEAM_CMD` in `playnite-on-linux.sh`; needs a PC with Flatpak Steam.

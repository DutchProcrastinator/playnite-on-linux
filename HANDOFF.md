# HANDOFF.md

## Completed (2026-12-31)
- The launcher copies the Steam library list at every start. Tested with a stand-in `wine`.
- Added the `repair` command and the "Repair Playnite" menu action, and hid "New Window". Tested in a copy of the prefix in a headless display.
- The launcher patches `libcef.dll` to save memory (see `DECISIONS.md`). A store sign-in was not tested with it.
- Files: `playnite-on-linux.sh`, `README.md`, `TASKS.md`, `DECISIONS.md`, `AGENTS.md`, `HANDOFF.md`.

## Current State
- No uncommitted changes, no known bugs.
- The real prefix has the launcher and `repair-playnite.sh`, so `fix` was run there.
- Not yet confirmed by the owner: "Repair Playnite" from the dock menu (may need a log out first), the FFXIV backup from Playnite's menu, the view buttons, and QUBE's description stills (restart Playnite and download QUBE's metadata again).
- Not tested: repair refusing while a game runs.
- Right after an update Playnite may restart itself without the launcher, so empty squares can show until the next start from the app menu.
- Tested only on Fedora 45, Wine 11.23 Staging, AMD GPU. Not tested: script add-ons in the interface, Flatpak Steam (not installed here).
- Game icons are 32x32 (what native Steam caches); larger ones would need `appinfo.vdf` parsing.
- `~/Games/playnite-backup-before-powershell` (3 GB) must not be deleted without asking the owner.

## Next Step
- Owner confirms the points above; check `repair.log` in the prefix if Repair fails (`cmd_repair` in `playnite-on-linux.sh`).
- If the owner imports the full Steam library, remap the rest of the Windows add-on history (113 GameActivity games, 580 Playtime Insights sessions) the same way as FFXVI (LiteDB tip in `AGENTS.md`).
- Flatpak Steam: `find_steam_dir` and `STEAM_CMD` in `playnite-on-linux.sh`; needs a PC with Flatpak Steam.

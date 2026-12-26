# HANDOFF.md

## Completed (2026-12-25)
- Playnite's own updater ran and undid the view button patch. `fix` now installs a launcher (`start-playnite.sh` in the prefix, function `install_launcher`) that reapplies it at every start; the menu entry and `run` use it.
- Tested in a copy of the prefix with the original theme file put back; `fix` was then run on the real install.
- Files: `playnite-on-linux.sh`, `README.md`, `TASKS.md`, `DECISIONS.md`.

## Current State
- `main` pushed, no uncommitted changes, no known bugs.
- Right after an update Playnite may restart itself without the launcher, so the empty squares can show until the next start from the app menu.
- Owner has not yet confirmed the view buttons in the real install.
- QUBE's description stills (add-on v1.3) not yet confirmed by the owner: restart Playnite and download QUBE's metadata again.
- Tested only on Fedora 45, Wine 11.23 Staging, AMD GPU. Not tested: script add-ons in the interface, Flatpak Steam (not installed on this PC).
- Game icons are 32x32 (what native Steam caches); larger `.ico` files would need `appinfo.vdf` parsing.
- Backup `~/Games/playnite-backup-before-powershell` (3 GB) must not be deleted without asking the owner.

## Next Step
- Owner confirms the view buttons and QUBE's description stills.
- If the owner imports the full Steam library, remap the rest of the Windows add-on history (113 GameActivity games, 580 Playtime Insights sessions) the same way as FFXVI (LiteDB tip in `AGENTS.md`).
- Flatpak Steam support: `find_steam_dir` and `STEAM_CMD` in `playnite-on-linux.sh`; needs a PC with Flatpak Steam.

# HANDOFF.md

## Completed (2026-12-31, launcher)
- The launcher copies the Steam library list at every start. Tested in a copy of the prefix with a stand-in `wine`, so Playnite itself wasn't started.
- Added the `repair` command and the "Repair Playnite" menu action, and hid "New Window". Tested in a copy of the prefix; not yet clicked in the real dock.
- The owner's real install has neither yet: close Playnite and run `./playnite-on-linux.sh fix`.

## Completed (2026-12-31)
- `fix` and the launcher patch `libcef.dll` to save memory (see `DECISIONS.md`). Tested in a copy of the prefix, including a web page in the embedded browser; a store sign-in was not tested.
- The owner's real prefix is patched. What is left is mostly .NET libraries; patching those was judged not worth the risk (not tried).

## Completed (2026-12-26)
- FFXIV had no Ludusavi backup: XIVLauncher keeps its settings in `~/.xlcore`, where Ludusavi doesn't look. Added a custom game to the native Ludusavi's own config (outside this repo), named exactly like Ludusavi's entry so the add-on finds it.
- Backup made with the add-on's own command and compared with the originals; restore only previewed. The script is unchanged.
- Files: `README.md`, `TASKS.md`, `HANDOFF.md`.

## Current State
- No uncommitted changes, no known bugs.
- Owner has not yet confirmed: the FFXIV backup from Playnite's menu, the view buttons in the real install, and QUBE's description stills (add-on v1.3; restart Playnite and download QUBE's metadata again).
- Right after an update Playnite may restart itself without the launcher, so the empty squares can show until the next start from the app menu.
- Tested only on Fedora 45, Wine 11.23 Staging, AMD GPU. Not tested: script add-ons in the interface, Flatpak Steam (not installed on this PC).
- Game icons are 32x32 (what native Steam caches); larger `.ico` files would need `appinfo.vdf` parsing.
- Backup `~/Games/playnite-backup-before-powershell` (3 GB) must not be deleted without asking the owner.

## Next Step
- Owner confirms the three points above.
- If the owner imports the full Steam library, remap the rest of the Windows add-on history (113 GameActivity games, 580 Playtime Insights sessions) the same way as FFXVI (LiteDB tip in `AGENTS.md`).
- Flatpak Steam support: `find_steam_dir` and `STEAM_CMD` in `playnite-on-linux.sh`; needs a PC with Flatpak Steam.

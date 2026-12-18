# HANDOFF.md

## Completed (2026-12-18)
- AVIF description images (Steam now serves store images as AVIF; FFXVI showed broken images): the Native Steam helper downloads them, `avif2png.exe` (shell script) converts them with avifdec/heif-convert/vips/ffmpeg/magick, and the description points at the PNG. Tested in a reflink copy: 13 images converted, descriptions rewritten. Owner confirmed the images show in FFXVI's description.
- Headless screenshots work with `gamescopectl screenshot <path>` from inside the gamescope session.
- Ludusavi bridge (`install_ludusavi`, `fix_ludusavi_setting`): `C:\windows\ludusavi.exe` (C#, compiled by `fix`) runs the native Ludusavi through `C:\Ludusavi\run.exe`. Tested in a reflink copy: version check, `api`, `backups`, exit codes, quoting, Unicode, `C:\` path translation; the add-on's log shows valid JSON.
- Not yet applied to `~/Games/playnite`: the owner must close Playnite and run `fix`.

## Completed (2026-12-17)
- Full fresh `install` tested in a headless test prefix, including the installer download (exit code 0).
- Native Steam helper add-on (`install_steam_art`, C# compiled by `fix`, in Playnite's `Extensions/NativeSteamArt`):
  - Fills missing Steam icons, covers and backgrounds from native Steam's `appcache/librarycache`. Cause: Playnite's Steam add-on uses SteamKit2 1.8.3 over TCP, which Steam's servers no longer accept.
  - Moves Steam tools (folders with `toolmanifest.vdf`) to Playnite's import exclusions, once each.
- `fix_mono_font`: sets Playnite's monospace font to Courier New (no Consolas in Wine), only while Playnite is closed.
- App menu icon: Playnite's `applogo.png`, referenced by full path (a stale icon cache hid it by name).
- Fixed the Wine user folder lookup, which could pick `users/Default`.
- Removed 10 leftover `wine-extension-*.desktop` and 4 MIME files from the first install (owner approved).
- All applied to `~/Games/playnite` and confirmed by the owner: taskbar and dash icon, game images, tools gone, font set.
- Files: `playnite-on-linux.sh`, `README.md`, `AGENTS.md`, `DECISIONS.md`, `TASKS.md`.

## Current State
- `main` pushed, no uncommitted changes, no known bugs.
- Tested only on Fedora 45, Wine 11.23 Staging, AMD GPU.
- Not tested: Playnite's own updater under Wine, script add-ons in the interface, Flatpak Steam (not installed on this PC).
- Game icons are 32x32 (what native Steam caches); larger `.ico` files in `Steam/steam/games` would need `appinfo.vdf` parsing.
- Backup `~/Games/playnite-backup-before-powershell` (3 GB) must not be deleted without asking the owner.

## Next Step
- Collect reports from other setups (`TASKS.md`).
- Flatpak Steam support (`find_steam_dir` and `STEAM_CMD` in `playnite-on-linux.sh`) needs a PC with Flatpak Steam to test on.

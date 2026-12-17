# HANDOFF.md

## Completed (2026-12-17)
- PowerShell stand-in (`install_powershell_stub`): Play no longer shows "Failed to initialize PowerShell script runtime".
- Game tracker (`install_tracker`, writes `C:\Steam\track-game.sh` and `tracker.exe`): Playnite sees native games start and stop and saves playtime. Steam's `Install=1` setup steps are ignored.
- Both applied to the daily-use prefix `~/Games/playnite`. Owner confirmed with Beneath a Steel Sky and FINAL FANTASY XI (with its launcher).
- README: new section on updating Playnite and add-ons.
- Files: `playnite-on-linux.sh`, `README.md`, `AGENTS.md`, `DECISIONS.md`, `TASKS.md`.

- Steam images add-on (`install_steam_art`, in Playnite's `Extensions/NativeSteamArt`): fills missing Steam icons, covers and backgrounds from native Steam's `appcache/librarycache`. Cause: Playnite's Steam add-on uses SteamKit2 1.8.3 over TCP, which Steam no longer accepts.
- App menu icon: Playnite's `applogo.png` copied to `~/.local/share/icons/hicolor/256x256/apps/playnite.png`, referenced by full path (a stale `icon-theme.cache` there hid it by name, and the taskbar icon vanished). Owner confirmed the taskbar icon.
- Fixed the Wine user folder lookup (it could pick `users/Default`).
- Tested on a reflink copy of the daily prefix (11 games got images), then applied to `~/Games/playnite` with `fix`. Owner has not looked at it yet; Playnite must be restarted to load the add-on.

- Native Steam helper 1.1: also moves Steam tools (folders with `toolmanifest.vdf`) to Playnite's import exclusions; tested on a prefix copy, 7 tools excluded. `fix_mono_font` sets `MonospaceFontFamilyName` to Courier New, only while Playnite is closed. On the daily prefix the font is not set yet: Playnite was running. Owner must close Playnite and run `fix` again.

## Current State
- `main` pushed, no uncommitted changes, no known bugs.
- Tested only on Fedora 45, Wine 11.23 Staging, AMD GPU.
- A full new `install` was tested on 2026-12-17 in a headless test prefix, including the script's own download of the installer: .NET 4.8, Playnite, fonts, icons, bridge, tracker and stand-in all set up, exit code 0.
- Not tested: Playnite's own updater under Wine, script add-ons in the interface, Flatpak Steam (not installed on this PC).
- Backup `~/Games/playnite-backup-before-powershell` (3 GB, from before this session's changes) must not be deleted without asking the owner.

## Next Step
- Collect reports from other setups, see `TASKS.md`.
- Flatpak Steam support needs a PC with Flatpak Steam to test on.

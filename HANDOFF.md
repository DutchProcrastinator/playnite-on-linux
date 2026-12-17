# HANDOFF.md

## Completed (2026-12-17)
- `playnite-on-linux.sh` with `install`, `sync-steam`, `fix` and `run`, plus README and project notes.
- Watchdog for the .NET 4.8 setup hang. Tested by freezing a worker: setup recovered after 60 seconds.
- Full `install` tested in an empty prefix with the real Playnite 10.67 installer (5.5 minutes). `fix` tested on a copy of a working prefix; icons and window buttons confirmed by screenshot.
- PowerShell stand-in (`install_powershell_stub`). On a prefix copy, the PowerShell-related methods in `Playnite.dll` all resolve, and Play calls Steam with no error (without it, the error appears).
- Game tracker (`install_tracker`, `C:\Steam\track-game.sh`). Tested with a fake game in both a home and a `/mnt` library: Playnite logged start and stop and saved the playtime.

## Current State
- Public repo, `main` pushed, no uncommitted changes.
- Tested only on Fedora 45, Wine 11.23 Staging, AMD GPU.
- Not tested: the script's own download of the Playnite installer (a local copy was used), and clicking through the first-run wizard or starting a game from a prefix made by `install`.
- Not tested: the stand-in in a full new `install` (it runs through `fix`, which was tested), and script extensions in the interface.
- The original daily-use prefix `~/Games/playnite` was set up by hand. Its backup `~/Games/playnite-backup-before-powershell` (3 GB) must not be deleted without asking the owner.

## Next Step
- The daily-use prefix has the PowerShell stand-in and the game tracker since 2026-12-17. Play works there. The owner still has to confirm with a real game that "Launching" clears and playtime is saved.
- Collect reports from other setups, see `TASKS.md`.

Files: `playnite-on-linux.sh`, `README.md`.

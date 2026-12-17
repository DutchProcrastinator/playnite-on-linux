# HANDOFF.md

## Completed (2026-12-17)
- `playnite-on-linux.sh` with `install`, `sync-steam`, `fix` and `run`, plus README and project notes.
- Watchdog for the .NET 4.8 setup hang. Tested by freezing a worker: setup recovered after 60 seconds.
- Full `install` tested in an empty prefix with the real Playnite 10.67 installer (5.5 minutes). `fix` tested on a copy of a working prefix; icons and window buttons confirmed by screenshot.

## Current State
- Public repo, `main` pushed, no uncommitted changes.
- Tested only on Fedora 45, Wine 11.23 Staging, AMD GPU.
- Not tested: the script's own download of the Playnite installer (a local copy was used), and clicking through the first-run wizard or starting a game from a prefix made by `install`.
- Known bug: PowerShell error on the first Play after each Playnite start. Harmless.
- The original daily-use prefix `~/Games/playnite` was set up by hand. Its backup `~/Games/playnite-backup-before-powershell` (3 GB) must not be deleted without asking the owner.

## Next Step
Waiting for the owner's go-ahead: try a stand-in `System.Management.Automation.dll` on a copy of a prefix. Untested idea:
- Playnite (`source/Playnite/Scripting/PowerShell/PowerShell.cs`) needs registry value `HKLM\SOFTWARE\Microsoft\PowerShell\3` `Install` = 1 (32-bit view) and assembly version 3.0.0.0, token `31bf3856ad364e35`.
- Build it with the prefix's own `Microsoft.NET/Framework/v4.0.30319/csc.exe`. Classes do nothing, so Playnite scripts still won't work.
- Skip the real PowerShell 5.1: see `DECISIONS.md`.

Files: `playnite-on-linux.sh`, `README.md`.

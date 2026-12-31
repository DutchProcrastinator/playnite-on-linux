# AGENTS.md

`playnite-on-linux`: one Bash script that sets up Playnite under Wine and launches games through native Linux Steam.

## Cold start
Read `HANDOFF.md`, `TASKS.md` and `DECISIONS.md` before exploring or editing.

## Rules
- Everything lives in `playnite-on-linux.sh`. Bash, `set -euo pipefail`, quote all paths.
- `fix` and `sync-steam` must stay safe to run repeatedly.
- `install` must never touch an existing prefix.
- Windows helpers (PowerShell stand-in, game tracker, native Steam helper add-on) are C# source in the script, compiled in the prefix with its own .NET `csc.exe` by `fix`.
- Never commit third-party files (Playnite, fonts, Microsoft or Wine binaries).
- Never commit personal paths, Steam library files or Playnite data.
- When changing the Playnite version, update the version, URL and SHA256 together, and check that the `TopPanel.xaml` replacements still match.
- Keep this file under 60 lines.

## Verify
- `bash -n playnite-on-linux.sh` (and `shellcheck` if installed)
- Test against a separate prefix, never the one in daily use:
  `PLAYNITE_PREFIX=~/Games/playnite-test XDG_DATA_HOME=/tmp/pol-data ./playnite-on-linux.sh fix`
- To test against a real library, use a reflink copy (btrfs): `cp -a --reflink=always ~/Games/playnite ~/Games/playnite-test`. Delete it afterwards.
- To keep windows off the desktop, run it inside `gamescope --backend headless --` with `WAYLAND_DISPLAY` unset.
- To see the headless window, run `gamescopectl screenshot /tmp/shot.png` from a script inside that gamescope session (X root captures are black).
- To test Play without starting a real game: run `fix` with `STEAM_CMD` set to a script that logs its arguments, then start Playnite with `--start <game id>`. To fake a running game, let that script start a process with `SteamLaunch AppId=<id> -- ` in its command line.
- To test the menu action, run `repair-playnite.sh` in the test prefix with a stand-in `notify-send` in `PATH`. It uses the script copy that `fix` put in the prefix, so run `fix` after editing.
- To test the .NET watchdog, freeze a worker during `install`: `kill -STOP` on a process matching `NGen Worker Process` in the test prefix.
- To read a Playnite library (`games.db`, collection `Game`), copy it and compile a small C# reader in the prefix against `AppData/Local/Playnite/LiteDB.dll` with `csc /r:LiteDB.dll`.
- Don't judge the Playnite installer by its exit code under Wine; check that `Playnite.DesktopApp.exe` exists.
- Don't edit the script while a test is running it: Bash reads it as it goes.

## Wrap-up
Keep `README.md`, `TASKS.md`, `DECISIONS.md` and `HANDOFF.md` current. Make small commits after verified changes and push to `main`.

# DECISIONS.md — Architecture Decision Log

- [2026-12-17] One Bash script, no dependencies beyond Wine and winetricks — easy to read and run on any distro.
- [2026-12-17] Games start through native Steam via a shell script at `C:\Steam\steam.exe` — keeps Proton, and no second Steam in the prefix.
- [2026-12-17] Steam library folders are copied with `Z:` paths, not linked — native Steam's own file uses Linux paths that Playnite can't read. Cost: run `sync-steam` after adding a folder.
- [2026-12-17] Software rendering is always on — the first run without it crashed in the setup wizard.
- [2026-12-17] A watchdog ends .NET "NGen Worker" processes that use no CPU for 60 seconds — under Wine they sometimes hang, and .NET 4.8 setup then waits forever. Only workers of this prefix are touched.
- [2026-12-17] Playnite settings are written before its installer runs — the installer starts Playnite by itself, without software rendering.
- [2026-12-17] `winemenubuilder` is also disabled in the prefix registry — winetricks drops `WINEDLLOVERRIDES`, and Wine then adds file associations to the desktop.
- [2026-12-17] No third-party files in the repo — fonts are copied from the local Wine or Proton, the rest is downloaded from its official source.
- [2026-12-17] PowerShell 5.1 is not installed — its files in WMF 5.1 (KB3191566) are delta patches that Wine's stub `msdelta.dll` can't unpack.
- [2026-12-17] A stand-in `System.Management.Automation.dll` is compiled in the prefix with .NET's own `csc.exe` — Playnite creates a PowerShell runtime on every Play and shows an error if that fails. Running a script throws a clear error instead of silently doing nothing.
- [2026-12-17] The stand-in is "public signed" (Microsoft's public key plus the signed flag, no real signature) — Playnite asks for that key, and .NET rejects a delay-signed DLL. This avoids turning off signature checks in the registry.
- [2026-12-17] Games are tracked by a placeholder `.exe` started from the game's own folder — Playnite's Steam plugin only looks for a Windows process whose path is inside that folder. The file is deleted after 10 seconds, because Wine no longer needs it once it runs.
- [2026-12-17] A running game is detected by Steam's `reaper SteamLaunch AppId=<id>` process — it exists for native and Proton games alike and ends with the game.
- [2026-12-17] Steam game images come from native Steam's `appcache/librarycache`, via a small Playnite add-on compiled by `fix` — Playnite's Steam add-on uses SteamKit2 1.8.3, which only speaks the old TCP protocol; Steam's server list now has only WebSocket servers and TCP connections are closed at once (also from native Linux). The add-on only fills empty fields, so it never overwrites images the user chose.
- [2026-12-17] Steam tools are recognised by `toolmanifest.vdf` in their install folder and moved to Playnite's import exclusions, not hidden — Playnite's own list, so the player can undo it. Each tool is excluded only once (`excluded-tools.txt` in the add-on's data folder), so undoing it sticks.
- [2026-12-17] The monospace font is changed in `config.json`, not by a Wine font replacement — WPF lists fonts from the Fonts folder and ignores Wine's replacements. Only while Playnite is closed, because Playnite writes its settings on exit.
- [2026-12-17] The Wine user folder is found by `$USER` first, skipping `Public` and `Default` — taking the last match picked `Default` in some prefixes.

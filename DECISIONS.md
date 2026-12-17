# DECISIONS.md — Architecture Decision Log

- [2026-12-17] One Bash script, no dependencies beyond Wine and winetricks — easy to read and run on any distro.
- [2026-12-17] Games start through native Steam via a shell script at `C:\Steam\steam.exe` — keeps Proton, and no second Steam in the prefix.
- [2026-12-17] Steam library folders are copied with `Z:` paths, not linked — native Steam's own file uses Linux paths that Playnite can't read. Cost: run `sync-steam` after adding a folder.
- [2026-12-17] Software rendering is always on — the first run without it crashed in the setup wizard.
- [2026-12-17] A watchdog ends .NET "NGen Worker" processes that use no CPU for 60 seconds — under Wine they sometimes hang, and .NET 4.8 setup then waits forever. Only workers of this prefix are touched.
- [2026-12-17] Playnite settings are written before its installer runs — the installer starts Playnite by itself, without software rendering.
- [2026-12-17] `winemenubuilder` is also disabled in the prefix registry — winetricks drops `WINEDLLOVERRIDES`, and Wine then adds file associations to the desktop.
- [2026-12-17] No third-party files in the repo — fonts are copied from the local Wine or Proton, the rest is downloaded from its official source.
- [2026-12-17] PowerShell 5.1 is not installed — its files in WMF 5.1 (KB3191566) are delta patches that Wine's stub `msdelta.dll` can't unpack. The error appears once per Playnite session and does not block games.

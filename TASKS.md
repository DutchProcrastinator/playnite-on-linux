# TASKS.md — Project State & Continuity Tracker

## Current Focus
- First public version: install, fix, sync-steam and run.

## Immediate Next Steps
1. Collect reports from other distros, GPUs and Wine versions.
2. Consider support for Flatpak Steam (needs a PC with Flatpak Steam to test).

## Active Bugs / Blockers
- None known.

## Recently Completed
- [2026-12-31] "Repair Playnite" in the menu entry's right-click menu; "New Window" hidden. Tested in a copy of the prefix in a headless display.
- [2026-12-31] The launcher copies the Steam library list at every start. Tested in a copy of the prefix with a stand-in `wine`.
- [2026-12-31] Memory use with the embedded browser cut from 1.9 GB to 0.7 GB (2.7 to 1.1 GB with a web page open) by patching `libcef.dll`. Tested in a copy of the prefix.
- [2026-12-26] FFXIV through XIVLauncher backs up with a Ludusavi custom game (settings on the PC, not in this repo). Tested with the add-on's own command, not from Playnite's menu.
- [2026-12-25] View buttons stay fixed after a Playnite update: a launcher in the prefix reapplies the icon patch at every start. Tested in a copy of the prefix.
- [2026-12-24] `steam://` Link actions work: `fix` registers the link type in the prefix. Tested in a copy of the prefix, and with a real non-Steam shortcut.
- [2026-12-18] Owner tested the HowLongToBeat, GameActivity and Playtime Insights add-ons: they install and work.
- [2026-12-18] Restored FFXVI add-on history (GameActivity, Playtime Insights) from the Windows backup.
- [2026-12-18] Animated description clips (Q.U.B.E. 10th Anniversary showed black images) shown as a still frame.
- [2026-12-18] AVIF images in Steam descriptions converted to PNG (FFXVI showed broken images).
- [2026-12-18] Ludusavi add-on works with the native Linux Ludusavi.
- [2026-12-17] Steam tools moved to Playnite's import exclusions; monospace font set to Courier New.
- [2026-12-17] Steam game icons, covers and backgrounds from native Steam; Playnite's logo as the app menu icon.
- [2026-12-17] Tested a full fresh `install`, including the installer download.
- [2026-12-17] Playnite now sees native games start and stop, and tracks playtime.
- [2026-12-17] Removed the PowerShell error with a stand-in DLL.
- [2026-12-17] Initialized project and repository.
- [2026-12-17] Worked around the .NET 4.8 setup hang.

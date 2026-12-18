# HANDOFF.md

## Completed (2026-12-18)
- Owner tested the HowLongToBeat, GameActivity and Playtime Insights add-ons from Playnite's add-on browser: they install and work. Listed in `README.md`.
- Restored GameActivity and Playtime Insights data for FINAL FANTASY XVI (23 / 24 sessions, 25.7 h) from the owner's Windows backup (`~/Downloads/PlayniteBackup-2026-12-06-01-14-08.zip`) into `~/Games/playnite`. Game, source and platform IDs remapped by Steam app ID (Linux library was imported fresh; only 9 games). FFXI had no sessions; other games skipped at the owner's request. Data files only, no script change. Checked with a headless start: GameActivity loaded it and deleted nothing.
- Animated description clips: Steam shows them as `<video>` with a `.poster.avif` first frame, often black (Q.U.B.E. 10th Anniversary). Add-on v1.3 downloads the `.mp4` instead and `avif2png.exe` takes a typical frame with ffmpeg. Tested on a reflink copy (3 clips + 1 plain AVIF converted). Applied to `~/Games/playnite`; not yet confirmed by the owner, who must restart Playnite and download QUBE's metadata again (old black PNGs stay until then).
- AVIF description images: Steam now serves store-description images only as AVIF (or video), which Wine can't decode, so FFXVI showed broken images. The Native Steam helper add-on (v1.2) downloads them, `Extensions/NativeSteamArt/avif2png.exe` (a shell script written by `fix`) converts them with avifdec/heif-convert/vips/ffmpeg/magick, and the description points at the PNG in the add-on's data folder. Re-applied on startup, library update and metadata download. Applied to `~/Games/playnite` and confirmed by the owner.
- Ludusavi bridge (`C:\windows\ludusavi.exe` → native Ludusavi): applied and confirmed working by the owner.
- Found that `gamescopectl screenshot` captures the headless gamescope session (added to `AGENTS.md`).
- Files: `playnite-on-linux.sh`, `README.md`, `AGENTS.md`, `DECISIONS.md`, `TASKS.md`, `HANDOFF.md`.

## Current State
- `main` pushed, no uncommitted changes, no known bugs.
- Tested only on Fedora 45, Wine 11.23 Staging, AMD GPU.
- Not tested: Playnite's own updater under Wine, script add-ons in the interface, Flatpak Steam (not installed on this PC).
- Game icons are 32x32 (what native Steam caches); larger `.ico` files would need `appinfo.vdf` parsing.
- Converted description images stay in the add-on's `images` folder; nothing removes PNGs of deleted games (small, harmless).
- Backup `~/Games/playnite-backup-before-powershell` (3 GB) must not be deleted without asking the owner.

## Next Step
- If the owner imports the full Steam library later, the rest of the Windows add-on history (113 GameActivity games, 580 Playtime Insights sessions) can be remapped the same way (see the LiteDB tip in `AGENTS.md`).
- Owner confirms QUBE's description stills after re-downloading its metadata.
- Collect reports from other setups (`TASKS.md`).
- Flatpak Steam support: `find_steam_dir` and `STEAM_CMD` in `playnite-on-linux.sh`; needs a PC with Flatpak Steam to test on.

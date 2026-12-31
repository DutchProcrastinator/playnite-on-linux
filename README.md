# playnite-on-linux

Run [Playnite](https://playnite.link) on Linux under Wine, and launch your Steam games through **native Linux Steam**.

A single script creates a Wine prefix, installs Playnite 10.67 and applies the fixes needed to make it usable. This is an unofficial project: Playnite does not support Linux, so please don't report Wine problems to its developers.

## What works

- The Playnite desktop app, with working icons and window buttons
- Importing installed Steam games from all your Steam library folders
- Pressing Play, which starts the game in native Steam (so Proton works as usual)
- Playtime tracking for games started from Playnite
- Game icons, covers and backgrounds for Steam games, taken from native Steam
- Images in Steam store descriptions (converted from AVIF, which Wine can't show; animated clips become a still frame)
- Playnite's own icon in the app menu
- The [Ludusavi](https://github.com/mtkennerly/ludusavi) add-on, using your native Linux Ludusavi

## Requirements

- 64-bit Wine with 32-bit support, and `winetricks`
- Native Steam (not Flatpak), started at least once
- Any Proton version installed in Steam, or Wine's own `marlett.ttf` and `symbol.ttf`
- About 3 GB of disk space
- Optional: `ffmpeg`, `avifdec` (libavif) or `heif-convert` (libheif), for images in game descriptions (`ffmpeg` is needed for stills of animated clips)

Developed on Fedora 45 with Wine 11.23 Staging, GNOME Wayland and an AMD GPU. Other setups are untested.

## Install

```bash
git clone https://github.com/DutchProcrastinator/playnite-on-linux.git
cd playnite-on-linux
./playnite-on-linux.sh install
```

This downloads Playnite from its official GitHub release and checks the checksum. Winetricks downloads the Microsoft core fonts and .NET Framework 4.8 from their own sources; by installing them you accept Microsoft's licence terms. Installing .NET takes a few minutes and can look stuck. Leave it running, and don't close any setup windows: if a .NET helper process hangs, the script ends it and setup continues.

Already have the Playnite installer? Use `./playnite-on-linux.sh install path/to/Playnite.exe`.

Then start Playnite from the app menu. In the first-run wizard, enable the Steam library and import installed games.

## Commands

| Command | What it does |
| --- | --- |
| `install [file]` | Create the prefix and install Playnite |
| `sync-steam` | Update the Steam library folders. The launcher does this at every start, so it's only needed while Playnite is open |
| `fix` | Reapply all fixes. Run it after a Playnite update |
| `repair` | Close Playnite, run `fix` and start it again |
| `run` | Start Playnite |

You can also right-click Playnite in the app menu or dock and choose **Repair Playnite**. It doesn't need this folder: `fix` keeps a copy of the script in the prefix. It won't run while a game is running.

Settings are environment variables: `PLAYNITE_PREFIX` (default `~/Games/playnite`), `STEAM_DIR`, `STEAM_CMD` and `LUDUSAVI_CMD` (default `ludusavi` from `PATH` or `~/.local/bin`). Use the same values each time.

## What the script fixes

| Problem under Wine | Fix |
| --- | --- |
| .NET 4.8 setup hangs forever | Ends a precompile helper (`NGen Worker Process`) after 60 seconds without any CPU use, so setup can continue |
| Crash in the first-run wizard | Software rendering (`--forcesoftrender` and `DisableHwAcceleration`) |
| The embedded browser uses about 1.3 GB or more of extra memory: every browser process holds its own copy of `libcef.dll` | Re-aligns the file and moves it to a fixed address, so Wine maps it from disk and the processes share it. The original stays next to it as `libcef.dll.orig` (about 250 MB). The launcher does this again after a Playnite update |
| Window buttons show as `0 1 r` | Installs Wine's Marlett and Symbol fonts in the prefix |
| Three view buttons are empty squares | Uses Playnite's own icon font in the default theme. A Playnite update undoes this, so the launcher (`start-playnite.sh` in the prefix, used by the menu entry and `run`) checks it at every start |
| A stray extra window for the tray icon | Turns the tray icon off |
| "Failed to initialize PowerShell script runtime" on the first Play | Builds a small stand-in for the PowerShell library, so Playnite can start games without it |
| Playnite can't find or start Steam | Puts a small shell script at `C:\Steam\steam.exe` that passes `steam://` links to native Steam |
| Play actions of type Link with a `steam://` address do nothing ("Failed to open URL" in the log) | Registers `steam://` links in the prefix, so they go to that script. Useful for non-Steam shortcuts: `steam://rungameid/<ID>` |
| Steam games have no icon (Playnite's Steam add-on uses an old Steam protocol that Steam's servers no longer accept) | Adds a small add-on, "Native Steam helper", that fills in missing icons, covers and backgrounds from native Steam's own cache |
| Images in game descriptions are broken (Steam now serves them as AVIF, which Wine can't decode) | The same add-on downloads them, converts them to PNG with a native Linux tool (`avifdec`, `heif-convert`, `vips`, `ffmpeg` or ImageMagick, whichever works) and points the description at the PNG. Animated clips, whose AVIF poster is often a black first frame, become a typical frame of the clip (needs `ffmpeg`). Run `fix` again after installing one of these |
| Proton and Steam Linux Runtime show up as games | The same add-on moves Steam's tools to Playnite's import exclusions, once. To get one back, remove it from the exclusions in Playnite's library manager |
| "Cannot set monospace font Consolas" in the log | Sets Playnite's monospace font to Courier New. `fix` only changes this while Playnite is closed |
| The Ludusavi add-on says Ludusavi is not installed | Puts a small `C:\windows\ludusavi.exe` in the prefix that runs your native Ludusavi, so the add-on's default path `ludusavi` works. A Linux path in the add-on's settings is changed back to `ludusavi` (only while Playnite is closed). Run `fix` again after installing Ludusavi |
| Playnite keeps showing "Launching" and records no playtime | Watches for the game on the Linux side, and runs a small placeholder in Wine while it runs. The placeholder file (`playnite-tracker.exe`) is in the game folder for about 10 seconds |

## Updating this script

Run `git pull`, then `./playnite-on-linux.sh fix` with Playnite closed. This also replaces the launcher and the copy that **Repair Playnite** uses.

## Updating Playnite and add-ons

Make a backup of the prefix first: `cp -a --reflink=auto ~/Games/playnite ~/Games/playnite-backup`. After every Playnite update, run `./playnite-on-linux.sh fix`. Playnite's own updater works under Wine. If the view buttons are empty squares right after an update, restart Playnite from the app menu.

- Normal (C#) add-ons should work. Tested: HowLongToBeat, GameActivity, Playtime Insights, Ludusavi. PowerShell script add-ons give an error.
- Other themes may show empty squares for some icons.
- Keep the built-in Steam library add-on: playtime tracking depends on it.
- Add-ons for other stores start Windows games inside this Wine prefix, not through Proton. Untested.

## Known limits

- **Playnite scripts don't work.** PowerShell 5.1 can't be installed under Wine, so scripts and script extensions give an error.
- Only installed Steam games have been tested. Signing in to Steam inside Playnite, and other stores, are untested.
- If you cancel the launch in Steam, Playnite keeps showing "Launching" until you cancel it there too.
- Playtime is not tracked for non-Steam shortcuts and mods, or if the game folder is read-only.
- Other themes may still show empty squares.
- Ludusavi shows Linux paths, so the add-on's "open backup folder" doesn't work. Ludusavi's own Steam and Proton detection finds the saves; its Flatpak version is not supported. Games that keep their files elsewhere need a custom game in Ludusavi with the exact name Ludusavi uses; for FFXIV through XIVLauncher that is `Final Fantasy XIV: A Realm Reborn`, with files from `~/.xlcore`.
- Game icons are 32×32 pixels, the size native Steam keeps. Games that native Steam has never shown have no images until it does.

## Uninstall

Delete the prefix (`~/Games/playnite`), `~/.local/share/applications/playnite.desktop` and `~/.local/share/icons/hicolor/256x256/apps/playnite.png`. The prefix also holds your Playnite library and settings.

## Contributing

Reports from other distros and GPUs are welcome. Project notes are in [AGENTS.md](AGENTS.md), [TASKS.md](TASKS.md), [DECISIONS.md](DECISIONS.md) and [HANDOFF.md](HANDOFF.md).

## License

GPL-3.0-or-later, see [LICENSE](LICENSE). Playnite, Wine, Steam and the Microsoft components are separate projects with their own licences, and none of them are included here.

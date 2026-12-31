#!/usr/bin/env bash
# playnite-on-linux - set up Playnite under Wine, launching games through native Steam.
# Copyright (C) 2026 DutchProcrastinator
# SPDX-License-Identifier: GPL-3.0-or-later
set -euo pipefail

PLAYNITE_VERSION=10.67
PLAYNITE_URL=https://github.com/JosefNemec/Playnite/releases/download/10.67/Playnite1067.exe
PLAYNITE_SHA256=1d48626e8912c8dd8e63c7bacb4a8b5843311b1999a7fdab18b92750d1137289

PREFIX=${PLAYNITE_PREFIX:-$HOME/Games/playnite}
STEAM_CMD=${STEAM_CMD:-$(command -v steam || true)}
STEAM_DIR=${STEAM_DIR:-}
LUDUSAVI_CMD=${LUDUSAVI_CMD:-$(command -v ludusavi || { [[ -x $HOME/.local/bin/ludusavi ]] && echo "$HOME/.local/bin/ludusavi"; } || true)}
DATA_HOME=${XDG_DATA_HOME:-$HOME/.local/share}
CACHE_DIR=${XDG_CACHE_HOME:-$HOME/.cache}/playnite-on-linux

export WINEPREFIX=$PREFIX WINEARCH=win64
export WINEDEBUG=${WINEDEBUG:--all}
# Stop Wine from adding its own menu entries and file associations.
export WINEDLLOVERRIDES="winemenubuilder.exe=d"

say() { printf '\n==> %s\n' "$*"; }
warn() { printf 'Warning: %s\n' "$*" >&2; }
die() { printf 'Error: %s\n' "$*" >&2; exit 1; }

usage() {
    cat <<EOF
Usage: ${0##*/} COMMAND

  install [INSTALLER.exe]  Create the Wine prefix and install Playnite $PLAYNITE_VERSION.
                           Downloads the official installer if no file is given.
  sync-steam               Copy the list of Steam library folders into the prefix.
                           Starting Playnite does this too.
  fix                      Reapply the fonts, icons, Steam bridge, game tracker,
                           native Steam helper, Ludusavi bridge, monospace font,
                           PowerShell stand-in, memory patch and menu entry.
                           Run this after a Playnite update.
  repair                   Close Playnite, run 'fix' and start it again. This is the
                           menu entry's "Repair Playnite" action.
  run                      Start Playnite.

Environment:
  PLAYNITE_PREFIX  Wine prefix           (default: ~/Games/playnite)
  STEAM_DIR        native Steam folder   (default: detected)
  STEAM_CMD        native Steam command  (default: steam from PATH)
  LUDUSAVI_CMD     native Ludusavi       (default: ludusavi from PATH or ~/.local/bin)
EOF
}

need() {
    local c
    for c in "$@"; do command -v "$c" >/dev/null || die "'$c' is not installed."; done
}

playnite_dir() {
    local exe
    for exe in "$PREFIX"/drive_c/users/*/AppData/Local/Playnite/Playnite.DesktopApp.exe; do
        [[ -f $exe ]] && { dirname "$exe"; return; }
    done
    die "Playnite not found in $PREFIX. Run '${0##*/} install' first."
}

find_steam_dir() {
    local d
    for d in "$STEAM_DIR" "$HOME/.local/share/Steam" "$HOME/.steam/steam"; do
        [[ -n $d && -f $d/steamapps/libraryfolders.vdf ]] && { printf '%s\n' "$d"; return; }
    done
    return 1
}

# Wine's Marlett draws the window buttons. Without it they show as "0 1 r".
install_fonts() {
    say "Installing the Marlett and Symbol fonts"
    local steam name src dest=$PREFIX/drive_c/windows/Fonts
    local -a roots=(/usr/share/wine /usr/share/fonts /usr/local/share/wine /opt)
    steam=$(find_steam_dir) && roots+=("$steam/steamapps/common" "$steam/compatibilitytools.d")
    mkdir -p "$dest"
    for name in marlett symbol; do
        src=$(find "${roots[@]}" -name "$name.ttf" -path '*wine*' -print -quit 2>/dev/null || true)
        if [[ -z $src ]]; then
            warn "$name.ttf not found. Install any Proton version in Steam, then run '${0##*/} fix'."
            continue
        fi
        cp -f "$src" "$dest/$name.ttf"
        wine reg add 'HKLM\Software\Microsoft\Windows NT\CurrentVersion\Fonts' \
            /v "${name^} (TrueType)" /d "$name.ttf" /f >/dev/null
    done
}

# The default theme takes three icons from Segoe UI Symbol, which Wine lacks.
# Use Playnite's own bundled icon font for them instead.
ICO_FONT='FontFamily="{DynamicResource FontIcoFont}"' SEG_FONT='FontFamily="Segoe UI Symbol"'
ICON_SED=(
    -e "s/&#xE145;\" $SEG_FONT/\&#xef75;\" $ICO_FONT/"
    -e "s/&#xE138;\" $SEG_FONT/\&#xee06;\" $ICO_FONT/"
    -e "s/&#xE14C;\" $SEG_FONT/\&#xedf4;\" $ICO_FONT/"
)
fix_icons() {
    say "Fixing the view buttons"
    local xaml
    xaml=$(playnite_dir)/Themes/Desktop/Default/Views/TopPanel.xaml
    [[ -f $xaml ]] || { warn "TopPanel.xaml not found, skipping."; return; }
    if ! grep -q 'FontFamily="Segoe UI Symbol"' "$xaml"; then
        echo "Nothing to change."
        return
    fi
    cp -f "$xaml" "$xaml.orig"
    sed -i "${ICON_SED[@]}" "$xaml"
}

# The embedded browser's libcef.dll is about 250 MB. Wine can't map it from disk (its
# sections are not page-aligned) and rewrites its code when it loads it at another
# address, so every browser process holds a private copy. Re-align the file and move
# it to an address that is free, so the processes share it.
install_libcef_patch() {
    say "Reducing the embedded browser's memory use"
    local tmp dir dest=$PREFIX/drive_c/Steam
    local csc=$PREFIX/drive_c/windows/Microsoft.NET/Framework/v4.0.30319/csc.exe
    dir=$(playnite_dir)
    [[ -f $csc ]] || { warn ".NET Framework compiler not found, skipping."; return; }
    mkdir -p "$dest"
    tmp=$(mktemp -d "$PREFIX/drive_c/pol-build.XXXXXX")
    libcef_patch_source > "$tmp/patch.cs"
    (cd "$tmp" && wine "$csc" /nologo /target:exe /optimize+ /out:patch.exe patch.cs) || true
    if [[ -f $tmp/patch.exe ]]; then
        mv -f "$tmp/patch.exe" "$dest/libcef-patch.exe"
    else
        warn "Could not build the libcef patcher."
    fi
    rm -rf "$tmp"
    [[ -f $dest/libcef-patch.exe && -f $dir/libcef.dll ]] || return 0
    if playnite_running; then
        warn "Playnite is running. Close it and run '${0##*/} fix' again to patch libcef.dll."
        return
    fi
    (cd "$dir" && wine "$dest/libcef-patch.exe" libcef.dll) || warn "libcef.dll was not patched."
}

libcef_patch_source() {
    cat <<'EOF'
using System;
using System.IO;

class Patch
{
    const uint Page = 4096;
    const uint NewBase = 0x40000000;

    static uint U32(byte[] b, long at) { return BitConverter.ToUInt32(b, (int)at); }
    static ushort U16(byte[] b, long at) { return BitConverter.ToUInt16(b, (int)at); }
    static void Put(byte[] b, long at, uint v) { Array.Copy(BitConverter.GetBytes(v), 0, b, (int)at, 4); }
    static uint Round(uint v) { return (v + Page - 1) & ~(Page - 1); }

    static int count;
    static uint[] va, size, oldAt, oldSize, newAt;

    static long Offset(uint rva)
    {
        for (int i = 0; i < count; i++)
            if (rva >= va[i] && rva - va[i] < oldSize[i]) return (long)newAt[i] + (rva - va[i]);
        throw new InvalidDataException("address outside the sections");
    }

    static int Main(string[] args)
    {
        try { return Run(Path.GetFullPath(args[0])); }
        catch (Exception e) { Console.WriteLine("libcef.dll: " + e.Message); return 1; }
    }

    static int Run(string path)
    {
        byte[] src = File.ReadAllBytes(path);
        long pe = U32(src, 0x3c), opt = pe + 24, table = opt + U16(src, pe + 20);
        if (U16(src, pe + 4) != 0x14c || U16(src, opt) != 0x10b)
            throw new InvalidDataException("not a 32-bit library, left alone");
        if (U32(src, opt + 36) == Page) { Console.WriteLine("Nothing to change."); return 0; }
        if (U32(src, opt + 32) != Page || U32(src, opt + 128) != 0)
            throw new InvalidDataException("unexpected layout or signed, left alone");

        count = U16(src, pe + 6);
        va = new uint[count]; size = new uint[count]; oldAt = new uint[count];
        oldSize = new uint[count]; newAt = new uint[count];
        uint headers = U32(src, opt + 60), newHeaders = Round(headers), total = newHeaders, end = 0;
        for (int i = 0; i < count; i++)
        {
            long s = table + 40 * i;
            va[i] = U32(src, s + 12); oldSize[i] = U32(src, s + 16); oldAt[i] = U32(src, s + 20);
            size[i] = Round(oldSize[i]);
            newAt[i] = size[i] == 0 ? 0 : total;
            total += size[i];
            if (oldSize[i] != 0) end = Math.Max(end, oldAt[i] + oldSize[i]);
        }
        if (end != src.Length) throw new InvalidDataException("data after the last section, left alone");

        byte[] dst = new byte[total];
        Array.Copy(src, dst, (int)headers);
        for (int i = 0; i < count; i++)
        {
            Array.Copy(src, oldAt[i], dst, newAt[i], oldSize[i]);
            Put(dst, table + 40 * i + 16, size[i]);
            Put(dst, table + 40 * i + 20, newAt[i]);
        }
        Put(dst, opt + 36, Page);
        Put(dst, opt + 60, newHeaders);

        // The debug directory also points at places in the file.
        uint debug = U32(dst, opt + 144), debugSize = U32(dst, opt + 148);
        for (uint e = 0; debug != 0 && e + 28 <= debugSize; e += 28)
        {
            long at = Offset(debug) + e + 24;
            uint raw = U32(dst, at);
            for (int i = 0; i < count; i++)
                if (raw >= oldAt[i] && raw - oldAt[i] < oldSize[i]) { Put(dst, at, newAt[i] + raw - oldAt[i]); break; }
        }

        // Apply the relocations for the new address now, and keep Windows from moving it.
        uint delta = unchecked(NewBase - U32(dst, opt + 28));
        uint reloc = U32(dst, opt + 136), relocSize = U32(dst, opt + 140);
        if (reloc == 0) throw new InvalidDataException("no relocations, left alone");
        for (long p = Offset(reloc), stop = p + relocSize; p < stop; )
        {
            uint page = U32(dst, p), block = U32(dst, p + 4);
            if (block < 8) break;
            for (long q = p + 8; q < p + block; q += 2)
            {
                ushort entry = U16(dst, q);
                if (entry >> 12 == 0) continue;
                if (entry >> 12 != 3) throw new InvalidDataException("unknown relocation, left alone");
                long at = Offset(page + (uint)(entry & 0xfff));
                Put(dst, at, unchecked(U32(dst, at) + delta));
            }
            p += block;
        }
        Put(dst, opt + 28, NewBase);
        dst[opt + 70] &= 0xbf; // IMAGE_DLLCHARACTERISTICS_DYNAMIC_BASE

        string made = path + ".new", kept = path + ".orig";
        File.WriteAllBytes(made, dst);
        File.Delete(kept);
        File.Move(path, kept);
        try { File.Move(made, path); }
        catch (Exception) { File.Move(kept, path); throw; }
        Console.WriteLine("Patched libcef.dll, the original is libcef.dll.orig.");
        return 0;
    }
}
EOF
}

# A Playnite update puts the original theme back. The app menu starts Playnite through
# this script, which fixes the view buttons and libcef.dll again first. It doesn't need this repo.
install_launcher() {
    say "Installing the launcher"
    local dir steam vdf=
    dir=$(playnite_dir)
    steam=$(find_steam_dir) && vdf=$steam/steamapps/libraryfolders.vdf
    cat > "$PREFIX/start-playnite.sh" <<EOF
#!/usr/bin/env bash
# Starts Playnite. Made by playnite-on-linux; 'fix' overwrites it.
export WINEPREFIX=$(printf '%q' "$PREFIX") WINEDEBUG=\${WINEDEBUG:--all} WINEDLLOVERRIDES=winemenubuilder.exe=d
dir=$(printf '%q' "$dir")
xaml=\$dir/Themes/Desktop/Default/Views/TopPanel.xaml
if grep -qs 'FontFamily="Segoe UI Symbol"' "\$xaml"; then
    sed -i$(printf ' %q' "${ICON_SED[@]}") "\$xaml"
fi
# A file alignment of 512 means an update restored the original libcef.dll.
patch=$(printf '%q' "$PREFIX/drive_c/Steam/libcef-patch.exe")
if [[ -f \$patch && -f \$dir/libcef.dll ]]; then
    pe=\$(od -An -tu4 -j60 -N4 "\$dir/libcef.dll" | tr -d ' ')
    if [[ \$(od -An -tu4 -j\$((pe + 60)) -N4 "\$dir/libcef.dll" | tr -d ' ') == 512 ]]; then
        (cd "\$dir" && wine "\$patch" libcef.dll) || true
    fi
fi
# Pick up Steam library folders added since the last start.
vdf=$(printf '%q' "$vdf")
if [[ -f \$vdf ]]; then
    for d in steamapps config; do
        sed -E $(printf '%q' "$VDF_SED") "\$vdf" > $(printf '%q' "$PREFIX/drive_c/Steam")/\$d/libraryfolders.vdf
    done
fi
exec wine "\$dir/Playnite.DesktopApp.exe" --forcesoftrender "\$@"
EOF
    chmod +x "$PREFIX/start-playnite.sh"
}

# Turns a path in libraryfolders.vdf into a Wine one: "/mnt/games" becomes
# "Z:\\mnt\\games" (backslashes are escaped in VDF).
VDF_SED='/^[[:space:]]*"path"[[:space:]]/{s|/|\\\\|g;s|("path"[[:space:]]+")|\1Z:|}'
sync_steam() {
    say "Copying the Steam library list"
    local steam d
    steam=$(find_steam_dir) || { warn "Native Steam not found, skipping. Set STEAM_DIR if it is elsewhere."; return; }
    for d in steamapps config; do
        mkdir -p "$PREFIX/drive_c/Steam/$d"
        sed -E "$VDF_SED" \
            "$steam/steamapps/libraryfolders.vdf" > "$PREFIX/drive_c/Steam/$d/libraryfolders.vdf"
    done
}

# Playnite sees a Windows Steam at C:\Steam. Its steam.exe is a shell script
# that Wine hands to Linux, which opens the steam:// link in native Steam.
install_bridge() {
    say "Installing the Steam bridge"
    [[ -n $STEAM_CMD ]] || { warn "No 'steam' command found, skipping. Set STEAM_CMD if it is elsewhere."; return; }
    mkdir -p "$PREFIX/drive_c/Steam"
    cat > "$PREFIX/drive_c/Steam/steam.exe" <<EOF
#!/bin/sh
# Forwards steam:// links from Playnite (Wine) to the native Linux Steam.
for a in "\$@"; do case "\$a" in steam://*) u=\$a;; esac; done
case "\$u" in
    steam://launch/*|steam://rungameid/*)
        id=\${u#steam://*/}
        setsid $(printf '%q' "$PREFIX/drive_c/Steam/track-game.sh") "\${id%%/*}" </dev/null >/dev/null 2>&1 &
        ;;
esac
exec env -u WINEPREFIX -u WINEARCH -u WINEDLLOVERRIDES -u WINEDEBUG -u WINELOADER -u WINESERVER -u WINEDLLPATH -u LD_LIBRARY_PATH $(printf '%q' "$STEAM_CMD") "\${u:-steam://open/games}"
EOF
    chmod +x "$PREFIX/drive_c/Steam/steam.exe"
    wine reg add 'HKCU\Software\Valve\Steam' /v SteamExe /d 'c:/Steam/steam.exe' /f >/dev/null
    wine reg add 'HKCU\Software\Valve\Steam' /v SteamPath /d 'c:/Steam' /f >/dev/null
    # For Link actions, such as steam://rungameid/<ID>. Wine ignores this key under HKCU.
    local key='HKLM\Software\Classes\steam'
    wine reg add "$key" /ve /d 'URL:Steam Protocol' /f >/dev/null
    wine reg add "$key" /v 'URL Protocol' /d '' /f >/dev/null
    wine reg add "$key\shell\open\command" /ve /d '"C:\Steam\steam.exe" "%1"' /f >/dev/null
}

# Playnite waits for a Windows process from the game's folder, but native Steam runs
# the game outside Wine. So watch for the "reaper" process that Steam starts for each
# game, and run a placeholder from the game's folder in Wine until the reaper is gone.
install_tracker() {
    say "Installing the game tracker"
    local steam tmp dest=$PREFIX/drive_c/Steam
    local csc=$PREFIX/drive_c/windows/Microsoft.NET/Framework/v4.0.30319/csc.exe
    steam=$(find_steam_dir) || { warn "Native Steam not found, skipping."; return; }
    [[ -f $csc ]] || { warn ".NET Framework compiler not found, skipping."; return; }
    mkdir -p "$dest"
    tmp=$(mktemp -d "$PREFIX/drive_c/pol-build.XXXXXX")
    cat > "$tmp/tracker.cs" <<'EOF'
class Tracker
{
    static void Main(string[] args)
    {
        while (System.IO.Directory.Exists(@"Z:\proc\" + args[0])) System.Threading.Thread.Sleep(1000);
    }
}
EOF
    (cd "$tmp" && wine "$csc" /nologo /target:winexe /optimize+ /out:tracker.exe tracker.cs) || true
    if [[ -f $tmp/tracker.exe ]]; then
        mv -f "$tmp/tracker.exe" "$dest/tracker.exe"
    else
        warn "Could not build the tracker. Playnite will keep showing 'Launching'."
    fi
    rm -rf "$tmp"
    {
        printf '#!/usr/bin/env bash\nid=$1 steam=%q here=%q wine=%q\nexport WINEPREFIX=%q\n' \
            "$steam" "$dest" "$(command -v wine)" "$PREFIX"
        cat <<'EOF'
# Tells Playnite when a native Steam game starts and stops.
[[ $id =~ ^[0-9]+$ && -f $here/tracker.exe ]] || exit 0
# One watcher per game. Fd 9 is closed for child processes, so they can't keep the lock.
exec 9>"$here/track-$id.lock"
flock -w 5 9 || exit 0

dir=
while IFS= read -r lib; do
    acf=$lib/steamapps/appmanifest_$id.acf
    [[ -f $acf ]] || continue
    name=$(sed -nE 's/^[[:space:]]*"installdir"[[:space:]]+"(.*)"[[:space:]]*$/\1/p' "$acf")
    [[ -n $name && -d $lib/steamapps/common/$name ]] && dir=$lib/steamapps/common/$name
done < <(sed -nE 's/^[[:space:]]*"path"[[:space:]]+"(.*)"[[:space:]]*$/\1/p' "$steam/steamapps/libraryfolders.vdf")
[[ -n $dir ]] || exit 0

# The player may still be in a Steam dialog or update, so wait as long as Playnite runs.
# First-time setup steps have "Install=1" before the "--", so they are not counted.
until pid=$(pgrep -o -u "$(id -u)" -f "SteamLaunch AppId=$id -- "); do
    pgrep -u "$(id -u)" -f 'Playnite\.(Desktop|Fullscreen)App\.exe' >/dev/null || exit 0
    sleep 1 9>&-
done

# The placeholder must start from the game's folder. Once it runs, its file can go.
file=$dir/playnite-tracker.exe
trap 'rm -f "$file"' EXIT
cp -f "$here/tracker.exe" "$file" || exit 0
"$wine" "Z:${file//\//\\}" "$pid" 9>&- &
sleep 10 9>&-
rm -f "$file"
while [[ -d /proc/$pid ]]; do sleep 1 9>&-; done
EOF
    } > "$dest/track-game.sh"
    chmod +x "$dest/track-game.sh"
}

# Playnite creates a PowerShell runtime for every game start and shows an error if
# that fails. PowerShell 5.1 can't be installed under Wine, so build a stand-in with
# the few classes Playnite uses. It can be created, but running a script gives an error.
install_powershell_stub() {
    say "Installing the PowerShell stand-in"
    local win=$PREFIX/drive_c/windows dll=System.Management.Automation.dll dest tmp key
    local csc=$win/Microsoft.NET/Framework/v4.0.30319/csc.exe
    if [[ -d $win/Microsoft.NET/assembly/GAC_MSIL/System.Management.Automation ]]; then
        echo "The real PowerShell is installed, nothing to do."
        return
    fi
    [[ -f $csc ]] || { warn ".NET Framework compiler not found, skipping."; return; }
    dest=$(playnite_dir)
    tmp=$(mktemp -d "$PREFIX/drive_c/pol-build.XXXXXX")
    # Public key that belongs to the token Playnite asks for (31bf3856ad364e35).
    key=$(printf '%s' \
        0024000004800000940000000602000000240000525341310004000001000100b5fc90e7027f6787 \
        1e773a8fde8938c81dd402ba65b9201d60593e96c492651e889cc13f1415ebb53fac1131ae0bd333 \
        c5ee6021672d9718ea31a8aebd0da0072f25d87dba6fc90ffd598ed4da35e44c398c454307e8e33b \
        8426143daec9f596836f97c8f74750e5975c64e2189f45def46b2a2b1247adc3652bf5c308055da9)
    printf '%b' "$(sed 's/../\\x&/g' <<<"$key")" > "$tmp/key.pub"
    powershell_stub_source > "$tmp/stub.cs"
    (cd "$tmp" && wine "$csc" /nologo /target:library /optimize+ /delaysign+ \
        /keyfile:key.pub "/out:$dll" stub.cs) || true
    # .NET refuses a DLL that has a public key but isn't marked as signed. The old
    # compiler can't set that mark (byte 0x218, in the header that starts at 0x208).
    if [[ -f $tmp/$dll && $(od -An -tx1 -j520 -N20 "$tmp/$dll" | tr -d ' \n') == 48000000????????????????????????01000000 ]]; then
        printf '\x09' | dd of="$tmp/$dll" bs=1 seek=536 conv=notrunc status=none
        mv -f "$tmp/$dll" "$dest/$dll"
        wine reg add 'HKLM\SOFTWARE\Microsoft\PowerShell\3' /v Install /t REG_DWORD /d 1 /f /reg:32 >/dev/null
    else
        warn "Could not build the stand-in. Playnite will show a PowerShell error on the first game start."
    fi
    rm -rf "$tmp"
}

powershell_stub_source() {
    cat <<'EOF'
using System;
using System.Collections.Generic;
using System.Collections.ObjectModel;
using System.Management.Automation.Runspaces;

[assembly: System.Reflection.AssemblyVersion("3.0.0.0")]
[assembly: System.Reflection.AssemblyTitle("PowerShell stand-in from playnite-on-linux")]

namespace Microsoft.PowerShell
{
    public enum ExecutionPolicy { Unrestricted, RemoteSigned, AllSigned, Restricted, Bypass, Undefined }
}

namespace System.Management.Automation
{
    static class Stub
    {
        public static Exception Error()
        {
            return new NotSupportedException("PowerShell scripts do not work in Playnite on Linux.");
        }
    }

    public class PSObject { public object BaseObject { get { return null; } } }
    public class ErrorRecord { public string ScriptStackTrace { get { return ""; } } }
    public class RuntimeException : SystemException { public virtual ErrorRecord ErrorRecord { get { return new ErrorRecord(); } } }
    public abstract class CommandInfo { }
    public sealed class PSModuleInfo { public Dictionary<string, CommandInfo> ExportedCommands { get { return new Dictionary<string, CommandInfo>(); } } }
    public sealed class WildcardPattern { public static string Escape(string pattern) { return pattern; } }
    public sealed class PathInfo { }
    public sealed class PathIntrinsics
    {
        public PathInfo SetLocation(string path) { return null; }
        public void PushCurrentLocation(string stackName) { }
        public PathInfo PopLocation(string stackName) { return null; }
    }
    public sealed class PSDataStreams { public void ClearStreams() { } }
    public sealed class PSCommand { public void Clear() { } }

    public sealed class PowerShell : IDisposable
    {
        readonly PSDataStreams streams = new PSDataStreams();
        PowerShell() { Runspace = new Runspace(); Commands = new PSCommand(); }
        public static PowerShell Create(InitialSessionState state) { return new PowerShell(); }
        public Runspace Runspace { get; set; }
        public PSCommand Commands { get; set; }
        public PSDataStreams Streams { get { return streams; } }
        public PowerShell AddCommand(string cmdlet) { throw Stub.Error(); }
        public PowerShell AddCommand(CommandInfo commandInfo) { throw Stub.Error(); }
        public PowerShell AddParameter(string parameterName) { throw Stub.Error(); }
        public PowerShell AddArgument(object value) { throw Stub.Error(); }
        public Collection<PSObject> Invoke() { throw Stub.Error(); }
        public Collection<T> Invoke<T>() { throw Stub.Error(); }
        public void Dispose() { }
    }
}

namespace System.Management.Automation.Runspaces
{
    public enum PSThreadOptions { Default, UseNewThread, ReuseThread, UseCurrentThread }
    public enum RunspaceState { BeforeOpen, Opening, Opened, Closed, Closing, Broken, Disconnecting, Disconnected, Connecting }

    public class InitialSessionState
    {
        public static InitialSessionState CreateDefault() { return new InitialSessionState(); }
        public Microsoft.PowerShell.ExecutionPolicy ExecutionPolicy { get; set; }
        public PSThreadOptions ThreadOptions { get; set; }
    }

    public sealed class RunspaceStateInfo { public RunspaceState State { get { return RunspaceState.Opened; } } }

    public class SessionStateProxy
    {
        readonly Dictionary<string, object> variables = new Dictionary<string, object>(StringComparer.OrdinalIgnoreCase);
        readonly PathIntrinsics path = new PathIntrinsics();
        public virtual PathIntrinsics Path { get { return path; } }
        public virtual void SetVariable(string name, object value) { variables[name] = value; }
        public virtual object GetVariable(string name) { object v; variables.TryGetValue(name, out v); return v; }
    }

    public class Runspace : IDisposable
    {
        readonly SessionStateProxy proxy = new SessionStateProxy();
        readonly RunspaceStateInfo info = new RunspaceStateInfo();
        public string Name { get; set; }
        public SessionStateProxy SessionStateProxy { get { return proxy; } }
        public RunspaceStateInfo RunspaceStateInfo { get { return info; } }
        public Pipeline CreatePipeline(string command) { throw Stub.Error(); }
        public void Close() { }
        public void Dispose() { }
    }

    public abstract class Pipeline : IDisposable
    {
        public Collection<PSObject> Invoke() { throw Stub.Error(); }
        public void Dispose() { }
    }
}
EOF
}

# Playnite's Steam add-on gets icon names through an old Steam protocol that Steam's
# servers no longer accept, so Steam games get no icon. Native Steam already has the
# icons, covers and backgrounds, so a small add-on fills in the ones that are missing.
# It also moves Steam's own tools (Proton, Steam Linux Runtime) to Playnite's import
# exclusions, so they don't show up as games.
install_steam_art() {
    say "Installing the native Steam helper add-on"
    local steam data tmp dest
    local csc=$PREFIX/drive_c/windows/Microsoft.NET/Framework/v4.0.30319/csc.exe
    steam=$(find_steam_dir) || { warn "Native Steam not found, skipping."; return; }
    [[ -f $csc ]] || { warn ".NET Framework compiler not found, skipping."; return; }
    data=$(playnite_data_dir)
    dest=$data/Extensions/NativeSteamArt
    tmp=$(mktemp -d "$PREFIX/drive_c/pol-build.XXXXXX")
    cp "$(playnite_dir)/Playnite.SDK.dll" "$tmp/"
    steam_art_source > "$tmp/art.cs"
    (cd "$tmp" && wine "$csc" /nologo /target:library /optimize+ /r:Playnite.SDK.dll \
        /out:NativeSteamArt.dll art.cs) || true
    if [[ -f $tmp/NativeSteamArt.dll ]]; then
        mkdir -p "$dest"
        mv -f "$tmp/NativeSteamArt.dll" "$dest/"
        printf 'Z:%s\r\n' "${steam//\//\\}\\appcache\\librarycache" > "$dest/librarycache.txt"
        local images=$data/ExtensionsData/a81d603b-9388-4321-b219-72a1fa9cde08/images
        avif_converter "$images" > "$dest/avif2png.exe"
        chmod +x "$dest/avif2png.exe"
        rm -f "$images"/*.failed # retry, in case a converter was installed since
        cat > "$dest/extension.yaml" <<'EOF'
Id: NativeSteamArt_playnite-on-linux
Name: Native Steam helper
Author: playnite-on-linux
Version: 1.3
Module: NativeSteamArt.dll
Type: GenericPlugin
EOF
    else
        warn "Could not build the native Steam helper. Steam games will have no icons."
    fi
    rm -rf "$tmp"
}

# Steam's store descriptions now show AVIF images, which Wine can't decode. The add-on
# downloads them and starts this script, which converts them with a native Linux tool.
avif_converter() {
    cat <<EOF
#!/usr/bin/env bash
# Converts images/\$1.avif or images/\$1.mp4 to images/\$1.png for the native Steam helper.
unset WINEPREFIX WINEARCH WINEDLLOVERRIDES WINEDEBUG WINELOADER WINESERVER WINEDLLPATH LD_LIBRARY_PATH
d=$(printf '%q' "$1")
n=\$1
[[ \$n =~ ^[0-9a-f]{32}\$ ]] || exit 1
in=\$d/\$n.avif out=\$d/\$n.png tmp=\$d/\$n.tmp.png tools="avifdec heif-convert vips ffmpeg magick"
# A video clip: its poster is the first frame, often black, so pick a typical frame.
if [[ -f \$d/\$n.mp4 ]]; then in=\$d/\$n.mp4 tools=ffmpeg; fi
for tool in \$tools; do
    command -v "\$tool" >/dev/null || continue
    case \$tool in
        vips) vips copy "\$in" "\$tmp" ;;
        ffmpeg) ffmpeg -nostdin -loglevel error -y -i "\$in" -vf thumbnail=120 -frames:v 1 "\$tmp" ;;
        *) "\$tool" "\$in" "\$tmp" ;;
    esac >/dev/null 2>&1 </dev/null
    if [[ -s \$tmp ]]; then mv -f "\$tmp" "\$out"; rm -f "\$in"; exit 0; fi
done
rm -f "\$tmp" "\$in"
: >"\$d/\$n.failed"
EOF
}

steam_art_source() {
    cat <<'EOF'
using System;
using System.Collections.Generic;
using System.IO;
using System.Diagnostics;
using System.Linq;
using System.Net;
using System.Security.Cryptography;
using System.Text;
using System.Text.RegularExpressions;
using System.Threading;
using System.Threading.Tasks;
using Playnite;
using Playnite.SDK;
using Playnite.SDK.Events;
using Playnite.SDK.Models;
using Playnite.SDK.Plugins;

[assembly: System.Reflection.AssemblyTitle("Native Steam helper, by playnite-on-linux")]

public class NativeSteamArt : GenericPlugin
{
    static readonly Guid SteamPlugin = new Guid("CB91DFC9-B977-43BF-8E70-55F46E410FAB");
    // Native Steam stores each game's icon as <hash>.jpg in the game's cache folder.
    static readonly Regex IconName = new Regex("^[0-9a-f]{40}\\.jpg$");
    // An <img> whose source is an AVIF image, which Wine can't show.
    static readonly Regex AvifImg = new Regex("(<img\\b[^>]*?\\bsrc=\")(https?://[^\"]+?\\.avif(?:\\?[^\"]*)?)\"", RegexOptions.IgnoreCase);
    static readonly Regex VideoPoster = new Regex("\\.poster\\.avif(?=\\?|$)", RegexOptions.IgnoreCase);
    static readonly ILogger Log = LogManager.GetLogger();
    readonly Guid id = new Guid("a81d603b-9388-4321-b219-72a1fa9cde08");
    readonly object busy = new object();

    public NativeSteamArt(IPlayniteAPI api) : base(api)
    {
        // Downloading metadata replaces the description, so check updated games too.
        api.Database.Games.ItemUpdated += (s, e) =>
        {
            var games = e.UpdatedItems.Select(u => u.NewData).Where(HasAvif).ToList();
            if (games.Count > 0) Task.Run(() => { lock (busy) Guard(() => ConvertAvif(games)); });
        };
    }
    public override Guid Id { get { return id; } }

    public override void OnApplicationStarted(OnApplicationStartedEventArgs args) { Task.Run(() => Sync()); }
    public override void OnLibraryUpdated(OnLibraryUpdatedEventArgs args) { Task.Run(() => Sync()); }

    static string Find(string dir, Func<string, bool> match)
    {
        return Directory.EnumerateFiles(dir, "*", SearchOption.AllDirectories).FirstOrDefault(f => match(Path.GetFileName(f)));
    }

    static void Guard(Action a)
    {
        try { a(); }
        catch (Exception e) { Log.Error(e, "Native Steam helper failed."); }
    }

    void Sync()
    {
        lock (busy)
        {
            Guard(ExcludeTools);
            Guard(AddImages);
            Guard(() => ConvertAvif(PlayniteApi.Database.Games.ToList()));
        }
    }

    static bool HasAvif(Game g) { return g.Description != null && AvifImg.IsMatch(g.Description); }

    // Points AVIF images in descriptions to PNG copies in the add-on's data folder.
    void ConvertAvif(List<Game> candidates)
    {
        var converter = Path.Combine(Path.GetDirectoryName(GetType().Assembly.Location), "avif2png.exe");
        var games = candidates.Where(HasAvif).ToList();
        if (games.Count == 0 || !File.Exists(converter)) return;
        var dir = Path.Combine(GetPluginUserDataPath(), "images");
        Directory.CreateDirectory(dir);
        var db = PlayniteApi.Database;
        int count = 0;
        using (var web = new WebClient())
        using (db.BufferedUpdate())
        {
            foreach (var g in games)
            {
                var text = AvifImg.Replace(g.Description, m =>
                {
                    var png = ToPng(web, converter, dir, WebUtility.HtmlDecode(m.Groups[2].Value));
                    return png == null ? m.Value : m.Groups[1].Value + new Uri(png).AbsoluteUri + "\"";
                });
                if (text == g.Description) continue;
                g.Description = text;
                db.Games.Update(g);
                count++;
            }
        }
        if (count > 0) Log.Info("Replaced AVIF images in the descriptions of " + count + " games.");
    }

    static string Hash(string text)
    {
        using (var md5 = MD5.Create())
            return BitConverter.ToString(md5.ComputeHash(Encoding.UTF8.GetBytes(text))).Replace("-", "").ToLowerInvariant();
    }

    static string ToPng(WebClient web, string converter, string dir, string url)
    {
        // "<name>.poster.avif" is the first frame of the clip "<name>.mp4", often black.
        var clip = VideoPoster.IsMatch(url) ? VideoPoster.Replace(url, ".mp4") : null;
        var name = Hash(clip ?? url);
        string png = Path.Combine(dir, name + ".png"), failed = Path.Combine(dir, name + ".failed");
        if (File.Exists(png)) return png;
        if (File.Exists(failed)) return null;
        try
        {
            if (clip == null) web.DownloadFile(url, Path.Combine(dir, name + ".avif"));
            else
            {
                var mp4 = Path.Combine(dir, name + ".mp4");
                try { web.DownloadFile(clip, mp4); }
                catch (WebException) { File.Delete(mp4); web.DownloadFile(url, Path.Combine(dir, name + ".avif")); }
            }
        }
        catch (Exception e) { Log.Warn("Could not download " + url + ": " + e.Message); return null; }
        // Wine can't wait for a Linux process, so wait for its result file.
        Process.Start(new ProcessStartInfo(converter, name) { UseShellExecute = false });
        for (int i = 0; i < 600 && !File.Exists(png) && !File.Exists(failed); i++) Thread.Sleep(100);
        if (File.Exists(png)) return png;
        Log.Warn("Could not convert " + url + ". Install ffmpeg, libavif (avifdec) or libheif.");
        return null;
    }

    // Steam's tools have a toolmanifest.vdf in their folder. Each tool is excluded only
    // once, so the player can take it off the exclusion list and keep it.
    void ExcludeTools()
    {
        var db = PlayniteApi.Database;
        var listFile = Path.Combine(GetPluginUserDataPath(), "excluded-tools.txt");
        var done = new HashSet<string>(File.Exists(listFile) ? File.ReadAllLines(listFile) : new string[0]);
        var tools = db.Games.Where(g => g.PluginId == SteamPlugin && !done.Contains(g.GameId)
            && !string.IsNullOrEmpty(g.InstallDirectory)
            && File.Exists(Path.Combine(g.InstallDirectory, "toolmanifest.vdf"))).ToList();
        if (tools.Count == 0) return;
        using (db.BufferedUpdate())
        {
            foreach (var g in tools)
            {
                var item = new ImportExclusionItem(g.GameId, g.Name, SteamPlugin, "Steam");
                if (db.ImportExclusions.Get(item.Id) == null) db.ImportExclusions.Add(item);
                db.Games.Remove(g.Id);
                done.Add(g.GameId);
            }
        }
        Directory.CreateDirectory(Path.GetDirectoryName(listFile));
        File.WriteAllLines(listFile, done.ToArray());
        Log.Info("Moved " + tools.Count + " Steam tools to the import exclusions.");
    }

    void AddImages()
    {
        var here = Path.GetDirectoryName(GetType().Assembly.Location);
        var root = File.ReadAllText(Path.Combine(here, "librarycache.txt")).Trim();
        var db = PlayniteApi.Database;
        var games = db.Games.Where(g => g.PluginId == SteamPlugin && (string.IsNullOrEmpty(g.Icon)
            || string.IsNullOrEmpty(g.CoverImage) || string.IsNullOrEmpty(g.BackgroundImage))).ToList();
        int count = 0;
        using (db.BufferedUpdate())
        {
            foreach (var g in games)
            {
                var dir = Path.Combine(root, g.GameId);
                if (!Directory.Exists(dir)) continue;
                string f;
                bool changed = false;
                if (string.IsNullOrEmpty(g.Icon)
                    && (f = Directory.EnumerateFiles(dir).FirstOrDefault(p => IconName.IsMatch(Path.GetFileName(p)))) != null)
                {
                    g.Icon = db.AddFile(f, g.Id);
                    changed = true;
                }
                if (string.IsNullOrEmpty(g.CoverImage)
                    && (f = Find(dir, n => n == "library_600x900.jpg" || n == "library_capsule.jpg")) != null)
                {
                    g.CoverImage = db.AddFile(f, g.Id);
                    changed = true;
                }
                if (string.IsNullOrEmpty(g.BackgroundImage) && (f = Find(dir, n => n == "library_hero.jpg")) != null)
                {
                    g.BackgroundImage = db.AddFile(f, g.Id);
                    changed = true;
                }
                if (changed)
                {
                    db.Games.Update(g);
                    count++;
                }
            }
        }
        Log.Info("Added images from native Steam to " + count + " games.");
    }
}
EOF
}

# The Ludusavi add-on runs "ludusavi", sends it a request and reads its answer. Wine
# can start the native Linux Ludusavi, but can't wait for it, and Windows pipes don't
# reach it. So C:\windows\ludusavi.exe runs it through a shell script with files for
# its arguments, input, output and exit code, waits for the exit code and passes the output on.
install_ludusavi() {
    say "Installing the Ludusavi bridge"
    local tmp dest=$PREFIX/drive_c/Ludusavi
    local csc=$PREFIX/drive_c/windows/Microsoft.NET/Framework/v4.0.30319/csc.exe
    [[ -n $LUDUSAVI_CMD ]] || { echo "Native Ludusavi not found, skipping. Set LUDUSAVI_CMD if it is installed."; return; }
    [[ -f $csc ]] || { warn ".NET Framework compiler not found, skipping."; return; }
    mkdir -p "$dest/runs"
    cat > "$dest/run.exe" <<EOF
#!/usr/bin/env bash
# Runs the native Ludusavi for C:\\windows\\ludusavi.exe, with the files in runs/\$1.
d=$(printf '%q' "$dest")/runs/\$1
mapfile -d '' -t args <"\$d/args"
env -u WINEPREFIX -u WINEARCH -u WINEDLLOVERRIDES -u WINEDEBUG -u WINELOADER -u WINESERVER -u WINEDLLPATH -u LD_LIBRARY_PATH \\
    $(printf '%q' "$LUDUSAVI_CMD") "\${args[@]}" <"\$d/in" >"\$d/out" 2>"\$d/err"
echo \$? >"\$d/code.tmp" && mv -f "\$d/code.tmp" "\$d/code"
EOF
    chmod +x "$dest/run.exe"
    tmp=$(mktemp -d "$PREFIX/drive_c/pol-build.XXXXXX")
    ludusavi_bridge_source > "$tmp/ludusavi.cs"
    (cd "$tmp" && wine "$csc" /nologo /target:exe /optimize+ /out:ludusavi.exe ludusavi.cs) || true
    if [[ -f $tmp/ludusavi.exe ]]; then
        mv -f "$tmp/ludusavi.exe" "$PREFIX/drive_c/windows/ludusavi.exe"
    else
        warn "Could not build the Ludusavi bridge."
    fi
    rm -rf "$tmp"
    fix_ludusavi_setting
}

ludusavi_bridge_source() {
    cat <<'EOF'
using System;
using System.Diagnostics;
using System.IO;
using System.Runtime.InteropServices;
using System.Text;
using System.Text.RegularExpressions;
using System.Threading;

class LudusaviBridge
{
    [DllImport("kernel32", CharSet = CharSet.Unicode)]
    static extern IntPtr wine_get_unix_file_name(string dosPath);
    [DllImport("kernel32")]
    static extern IntPtr GetProcessHeap();
    [DllImport("kernel32")]
    static extern bool HeapFree(IntPtr heap, uint flags, IntPtr mem);

    // Turns C:\... into the Linux path, so native Ludusavi understands it.
    static string Unix(string path)
    {
        IntPtr p = wine_get_unix_file_name(path);
        if (p == IntPtr.Zero) return path;
        int n = 0;
        while (Marshal.ReadByte(p, n) != 0) n++;
        byte[] bytes = new byte[n];
        Marshal.Copy(p, bytes, 0, n);
        HeapFree(GetProcessHeap(), 0, p);
        return Encoding.UTF8.GetString(bytes);
    }

    static int Main(string[] args)
    {
        string id = Guid.NewGuid().ToString("N"), run = @"C:\Ludusavi\runs\" + id;
        Directory.CreateDirectory(run);
        try
        {
            // Only "api" gets input from the add-on. Other commands may have inherited a
            // stdin that never closes, so they get none.
            using (var input = File.Create(run + @"\in"))
                if (args.Length > 0 && args[0] == "api") Console.OpenStandardInput().CopyTo(input);
            // Wine doesn't undo Windows quoting for a Linux program, so the arguments go in a file.
            var list = new StringBuilder();
            foreach (string a in args)
                list.Append(Regex.IsMatch(a, @"^[A-Za-z]:\\") ? Unix(a) : a).Append('\0');
            File.WriteAllText(run + @"\args", list.ToString(), new UTF8Encoding(false));
            Process.Start(new ProcessStartInfo(@"C:\Ludusavi\run.exe", id) { UseShellExecute = false });
            while (!File.Exists(run + @"\code")) Thread.Sleep(100);
            using (var f = File.OpenRead(run + @"\out")) using (var o = Console.OpenStandardOutput()) f.CopyTo(o);
            using (var f = File.OpenRead(run + @"\err")) using (var o = Console.OpenStandardError()) f.CopyTo(o);
            int code;
            return int.TryParse(File.ReadAllText(run + @"\code").Trim(), out code) ? code : 1;
        }
        finally
        {
            try { Directory.Delete(run, true); } catch (Exception) { }
        }
    }
}
EOF
}

# A Linux path in the add-on's settings can't work from Wine. Use "ludusavi", which
# finds the bridge. Playnite saves add-on settings on exit, so only while it is closed.
fix_ludusavi_setting() {
    local cfg
    cfg=$(playnite_data_dir)/ExtensionsData/72e2de43-d859-44d8-914e-4277741c8208/config.json
    [[ -f $cfg ]] && grep -Eq '"ExecutablePath": *"[~/]' "$cfg" || return 0
    if playnite_running; then
        warn "Playnite is running. Close it and run '${0##*/} fix' again, or set the Ludusavi path to 'ludusavi' in the add-on settings."
        return
    fi
    sed -Ei 's|("ExecutablePath": *)"[~/][^"]*"|\1"ludusavi"|' "$cfg"
    echo "Set the Ludusavi add-on's executable path to 'ludusavi'."
}

# Whether a process of this prefix has a command line matching the pattern.
prefix_running() {
    local pid
    for pid in $(pgrep -u "$(id -u)" -f "$1" || true); do
        tr '\0' '\n' 2>/dev/null <"/proc/$pid/environ" | grep -qxF "WINEPREFIX=$PREFIX" && return 0
    done
    return 1
}

playnite_running() {
    prefix_running 'Playnite\.(Desktop|Fullscreen)App\.exe'
}

playnite_data_dir() {
    local d
    # Wine names the user folder after the Linux user. Skip its shared profiles.
    for d in "$PREFIX/drive_c/users/${USER:-}" "$PREFIX"/drive_c/users/*; do
        case ${d##*/} in ''|Public|Default|'*') continue ;; esac
        [[ -d $d/AppData/Roaming ]] && { printf '%s\n' "$d/AppData/Roaming/Playnite"; return; }
    done
    die "Wine did not create a user folder in $PREFIX."
}

# Hardware rendering crashed the first-run wizard, and the tray icon shows up
# as a stray window, so both are off before Playnite starts for the first time.
seed_config() {
    local dir
    dir=$(playnite_data_dir)
    [[ -e $dir/config.json ]] && return
    say "Writing the first Playnite settings"
    mkdir -p "$dir"
    cat > "$dir/config.json" <<'EOF'
{
  "DisableHwAcceleration": true,
  "MonospaceFontFamilyName": "Courier New",
  "EnableTray": false,
  "CloseToTray": false,
  "MinimizeToTray": false
}
EOF
}

# Playnite's monospace font is Consolas, which Wine lacks. Use Courier New from the
# Microsoft core fonts. Playnite saves its settings on exit, so only change them while it is closed.
fix_mono_font() {
    say "Setting the monospace font"
    local cfg
    cfg=$(playnite_data_dir)/config.json
    [[ -f $cfg && -f $PREFIX/drive_c/windows/Fonts/cour.ttf ]] || { echo "Nothing to change."; return; }
    grep -Eq '"MonospaceFontFamilyName": *"Consolas"' "$cfg" || { echo "Nothing to change."; return; }
    if playnite_running; then
        warn "Playnite is running. Close it and run '${0##*/} fix' again to set the monospace font."
        return
    fi
    sed -Ei 's/("MonospaceFontFamilyName": *)"Consolas"/\1"Courier New"/' "$cfg"
}

# The menu entry's "Repair Playnite" action. It runs a copy of this script that is
# kept in the prefix, so it doesn't need the repo.
install_repair() {
    say "Installing the repair action"
    local copy=$PREFIX/playnite-on-linux.sh
    if [[ ! ${BASH_SOURCE[0]} -ef $copy ]]; then
        cp -f "${BASH_SOURCE[0]}" "$copy.new"
        mv -f "$copy.new" "$copy"
    fi
    {
        printf '#!/usr/bin/env bash\n# Made by playnite-on-linux; "fix" overwrites it.\n'
        printf 'export PLAYNITE_PREFIX=%q STEAM_DIR=%q STEAM_CMD=%q LUDUSAVI_CMD=%q XDG_DATA_HOME=%q\n' \
            "$PREFIX" "$STEAM_DIR" "$STEAM_CMD" "$LUDUSAVI_CMD" "$DATA_HOME"
        printf 'exec bash %q repair\n' "$copy"
    } > "$PREFIX/repair-playnite.sh"
    chmod +x "$PREFIX/repair-playnite.sh"
}

notify() {
    echo "$1"
    if command -v notify-send >/dev/null; then
        notify-send -a Playnite -i "$DATA_HOME/icons/hicolor/256x256/apps/playnite.png" "Repair Playnite" "$1" || true
    fi
}

# Closes Playnite, runs 'fix' and starts Playnite again. There is no terminal, so it
# reports with notifications and writes the output of 'fix' to a log in the prefix.
cmd_repair() {
    need wine
    local exe i log=$PREFIX/repair.log
    exe=$(playnite_dir)/Playnite.DesktopApp.exe
    # One repair at a time. Fd 9 is closed for child processes, so they can't keep the lock.
    exec 9>"$PREFIX/repair.lock"
    flock -n 9 || exit 0
    if prefix_running 'playnite-tracker\.exe'; then
        notify "A game is running. Close it first."
        exit 1
    fi
    if playnite_running; then
        notify "Closing Playnite..."
        wine "$exe" --shutdown >/dev/null 2>&1 9>&- &
        for ((i = 0; i < 60; i++)); do
            playnite_running || break
            sleep 1 9>&-
        done
        if playnite_running; then
            notify "Playnite did not close. Close it and try again."
            exit 1
        fi
    fi
    notify "Repairing. Playnite starts again when this is done."
    if bash "${BASH_SOURCE[0]}" fix >"$log" 2>&1 9>&-; then
        notify "Done."
    else
        notify "The repair failed, see $log"
    fi
    exec 9>&-
    exec "$PREFIX/start-playnite.sh"
}

install_menu_entry() {
    say "Adding the app menu entry"
    local dir icon=applications-games
    dir=$(playnite_dir)
    # Playnite's own logo, from the installed copy. Use its full path: a stale
    # icon cache in the icon folder would hide a new icon that is found by name.
    if [[ -f $dir/Themes/Desktop/Default/Images/applogo.png ]]; then
        mkdir -p "$DATA_HOME/icons/hicolor/256x256/apps"
        icon=$DATA_HOME/icons/hicolor/256x256/apps/playnite.png
        cp -f "$dir/Themes/Desktop/Default/Images/applogo.png" "$icon"
    fi
    mkdir -p "$DATA_HOME/applications"
    cat > "$DATA_HOME/applications/playnite.desktop" <<EOF
[Desktop Entry]
Type=Application
Name=Playnite
Comment=Game library manager (Wine)
Exec="$PREFIX/start-playnite.sh"
Icon=$icon
Categories=Game;
StartupWMClass=playnite.desktopapp.exe
SingleMainWindow=true
Actions=repair;

[Desktop Action repair]
Name=Repair Playnite
Exec="$PREFIX/repair-playnite.sh"
EOF
}

# .NET setup precompiles its libraries in "NGen Worker" processes. Under Wine one
# of these sometimes hangs, and setup then waits for it forever. Ending the idle
# worker is safe: setup carries on, and .NET compiles that library when needed.
stuck_worker_watchdog() {
    local limit=${NGEN_IDLE_SECONDS:-60} step=5 pid ticks
    local -A last=() idle=()
    while sleep "$step"; do
        for pid in $(pgrep -u "$(id -u)" -f 'NGen Worker Process' || true); do
            # Only touch processes that belong to this prefix.
            tr '\0' '\n' 2>/dev/null <"/proc/$pid/environ" | grep -qxF "WINEPREFIX=$PREFIX" || continue
            ticks=$(awk '{print $14 + $15}' "/proc/$pid/stat" 2>/dev/null) || continue
            if [[ $ticks == "${last[$pid]:-}" ]]; then
                idle[$pid]=$((${idle[$pid]:-0} + step))
            else
                idle[$pid]=0
            fi
            last[$pid]=$ticks
            if ((idle[$pid] >= limit)); then
                echo "A .NET helper process was stuck for ${idle[$pid]} seconds. Ending it so setup can continue."
                kill -9 "$pid" 2>/dev/null || true
                unset "last[$pid]" "idle[$pid]"
            fi
        done
    done
}

get_installer() {
    local file=$CACHE_DIR/Playnite-$PLAYNITE_VERSION.exe
    if ! sha256sum --status -c <<<"$PLAYNITE_SHA256  $file" 2>/dev/null; then
        need curl
        mkdir -p "$CACHE_DIR"
        curl -fL --progress-bar -o "$file.part" "$PLAYNITE_URL" >&2
        sha256sum --status -c <<<"$PLAYNITE_SHA256  $file.part" || die "Checksum mismatch on the downloaded installer."
        mv "$file.part" "$file"
    fi
    printf '%s\n' "$file"
}

cmd_install() {
    need wine wineserver winetricks
    local installer=${1:-}
    [[ -z $installer || -f $installer ]] || die "No such file: $installer"
    if [[ -d $PREFIX && -n $(ls -A "$PREFIX") ]]; then
        die "$PREFIX already exists. Use 'fix', or set PLAYNITE_PREFIX to another folder."
    fi
    if [[ -z $installer ]]; then
        say "Getting the Playnite $PLAYNITE_VERSION installer"
        installer=$(get_installer)
    fi

    say "Creating the Wine prefix in $PREFIX"
    mkdir -p "$PREFIX"
    wineboot -i
    # Winetricks drops WINEDLLOVERRIDES, so store this in the prefix as well.
    wine reg add 'HKCU\Software\Wine\DllOverrides' /v winemenubuilder.exe /d '' /f >/dev/null
    wineserver -w
    say "Installing Microsoft core fonts and .NET Framework 4.8 (this takes a while)"
    stuck_worker_watchdog &
    local watchdog=$!
    # shellcheck disable=SC2064
    trap "kill $watchdog 2>/dev/null || true" EXIT
    winetricks -q corefonts dotnet48 win10
    kill "$watchdog" 2>/dev/null || true
    trap - EXIT
    seed_config
    say "Installing Playnite"
    wine "$installer" /VERYSILENT /SUPPRESSMSGBOXES /NORESTART || warn "The installer ended with code $?."
    # The installer starts Playnite by itself, without software rendering.
    wineserver -k || true
    wineserver -w
    cmd_fix
    say "Done. Start Playnite from the app menu or with '${0##*/} run'."
}

cmd_fix() {
    need wine
    playnite_dir >/dev/null
    install_fonts
    fix_icons
    install_bridge
    install_tracker
    install_powershell_stub
    install_steam_art
    install_ludusavi
    install_libcef_patch
    fix_mono_font
    sync_steam
    install_launcher
    install_repair
    install_menu_entry
}

cmd_run() {
    need wine
    playnite_dir >/dev/null
    [[ -x $PREFIX/start-playnite.sh ]] || install_launcher
    exec "$PREFIX/start-playnite.sh"
}

case ${1:-} in
    install) shift; cmd_install "$@" ;;
    sync-steam) playnite_dir >/dev/null; sync_steam ;;
    fix) cmd_fix ;;
    repair) cmd_repair ;;
    run) cmd_run ;;
    -h|--help|help) usage ;;
    *) usage >&2; exit 2 ;;
esac

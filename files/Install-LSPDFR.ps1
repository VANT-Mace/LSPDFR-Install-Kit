# Installs mod archives YOU downloaded into GTA V Legacy. Downloads nothing itself.
# Replaced files are backed up, and Undo.bat reverses the most recent install.
param([string]$GamePath, [string]$Source, [switch]$Undo, [switch]$UndoAll, [switch]$Yes, [switch]$Cars, [string[]]$Garage, [switch]$FindOnly, [switch]$KeepIni, [string]$Disable, [string[]]$Track, [string]$TrackName, [switch]$RemoveFiles, [string[]]$Also, [string[]]$Packages, [string[]]$PackageRels, [string]$Only, [string]$OnlyRel, [switch]$LightsOnly, [switch]$ResetGarage, [switch]$RemovePack, [switch]$Quiet, [switch]$Check, [string]$CarNames, [string]$CarHandling)
$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'Common.ps1')
if (-not $Source) { $Source = $Store }
function Ask($q) { if ($Yes) { return $true }; return (Ask-YesNo $q) }

function Pick($title, $options) {
    # $options: display strings. Returns the index chosen.
    if ($options.Count -eq 1 -or $env:LSPDFR_KIT_TEST) { return 0 }
    return (Ask-Choice $title $options)
}

function Find-Game {
    $list = @()
    foreach ($k in 'HKLM:\SOFTWARE\WOW6432Node\Rockstar Games\Grand Theft Auto V', 'HKLM:\SOFTWARE\WOW6432Node\Rockstar Games\GTAV',
                   'HKLM:\SOFTWARE\Rockstar Games\Grand Theft Auto V') {
        try { $p = Get-ItemProperty $k; $list += $p.InstallFolder; $list += $p.InstallFolderSteam; $list += $p.InstallFolderEpic } catch {}
    }
    try {
        $steam = (Get-ItemProperty 'HKCU:\SOFTWARE\Valve\Steam').SteamPath
        $libs = @($steam)
        $vdf = Join-Path $steam 'steamapps/libraryfolders.vdf'
        if (Test-Path -LiteralPath $vdf) {
            foreach ($m in [regex]::Matches((Get-Content -LiteralPath $vdf -Raw), '"path"\s+"([^"]+)"')) { $libs += $m.Groups[1].Value -replace '\\\\', '\' }
        }
        foreach ($l in $libs) { $list += (Join-Path $l 'steamapps/common/Grand Theft Auto V') }
    } catch {}
    foreach ($p in $list) {
        if (-not $p) { continue }
        $p = $p -replace '[\\/]GTAV[\\/]?$', ''
        if (Test-Path -LiteralPath ([IO.Path]::Combine($p, 'GTA5.exe'))) { return $p }
    }
    return $null
}

function Expand-Mod($file, $dest) {
    New-Item -ItemType Directory -Force $dest | Out-Null
    $seven = @("$env:ProgramFiles\7-Zip\7z.exe", "${env:ProgramFiles(x86)}\7-Zip\7z.exe") | Where-Object { Test-Path -LiteralPath $_ } | Select-Object -First 1
    # 7-Zip is much faster for the very large ones
    if ($file.Extension -eq '.zip' -and -not ($seven -and $file.Length -gt 500MB)) { Expand-Archive -LiteralPath $file.FullName -DestinationPath $dest -Force; return }
    if (-not $seven) {
        # Newer Windows 11 can open these by itself
        $tar = "$env:SystemRoot\System32\tar.exe"
        if (Test-Path -LiteralPath $tar) { & $tar -xf $file.FullName -C $dest 2>$null; if ($LASTEXITCODE -eq 0 -and @(Get-ChildItem -LiteralPath $dest -Recurse -File).Count) { return } }
        throw '.rar and .7z files need 7-Zip installed (7-zip.org). Install it, then run this again.'
    }
    & $seven x $file.FullName "-o$dest" -y | Out-Null
    if ($LASTEXITCODE -ne 0) { throw '7-Zip could not open it' }
}

# Files that several mods bring along. Each has one right place, and an older copy never replaces a newer one.
$shared = @{
    'CommonDataFramework.dll' = [IO.Path]::Combine('plugins', 'LSPDFR', 'CommonDataFramework.dll')
    'DamageTrackerLib.dll' = 'DamageTrackerLib.dll'; 'RAGENativeUI.dll' = 'RAGENativeUI.dll'
    'DamageTrackingFramework.dll' = [IO.Path]::Combine('plugins', 'DamageTrackingFramework.dll')
    'DamageTrackerFramework.dll' = [IO.Path]::Combine('plugins', 'DamageTrackerFramework.dll')
    'Newtonsoft.Json.dll' = ''; 'CalloutInterfaceAPI.dll' = ''; 'IPT.Common.dll' = ''; 'NAudio.dll' = ''; 'NAudio.Core.dll' = ''; 'NAudio.Wasapi.dll' = ''; 'NAudio.WinMM.dll' = ''; 'NAudio.Asio.dll' = ''; 'NAudio.Midi.dll' = ''; 'NAudio.WinForms.dll' = ''; 'LemonUI.RagePluginHook.dll' = '' }
function Get-FileVer($f) { $v = [Diagnostics.FileVersionInfo]::GetVersionInfo($f); New-Object Version $v.FileMajorPart, $v.FileMinorPart, $v.FileBuildPart, $v.FilePrivatePart }

# RAGE Plugin Hook plugins go in plugins, LSPDFR ones in plugins\LSPDFR. The file itself says which it is.
function Get-PluginFolder($dll) {
    if ([Text.Encoding]::ASCII.GetString([IO.File]::ReadAllBytes($dll)).Contains('PluginAttribute')) { return 'plugins' }
    return [IO.Path]::Combine('plugins', 'LSPDFR')
}

# Work out which files go where. Returns nothing when unsure, rather than guessing.
function Get-Plan($dir, $archive = '') {
    $root = (Get-Item -LiteralPath $dir).FullName
    $files = @(Get-ChildItem -LiteralPath $root -Recurse -File)
    # ScriptHookV: only the library and the ASI loader, not the sample trainer (a cheat menu)
    if ($files | Where-Object { $_.Name -eq 'ScriptHookV.dll' }) {
        foreach ($f in $files | Where-Object { 'ScriptHookV.dll', 'dinput8.dll' -contains $_.Name }) { [pscustomobject]@{ From = $f.FullName; Rel = $f.Name } }
        return
    }
    # Newer builds call the loader ScriptHookVDotNet-Loader.asi
    if ($files | Where-Object { $_.Name -match '^ScriptHookVDotNet(-Loader)?\.asi$' }) {
        foreach ($f in $files | Where-Object { $_.Name -match '^ScriptHookVDotNet.*\.(asi|dll|ini)$' }) { [pscustomobject]@{ From = $f.FullName; Rel = $f.Name } }
        return
    }
    $els = @($files | Where-Object { $_.Name -eq 'ELS.asi' })
    if ($els.Count -eq 1) {
        $base = $els[0].Directory.FullName
        foreach ($f in Get-ChildItem -LiteralPath $base -Recurse -File) {
            $rel = $f.FullName.Substring($base.Length).TrimStart('\', '/')
            if ($rel -match '^ELS[\\/]' -or 'ELS.asi', 'ELS.ini', 'AdvancedHookV.dll' -contains $rel) { [pscustomobject]@{ From = $f.FullName; Rel = $rel } }
        }
        return
    }
    # Damage Tracker: the library goes beside the game, the framework in plugins (not plugins\LSPDFR)
    if ($archive -match 'damage.?track' -and ($files | Where-Object { $_.Name -match '^DamageTrack(er|ing)Framework\.dll$' })) {
        foreach ($n in 'DamageTrackerLib.dll', 'DamageTrackingFramework.dll', 'DamageTrackerFramework.dll') {
            $f = $files | Where-Object { $_.Name -eq $n } | Select-Object -First 1
            if ($f) { [pscustomobject]@{ From = $f.FullName; Rel = $shared[$n] } }
        }
        return
    }
    # Deadly Weapons comes as an LSPDFR version and a plain RAGE version. Only one may be used.
    $dw = @($files | Where-Object { $_.Name -match '^DeadlyWeapons.*\.dll$' })
    if ($dw.Count) {
        $main = $dw | Where-Object { $_.Name -notmatch 'RPH' -and $_.FullName.Substring($root.Length) -notmatch '(?i)[\\/][^\\/]*(RPH|RAGE|non.?lspdfr|standalone)[^\\/]*[\\/]' } | Where-Object { (Get-PluginFolder $_.FullName) -ne 'plugins' } | Select-Object -First 1
        if (-not $main) { return }
        $base = $main.Directory.FullName; $into = [IO.Path]::Combine('plugins', 'LSPDFR'); $up = $base -replace '(?i)[\\/]plugins[\\/]LSPDFR$', ''
        if ($up -ne $base) { $base = $up; $into = '' }
        foreach ($f in Get-ChildItem -LiteralPath $base -Recurse -File | Where-Object { '.txt', '.md', '.pdf', '.url', '.html', '.rtf' -notcontains $_.Extension }) {
            $rel = $f.FullName.Substring($base.Length).TrimStart('\', '/')
            if ($rel -match '^DamageTrack.*\.dll$') { [pscustomobject]@{ From = $f.FullName; Rel = $shared[$f.Name] } } else { [pscustomobject]@{ From = $f.FullName; Rel = [IO.Path]::Combine($into, $rel) } }
        }
        return
    }
    if ($archive -match 'natural.?vision') {
        # Its packages go in through OpenIV. Only the ReShade folder is copied beside the game.
        $rs = Get-ChildItem -LiteralPath $root -Recurse -Directory | Where-Object { $_.Name -match '^ReShade( Shaders| Files)?$' -and $_.FullName -notmatch 'Optional|Enhanced' -and @(Get-ChildItem -LiteralPath $_.FullName -File | Where-Object { $_.Name -match '^(dxgi|d3d11)\.dll$|^ReShade.*\.ini$' }).Count } | Select-Object -First 1
        if ($rs) { foreach ($f in Get-ChildItem -LiteralPath $rs.FullName -Recurse -File | Where-Object { '.txt', '.url', '.md' -notcontains $_.Extension -or $_.Name -match 'preset' }) { [pscustomobject]@{ From = $f.FullName; Rel = $f.FullName.Substring($rs.FullName.Length).TrimStart('\', '/') } } }
        return
    }
    # Scripts that belong in the scripts folder
    $rta = @($files | Where-Object { $_.Name -match 'real.?traffic' -and '.dll', '.cs', '.vb' -contains $_.Extension })
    if ($rta.Count -or $archive -match 'real.?traffic') {
        $shared = '^(ScriptHook|dinput8|LemonUI\.RagePlugin)'
        $code = @($files | Where-Object { '.dll', '.cs', '.vb' -contains $_.Extension -and $_.Name -notmatch $shared })
        if ($code.Count) {
            # Everything beside the script goes along, except the documents
            $base = $(if ($rta.Count) { $rta[0] } else { $code[0] }).Directory.FullName
            foreach ($f in Get-ChildItem -LiteralPath $base -Recurse -File | Where-Object { $_.Name -notmatch $shared -and '.txt', '.md', '.pdf', '.url', '.html', '.rtf', '.docx', '.png', '.jpg', '.asi', '.log' -notcontains $_.Extension }) {
                [pscustomobject]@{ From = $f.FullName; Rel = [IO.Path]::Combine('scripts', ($f.FullName.Substring($base.Length).TrimStart('\', '/') -replace '^scripts[\\/]', '')) }
            }
        }
        return
    }
    foreach ($n in 'RadarZoom', 'EnableAllInteriors') {
        $own = @($files | Where-Object { $_.BaseName -eq $n -and '.dll', '.ini', '.pdb' -contains $_.Extension })
        if ($own | Where-Object { $_.Extension -eq '.dll' }) {
            foreach ($f in $own | Group-Object Name | ForEach-Object { $_.Group[0] }) { [pscustomobject]@{ From = $f.FullName; Rel = [IO.Path]::Combine('scripts', $f.Name) } }
            return
        }
    }
    $adj = @($files | Where-Object { $_.Name -match '^((PackfileLimit|Heap|Resource)Adjuster|GTAV\.ResourceAdjuster)\.(asi|ini)$' })
    if ($adj | Where-Object { $_.Extension -eq '.asi' }) { foreach ($f in $adj) { [pscustomobject]@{ From = $f.FullName; Rel = $f.Name } }; return }
    $spawn = @($files | Where-Object { $_.Name -eq 'AddonSpawner.asi' })
    if ($spawn.Count -eq 1) {
        $base = $spawn[0].Directory.FullName
        foreach ($f in Get-ChildItem -LiteralPath $base -Recurse -File) {
            $rel = $f.FullName.Substring($base.Length).TrimStart('\', '/')
            if ($rel -match '^AddonSpawner([\\/]|\.asi$)') { [pscustomobject]@{ From = $f.FullName; Rel = $rel } }
        }
        return
    }
    $my = @($files | Where-Object { $_.Name -eq 'Menyoo.asi' })
    if ($my.Count -eq 1) {
        $base = $my[0].Directory.FullName
        foreach ($f in Get-ChildItem -LiteralPath $base -Recurse -File) {
            $rel = $f.FullName.Substring($base.Length).TrimStart('\', '/')
            if ($rel -match '^menyooStuff[\\/]' -or $rel -eq 'Menyoo.asi') { [pscustomobject]@{ From = $f.FullName; Rel = $rel } }
        }
        return
    }
    $inv = @($files | Where-Object { $_.Name -match '^InversePower\.(asi|ini)$' })
    if (@($inv | Where-Object { $_.Extension -eq '.asi' }).Count -eq 1) { foreach ($f in $inv | Group-Object Name | ForEach-Object { $_.Group[0] }) { [pscustomobject]@{ From = $f.FullName; Rel = $f.Name } }; return }
    $hud = @($files | Where-Object { $_.Name -eq 'SimpleHUD.asi' })
    if ($hud.Count -eq 1) {
        $base = $hud[0].Directory.FullName
        foreach ($f in Get-ChildItem -LiteralPath $base -Recurse -File) {
            $rel = $f.FullName.Substring($base.Length).TrimStart('\', '/')
            if ($f.Name -ne 'dlc.rpf' -and ($rel -match '^(SimpleHUD|data)[\\/]' -or $rel -match '^[^\\/]+\.(asi|ini|json)$')) { [pscustomobject]@{ From = $f.FullName; Rel = $rel } }
        }
        return
    }
    $all = @(Get-Item -LiteralPath $root) + @(Get-ChildItem -LiteralPath $root -Recurse -Directory)
    $hits = @($all | Where-Object {
        (Test-Path -LiteralPath (Join-Path $_.FullName 'RAGEPluginHook.exe')) -or
        @(Get-ChildItem -LiteralPath $_.FullName -Directory | Where-Object { $_.Name -eq 'plugins' }).Count -gt 0 })
    if ($hits.Count -gt 0) {
        $depth = { ($_.FullName -split '[\\/]').Count }
        $min = ($hits | ForEach-Object $depth | Measure-Object -Minimum).Minimum
        $top = @($hits | Where-Object { (& $depth) -eq $min })
        if ($top.Count -ne 1) { return }
        $base = $top[0].FullName
        foreach ($f in Get-ChildItem -LiteralPath $base -Recurse -File) {
            $rel = $f.FullName.Substring($base.Length).TrimStart('\', '/')
            if ($rel -notmatch '[\\/]' -and $f.Extension -in '.txt', '.md', '.pdf', '.url', '.html', '.rtf', '.docx', '.oiv') { continue }
            [pscustomobject]@{ From = $f.FullName; Rel = $rel }
        }
        return
    }
    # The gas mod without a plugins folder. Its shared libraries go beside the game.
    $gas = @($files | Where-Object { $_.Name -match '^(XR.{0,3})?Fuel\w*\.dll$' })
    if ($gas.Count -eq 1) {
        $into = Get-PluginFolder $gas[0].FullName; $base = $gas[0].Directory.FullName
        foreach ($f in $files | Where-Object { '.txt', '.md', '.pdf', '.url', '.html', '.png', '.jpg' -notcontains $_.Extension }) {
            if ('LemonUI.RagePluginHook.dll', 'RAGENativeUI.dll' -contains $f.Name) { [pscustomobject]@{ From = $f.FullName; Rel = $f.Name } }
            elseif ($f.Name -notmatch '^(LemonUI|RagePluginHook|LSPD First Response)' -and $f.FullName.StartsWith($base)) { [pscustomobject]@{ From = $f.FullName; Rel = [IO.Path]::Combine($into, $f.FullName.Substring($base.Length).TrimStart('\', '/')) } }
        }
        return
    }
    # Driving plugins without a plugins folder. They run from plugins, and their shared libraries sit beside the game.
    $ride = @($files | Where-Object { $_.Name -match '^(Seatbelt|TurnSignalV|Simple ?Speedometer)([ _.-]*v?[\d.]+)?\.dll$' })
    if ($ride.Count -eq 1) {
        $base = $ride[0].Directory.FullName
        foreach ($f in $files | Where-Object { '.txt', '.md', '.pdf', '.url', '.html', '.png', '.jpg', '.pdb' -notcontains $_.Extension -and $_.FullName.StartsWith($base) }) {
            if ($f.Name -match '^(NAudio(\.\w+)?|RAGENativeUI)\.dll$') { [pscustomobject]@{ From = $f.FullName; Rel = $f.Name } }
            elseif ($f.Name -match '^Simple ?Speedometer[ _.-]*v?[\d.]+\.ini$') {
                # The author puts the version in the name. The plugin may look for the settings without it, so they go in under both names.
                foreach ($n in $f.Name, 'Simple Speedometer.ini') { [pscustomobject]@{ From = $f.FullName; Rel = [IO.Path]::Combine('plugins', $n) } }
            }
            elseif ($f.Name -notmatch '^(RagePluginHook|LSPD First Response)') { [pscustomobject]@{ From = $f.FullName; Rel = [IO.Path]::Combine('plugins', $f.FullName.Substring($base.Length).TrimStart('\', '/')) } }
        }
        return
    }
    # Plugins shipped as loose files, without a plugins folder
    $main = @($files | Where-Object { $_.Name -match '^(AIDispatch|TACSIMS Casual Callouts|SuperCallouts|MCCallouts|CalloutInterface|RiskierTrafficStops|ImmersiveAmbientEvents|Smart ?Siren ?Cutout|Spotlight|EUPMenu|(LSPDFR ?)?Smart ?Pursuit|MTFO(v4)?|Legacy ?Radar|(Keep ?The ?Door ?Open|KTFDO) ?\w*|Background ?Radio ?Chatter|Chill ?LS ?Callouts|Kuchera ?Callouts)\.dll$' })
    if ($main.Count -eq 1) {
        $base = $main[0].Directory.FullName; $into = Get-PluginFolder $main[0].FullName
        foreach ($f in Get-ChildItem -LiteralPath $base -Recurse -File | Where-Object { '.txt', '.md', '.pdf', '.html', '.oiv' -notcontains $_.Extension }) {
            # Shared libraries go beside the game
            if ($main[0].Name -match '^(LSPDFR|Smart ?Pursuit|MTFO|Legacy|Keep|KTFDO|Background|Chill|Kuchera)' -and $f.Name -match '^(NAudio(\.\w+)?|RAGENativeUI|CalloutInterfaceAPI)\.dll$') { [pscustomobject]@{ From = $f.FullName; Rel = $f.Name }; continue }
            [pscustomobject]@{ From = $f.FullName; Rel = [IO.Path]::Combine($into, $f.FullName.Substring($base.Length).TrimStart('\', '/')) }
        }
        return
    }
    # Shared libraries that belong beside GTA5.exe
    foreach ($n in 'LemonUI.RagePluginHook.dll', 'RAGENativeUI.dll') {
        $f = @(Get-ChildItem -LiteralPath $root -Recurse -File | Where-Object { $_.Name -eq $n })
        if ($f.Count -eq 1) { [pscustomobject]@{ From = $f[0].FullName; Rel = $n } }
    }
    $f = @(Get-ChildItem -LiteralPath $root -Recurse -File | Where-Object { $_.Name -eq 'LemonUI.SHVDN3.dll' })
    if ($f.Count -eq 1) { [pscustomobject]@{ From = $f[0].FullName; Rel = [IO.Path]::Combine('scripts', 'LemonUI.SHVDN3.dll') } }
}

# The real car names, read from the file list inside the pack. Nothing is changed.
# Returns nothing if the pack is encrypted.
function Initialize-Rpf {
    if (-not ('LspdfrKit.RpfNames' -as [type])) {
        Add-Type -TypeDefinition @'
using System; using System.Collections.Generic; using System.IO; using System.IO.Compression; using System.Text; using System.Text.RegularExpressions;
namespace LspdfrKit {
    public static class RpfNames {
        public static string[] Read(string path) {
            List<string> names = new List<string>();
            using (FileStream f = Open(path)) {
                byte[] h = new byte[16];
                foreach (long at in Heads(f)) {
                    f.Position = at; if (Fill(f, h) < 16) continue;
                    long count = BitConverter.ToUInt32(h, 4), len = BitConverter.ToUInt32(h, 8); uint enc = BitConverter.ToUInt32(h, 12);
                    if ((enc != 0x4E45504F && enc != 0) || count > 200000 || len > 8000000) continue;
                    f.Position = at + 16 + count * 16; byte[] n = new byte[len]; if (Fill(f, n) < len) continue;
                    foreach (string s in Encoding.ASCII.GetString(n).Split('\0')) if (s != "") names.Add(s.ToLowerInvariant());
                }
            }
            return names.ToArray();
        }
        static FileStream Open(string path) { return new FileStream(path, FileMode.Open, FileAccess.Read, FileShare.ReadWrite, 1 << 20); }
        static List<long> Heads(FileStream f) {
            byte[] buf = new byte[8 << 20]; long pos = 0; int got; List<long> heads = new List<long>();
            while ((got = Fill(f, buf)) > 0) {
                // Packs inside packs always start on a 512 byte step
                for (int i = 0; i + 16 <= got; i += 512) if (buf[i] == 0x37 && buf[i + 1] == 0x46 && buf[i + 2] == 0x50 && buf[i + 3] == 0x52) heads.Add(pos + i);
                pos += got;
            }
            return heads;
        }
        // The text of the small .meta files with these names: name, then text, one after the other
        public static string[] Metas(string path, string pattern) {
            List<string> found = new List<string>(); Regex want = new Regex(pattern, RegexOptions.IgnoreCase);
            using (FileStream f = Open(path)) {
                byte[] h = new byte[16];
                foreach (long at in Heads(f)) {
                    f.Position = at; if (Fill(f, h) < 16) continue;
                    long count = BitConverter.ToUInt32(h, 4), len = BitConverter.ToUInt32(h, 8); uint enc = BitConverter.ToUInt32(h, 12);
                    if ((enc != 0x4E45504F && enc != 0) || count > 200000 || len > 8000000) continue;
                    byte[] e = new byte[count * 16], n = new byte[len]; if (Fill(f, e) < e.Length || Fill(f, n) < len) continue;
                    for (int i = 0; i < count; i++) {
                        ulong a = BitConverter.ToUInt64(e, i * 16); uint size = BitConverter.ToUInt32(e, i * 16 + 8), locked = BitConverter.ToUInt32(e, i * 16 + 12);
                        // Folders and models have this bit pattern, plain files do not
                        if ((uint)(a >> 32) == 0x7FFFFF00 || (a >> 63) != 0 || locked != 0 || size > (16 << 20)) continue;
                        int s = (int)(a & 0xFFFF), z = s; while (z < n.Length && n[z] != 0) z++;
                        if (s >= n.Length) continue;
                        string name = Encoding.ASCII.GetString(n, s, z - s); if (!want.IsMatch(name)) continue;
                        int packed = (int)((a >> 16) & 0xFFFFFF); byte[] raw = new byte[packed == 0 ? (int)size : packed];
                        try {
                            f.Position = at + (long)((a >> 40) & 0xFFFFFF) * 512; if (Fill(f, raw) < raw.Length) continue;
                            if (packed != 0) using (DeflateStream d = new DeflateStream(new MemoryStream(raw), CompressionMode.Decompress)) using (MemoryStream o = new MemoryStream()) { d.CopyTo(o); raw = o.ToArray(); }
                            found.Add(name); found.Add(Encoding.UTF8.GetString(raw).TrimStart('\uFEFF'));
                        } catch (InvalidDataException) { }
                    }
                }
            }
            return found.ToArray();
        }
        static int Fill(Stream s, byte[] b) { int t = 0, r; while (t < b.Length && (r = s.Read(b, t, b.Length - t)) > 0) t += r; return t; }
    }
}
'@
    }
}
function Get-CarNames($rpf) {
    Initialize-Rpf
    $all = @([LspdfrKit.RpfNames]::Read($rpf))
    $tex = @{}; foreach ($n in $all) { if ($n -match '^(.+?)(\+hi)?\.ytd$') { $tex[$Matches[1]] = 1 } }
    # A car has a model and its own textures. Tuning parts only have a model.
    return @($all | Where-Object { $_ -match '\.yft$' -and $_ -notmatch '_hi\.yft$' } | ForEach-Object { $_ -replace '\.yft$', '' } | Where-Object { $tex.ContainsKey($_) } | Sort-Object -Unique)
}

# How each car in a pack drives, read from the pack. Nothing is changed.
function Get-CarHandling($rpf) {
    Initialize-Rpf
    $raw = @([LspdfrKit.RpfNames]::Metas($rpf, '^(vehicles|handling).*\.meta$')); $cars = @(); $own = @{}
    for ($i = 0; $i + 1 -lt $raw.Count; $i += 2) {
        try { $d = New-Object Xml.XmlDocument; $d.LoadXml($raw[$i + 1]) } catch { Write-Log "Could not read $($raw[$i]) in $rpf"; continue }
        foreach ($n in $d.SelectNodes('//Item[modelName and handlingId]')) { $cars += , @($n.SelectSingleNode('modelName').InnerText.Trim(), $n.SelectSingleNode('handlingId').InnerText.Trim()) }
        foreach ($n in $d.SelectNodes('//Item[handlingName]')) { $own[$n.SelectSingleNode('handlingName').InnerText.Trim()] = $n }
    }
    foreach ($c in $cars) {
        $n = $own[$c[1]]
        if (-not $n) { [pscustomobject]@{ Car = $c[0]; Handling = $c[1]; Own = $false; Notes = @() }; continue }
        $v = { param($k, $at = 'value') $x = $n.SelectSingleNode($k); $r = 0.0; if ($x) { [void][double]::TryParse($x.GetAttribute($at), [Globalization.NumberStyles]::Float, [Globalization.CultureInfo]::InvariantCulture, [ref]$r) }; [math]::Round($r, 3) }
        $o = [pscustomobject]@{ Car = $c[0]; Handling = $c[1]; Own = $true; Mass = (& $v 'fMass'); Front = (& $v 'fDriveBiasFront'); Power = (& $v 'fInitialDriveForce'); Top = (& $v 'fInitialDriveMaxFlatVel'); Drag = (& $v 'fInitialDragCoeff'); Brake = (& $v 'fBrakeForce')
            GripMax = (& $v 'fTractionCurveMax'); GripMin = (& $v 'fTractionCurveMin'); Suspension = (& $v 'fSuspensionForce'); Height = (& $v 'vecCentreOfMassOffset' 'z'); Notes = @() }
        # Wide limits: only what no police car should have
        if ($o.Mass -lt 1300 -or $o.Mass -gt 4500) { $o.Notes += 'weight' }
        if ($o.Top -gt 215) { $o.Notes += 'top speed very high' } elseif ($o.Top -lt 110) { $o.Notes += 'top speed low' }
        if ($o.Power -gt 0.42) { $o.Notes += 'takes off like a supercar' } elseif ($o.Power -lt 0.12) { $o.Notes += 'weak engine' }
        if ($o.Brake -gt 1.5) { $o.Notes += 'brakes too strong' } elseif ($o.Brake -lt 0.2) { $o.Notes += 'weak brakes' }
        if ($o.GripMin -gt $o.GripMax) { $o.Notes += 'grip numbers are swapped' } elseif ($o.GripMax -gt 3) { $o.Notes += 'sticks like on rails' } elseif ($o.GripMax -lt 1.1) { $o.Notes += 'very little grip' }
        if ([math]::Abs($o.Height) -gt 0.35) { $o.Notes += 'weight sits too high or low' }
        if ($o.Suspension -lt 0.8) { $o.Notes += 'suspension too soft' }
        $o
    }
}

# Add-on car packs: <pack>/dlc.rpf goes into the mods folder, ELS lighting files into ELS/pack_default.
function Get-CarPlan($dir) {
    $root = (Get-Item -LiteralPath $dir).FullName
    $short = { param($p) $p.Substring($root.Length).TrimStart('\', '/') }
    $files = @(Get-ChildItem -LiteralPath $root -Recurse -File)
    $dlc = @($files | Where-Object { $_.Name -eq 'dlc.rpf' -and $_.Directory.FullName -ne $root })
    $known = @()
    if (-not $dlc.Count) { return }
    foreach ($g in $dlc | Group-Object { $_.Directory.Name }) {
        $o = @($g.Group); $f = $o[(Pick "Which version of '$($g.Name)' do you want?" @($o | ForEach-Object { & $short $_.FullName }))]
        [pscustomobject]@{ From = $f.FullName; Rel = [IO.Path]::Combine('mods', 'update', 'x64', 'dlcpacks', $g.Name, 'dlc.rpf'); Pack = $g.Name; Model = $null }
        $known += @(Get-CarNames $f.FullName)
    }
    # The matching lighting files, minus those meant for the replacement version of the pack
    $vcf = @($files | Where-Object { $_.Extension -eq '.xml' -and (Get-Content -LiteralPath $_.FullName -Raw) -match '<vcfroot' })
    if ($known.Count) { $vcf = @($vcf | Where-Object { $known -contains $_.BaseName }) }
    else { $addon = @($vcf | Where-Object { (& $short $_.FullName) -notmatch 'replace' }); if ($addon.Count) { $vcf = $addon } }
    $byName = @($vcf | Group-Object Name)
    if ($byName | Where-Object { $_.Count -gt 1 }) {
        $sets = @($vcf | Group-Object { $_.Directory.FullName })
        $vcf = @($sets[(Pick 'Which lighting set do you want?' @($sets | ForEach-Object { & $short $_.Name }))].Group)
    }
    foreach ($f in $vcf) { [pscustomobject]@{ From = $f.FullName; Rel = [IO.Path]::Combine('ELS', 'pack_default', $f.Name); Pack = $null; Model = $null } }
    foreach ($n in $known) { [pscustomobject]@{ From = $null; Rel = $null; Pack = $null; Model = $n } }
}

# Adds cars next to the stock sheriff car in LSPDFR's own files, copying whatever format they already use.
function Add-ToGarage($file, $models) {
    $doc = New-Object Xml.XmlDocument; $doc.PreserveWhitespace = $true; $doc.Load($file)
    $leaves = @($doc.SelectNodes('//*[not(*)]'))
    $have = @($leaves | ForEach-Object { $_.InnerText.Trim().ToLower() })
    $anchors = @($leaves | Where-Object { $_.InnerText.Trim() -eq 'sheriff' -and $_.LocalName -match 'vehicle|model|description' })
    if (-not $anchors.Count) { throw "no sheriff car entry found in $(Split-Path $file -Leaf)" }
    $new = @($models | Where-Object { $have -notcontains $_.ToLower() })
    foreach ($a in $anchors) {
        $at = $a
        foreach ($m in $new) {
            $c = $a.CloneNode($true); $c.InnerText = $m
            if ($c.HasAttribute('name')) { $c.SetAttribute('name', $m) }
            $ws = $a.PreviousSibling
            [void]$a.ParentNode.InsertAfter($c, $at)
            if ($ws -and $ws.NodeType -match 'Whitespace') { [void]$a.ParentNode.InsertBefore($ws.CloneNode($true), $c) }
            $at = $c
        }
    }
    $doc.Save($file)
}

function Backup-File($game, $bk, $rel) {
    $src = Join-Path $game $rel; $dst = Join-Path (Join-Path $bk 'files') $rel
    if (Test-Path -LiteralPath $dst) { return }
    New-Item -ItemType Directory -Force (Split-Path $dst) | Out-Null
    # Finish the copy before naming it, so stopping halfway never leaves a broken backup
    Copy-Item -LiteralPath $src "$dst.partial" -Force
    Move-Item -LiteralPath "$dst.partial" $dst
}

if ($FindOnly) { return (Find-Game) }
if ($CarNames) { return @(Get-CarNames $CarNames) }
if ($CarHandling) { return @(Get-CarHandling $CarHandling) }

try {
    if (-not $GamePath) { $GamePath = Find-Game }
    if (-not $GamePath) { $GamePath = (Read-Host 'Paste the path of your GTA V folder (the one with GTA5.exe)').Trim('" ') }
    if (-not (Test-Path -LiteralPath (Join-Path $GamePath 'GTA5.exe'))) { throw "GTA5.exe is not in '$GamePath'. This kit is for GTA V Legacy, not Enhanced." }
    $GamePath = (Get-Item -LiteralPath $GamePath).FullName
    if (Get-Process GTA5, RAGEPluginHook -ErrorAction SilentlyContinue) { throw 'Close GTA V and RAGE Plugin Hook first.' }
    Say "GTA V folder: $GamePath" Cyan
    $bkRoot = Join-Path $GamePath '_LSPDFR_Kit_Backups'

    if ($Undo -or $UndoAll) { do {
        $last = Get-ChildItem -LiteralPath $bkRoot -Directory -ErrorAction SilentlyContinue | Where-Object { $_.Name -notlike '*-undone' } | Sort-Object Name | Select-Object -Last 1
        if (-not $last) { if ($UndoAll) { Say 'Everything is undone.' Green; return }; throw 'Nothing to undo.' }
        if (-not (Ask "Undo the install from $($last.Name)?")) { return }
        $addedList = Join-Path $last.FullName 'added.txt'
        if (Test-Path -LiteralPath $addedList) {
            foreach ($rel in Get-Content -LiteralPath $addedList -Encoding UTF8) {
                $t = Join-Path $GamePath $rel
                if ($rel -and (Test-Path -LiteralPath $t)) { Remove-Item -LiteralPath $t -Force }
            }
        }
        $files = Join-Path $last.FullName 'files'
        if (Test-Path -LiteralPath $files) {
            foreach ($f in Get-ChildItem -LiteralPath $files -Recurse -File | Where-Object { $_.Extension -ne '.partial' }) {
                $t = Join-Path $GamePath $f.FullName.Substring($files.Length).TrimStart('\', '/')
                New-Item -ItemType Directory -Force (Split-Path $t) | Out-Null
                Copy-Item -LiteralPath $f.FullName $t -Force
            }
        }
        Rename-Item -LiteralPath $last.FullName "$($last.Name)-undone"
        Say "Undid $($last.Name)" Green
    } while ($UndoAll); return }

    # The undo folders still in use, oldest first
    $sessions = { @(Get-ChildItem -LiteralPath $bkRoot -Directory -ErrorAction SilentlyContinue | Where-Object { $_.Name -notlike '*-undone' } | Sort-Object Name) }
    $lines = { param($d, $n) $f = Join-Path $d.FullName $n; if (Test-Path -LiteralPath $f) { Get-Content -LiteralPath $f -Encoding UTF8 } }

    # Takes one mod's files out again. Everything removed is backed up first, so Undo everything still works.
    if ($RemoveFiles) {
        $rels = @(); $others = @{}; $known = @{}; $packOf = @{}
        if ($RemovePack) {
            # The download this pack came from does not count as another mod. If all of it goes, so do all its lights.
            $dlc = @(foreach ($d in & $sessions) { & $lines $d 'mods.txt' }) | Where-Object { $_ -match 'dlc\.rpf$' } | ForEach-Object { $a, $rel = $_ -split "`t", 2; New-Object PSObject -Property @{ From = $a; Rel = $rel } }
            foreach ($g in $dlc | Group-Object From) { if (@($g.Group | Where-Object { $Also -contains $_.Rel }).Count) { $packOf[$g.Name] = -not @($g.Group | Where-Object { $Also -notcontains $_.Rel -and (Test-Path -LiteralPath (Join-Path $GamePath $_.Rel)) }).Count } }
        }
        foreach ($d in & $sessions) { foreach ($l in & $lines $d 'mods.txt') { $a, $rel = $l -split "`t", 2; if ($packOf.ContainsKey($a)) { if ($packOf[$a]) { $rels += $rel } } elseif ($a -match $Only) { $rels += $rel; $known[$a] = $true } else { $others[$rel] = $true } } }
        $tmp = New-TempFolder
        try {
            $n = 0
            foreach ($m in Get-ChildItem -LiteralPath $Source -Recurse -File | Where-Object { $_.Extension -in '.zip', '.rar', '.7z' -and $_.Name -match $Only }) {
                if ($known[$m.Name]) { continue }
                $n++; try { Expand-Mod $m (Join-Path $tmp "$n"); $rels += @(Get-Plan (Join-Path $tmp "$n") $m.Name | ForEach-Object { $_.Rel }) } catch { Write-Log "Could not read $($m.Name): $($_.Exception.Message)" }
            }
        } finally { Remove-TempFolder $tmp }
        # Windows sees Plugins\x and plugins/x as the same file, so each one counts once
        $seen = @{}; $once = { param($x) $k = $x -replace '/', '\'; if ($seen.ContainsKey($k)) { return $false }; $seen[$k] = $true; return $true }
        $rels = @($rels + $Also | Where-Object { $_ -and -not $shared.ContainsKey((Split-Path $_ -Leaf)) -and -not $others[$_] } | Where-Object { & $once $_ } | Where-Object { Test-Path -LiteralPath (Join-Path $GamePath $_) -PathType Leaf })
        if (-not $rels.Count) { Write-Log 'None of its plain files are in the game folder.'; return }
        $old = @(& $sessions | Where-Object { -not (Test-Path -LiteralPath (Join-Path $_.FullName 'removed.txt')) })
        $bk = Join-Path $bkRoot (Get-Date -Format 'yyyyMMdd-HHmmss-fff'); New-Item -ItemType Directory -Force $bk | Out-Null
        [IO.File]::WriteAllText((Join-Path $bk 'removed.txt'), $Only)
        $back = 0
        foreach ($rel in $rels) {
            $t = Join-Path $GamePath $rel; Backup-File $GamePath $bk $rel
            # The first install that touched a file knows whether it was there before
            $orig = $null
            foreach ($d in $old) {
                if (@(& $lines $d 'added.txt') -contains $rel) { break }
                $f = Join-Path (Join-Path $d.FullName 'files') $rel; if (Test-Path -LiteralPath $f) { $orig = $f; break }
            }
            if ($orig) { Copy-Item -LiteralPath $orig $t -Force; $back++ } else { Remove-Item -LiteralPath $t -Force }
            # Empty folders it leaves behind go too
            $dir = Split-Path $rel
            while ($dir -and $dir -notmatch '(?i)^(plugins([\\/]LSPDFR)?|scripts|lspdfr|ELS|mods)$' -and (Test-Path -LiteralPath (Join-Path $GamePath $dir)) -and -not @(Get-ChildItem -LiteralPath (Join-Path $GamePath $dir) -Force).Count) { Remove-Item -LiteralPath (Join-Path $GamePath $dir) -Force; $dir = Split-Path $dir }
        }
        Say "Removed $($rels.Count - $back) files$(if ($back) { ", and put back $back originals" })" Green; return
    }

    # Puts back the game files an OpenIV package changed, if nothing else has changed them since.
    # Exit codes: 3 means something newer is in the way, 4 means there is no record of it. -Check only looks.
    if ($Packages) {
        $undone = 0; $slash = { param($x) $x -replace '\\', '/' }; $groups = @($PackageRels | ForEach-Object { , @($_ -split '\|' | ForEach-Object { & $slash $_ }) }); $want = @($groups | ForEach-Object { $_ } | Select-Object -Unique)
        $touched = { param($d)
            $x = @(& $lines $d 'added.txt' | Where-Object { $_ } | ForEach-Object { & $slash $_ }); $root = Join-Path $d.FullName 'files'
            if (Test-Path -LiteralPath $root) { $x += @(Get-ChildItem -LiteralPath $root -Recurse -File | ForEach-Object { & $slash $_.FullName.Substring($root.Length).TrimStart('\', '/') }) }
            return , @($x | Select-Object -Unique) }
        $isMine = { param($d, $x)
            $label = @(& $lines $d 'oiv.txt'); if ($label.Count) { return $Packages -contains $label[0] }
            if ((Test-Path -LiteralPath (Join-Path $d.FullName 'mods.txt')) -or -not $x.Count) { return $false }
            # Older kits kept no name, so the files have to be exactly the ones one package changes
            foreach ($g in $groups) { if (-not (Compare-Object @($g | Select-Object -Unique) $x)) { return $true } }
            return $false }
        while ($true) {
            $hit = $null; $newer = @()
            $all = @(& $sessions); [array]::Reverse($all)
            foreach ($d in $all) { $x = & $touched $d; if (& $isMine $d $x) { $hit = $d; break }; if (@($x | Where-Object { $want -contains $_ }).Count) { $l = @(& $lines $d 'oiv.txt'); $newer += $(if ($l.Count) { $l[0] -replace '\.oiv$', '' } else { "something added $($d.Name -replace '^(\d{4})(\d\d)(\d\d)-(\d\d)(\d\d).*', '$1-$2-$3 at $4:$5')" }) } }
            $global:KitNewer = $newer; $global:KitUndone = $undone
            if ($Check) { exit $(if (-not $hit) { 4 } elseif ($newer.Count) { 3 } else { 0 }) }
            if (-not $hit) { if ($undone) { Say 'Put the game files back as they were before it.' Green; return }; exit 4 }
            if ($newer.Count -and $Quiet) { exit 3 }
            if ($newer.Count) { Say "Changed the same game files later: $($newer -join ', ')" Yellow; exit 3 }
            foreach ($rel in & $lines $hit 'added.txt') {
                $t = Join-Path $GamePath $rel; if (-not $rel -or -not (Test-Path -LiteralPath $t)) { continue }
                Remove-Item -LiteralPath $t -Force; $dir = Split-Path $t
                if ($rel -match 'dlcpacks' -and -not @(Get-ChildItem -LiteralPath $dir -Force).Count) { Remove-Item -LiteralPath $dir -Force }
            }
            $root = Join-Path $hit.FullName 'files'
            if (Test-Path -LiteralPath $root) { foreach ($f in Get-ChildItem -LiteralPath $root -Recurse -File | Where-Object { $_.Extension -ne '.partial' }) { $t = Join-Path $GamePath $f.FullName.Substring($root.Length).TrimStart('\', '/'); New-Item -ItemType Directory -Force (Split-Path $t) | Out-Null; Copy-Item -LiteralPath $f.FullName $t -Force } }
            Rename-Item -LiteralPath $hit.FullName "$($hit.Name)-undone"; $undone++
        }
    }

    if ($Track) {
        # Something else (OpenIV) is about to change these files. Keep what undo needs.
        $bk = Join-Path $bkRoot (Get-Date -Format 'yyyyMMdd-HHmmss-fff'); New-Item -ItemType Directory -Force $bk | Out-Null
        if ($TrackName) { [IO.File]::WriteAllText((Join-Path $bk 'oiv.txt'), $TrackName) }
        foreach ($rel in $Track) {
            if (Test-Path -LiteralPath (Join-Path $GamePath $rel)) { Say "Backing up $rel..."; Backup-File $GamePath $bk $rel }
            else { Add-Content -LiteralPath (Join-Path $bk 'added.txt') -Value $rel -Encoding UTF8 }
        }
        return
    }

    if ($Disable) {
        # Turns off matching plugins by moving the .dll to a backup. Settings files stay put.
        $dir = [IO.Path]::Combine($GamePath, 'plugins', 'LSPDFR'); $bk = Join-Path $bkRoot (Get-Date -Format 'yyyyMMdd-HHmmss-fff')
        foreach ($f in @(Get-ChildItem -LiteralPath $dir -File -Filter '*.dll' | Where-Object { $_.BaseName -match $Disable })) {
            Backup-File $GamePath $bk ([IO.Path]::Combine('plugins', 'LSPDFR', $f.Name)); Remove-Item -LiteralPath $f.FullName -Force
            Say "Turned off $($f.Name)" Green
        }
        return
    }

    if ($Garage -or $ResetGarage) {
        $data = [IO.Path]::Combine('lspdfr', 'data'); $bk = Join-Path $bkRoot (Get-Date -Format 'yyyyMMdd-HHmmss-fff')
        New-Item -ItemType Directory -Force $bk | Out-Null
        foreach ($n in 'agency.xml', 'duty_selection.xml') {
            $rel = Join-Path $data $n; $t = Join-Path $GamePath $rel
            if (-not (Test-Path -LiteralPath $t)) { throw "$rel is missing" }
            Backup-File $GamePath $bk $rel
            if ($ResetGarage) {
                # Start from the file as it was before this kit first changed it
                $first = Get-ChildItem -LiteralPath $bkRoot -Directory | Where-Object { $_.Name -notlike '*-undone' } | Sort-Object Name | ForEach-Object { Join-Path (Join-Path $_.FullName 'files') $rel } | Where-Object { Test-Path -LiteralPath $_ } | Select-Object -First 1
                if ($first) { Copy-Item -LiteralPath $first $t -Force }
            }
            if ($Garage) { Add-ToGarage $t $Garage }
        }
        if (-not $Garage) { return }
        Say "Added $($Garage.Count) cars to the LSPDFR garage" Green; return
    }

    $order = 'lspdfr_|lspd.?first', 'scripthookv(?!dotnet)|script.?hook.?v_', '\bels\b|emergency.?light', 'heap.?adjust|gameconfig', 'packfile', 'ragenativeui', 'lemonui', 'damage.?track', 'policing.?redefined', 'callout.?interface', 'mdt.?pro'
    $mods = @(Get-ChildItem -LiteralPath $Source -File | Where-Object { $_.Extension -in '.zip', '.rar', '.7z' -and (-not $Only -or $_.Name -match $Only) } | Sort-Object @{ Expression = {
        for ($i = 0; $i -lt $order.Count; $i++) { if ($_.Name -match $order[$i]) { return $i } }; return 99 } }, Name)
    if ($mods.Count -eq 0) { throw "No .zip, .rar or .7z files in $Source" }
    Say "`nWill install, in this order:"; $mods | ForEach-Object { Say "  $($_.Name)" }
    if (-not (Ask "`nContinue?")) { return }

    if ($Cars) {
        if (-not (Test-Path -LiteralPath (Join-Path $GamePath 'OpenIV.asi'))) {
            throw 'Install OpenIV first (openiv.com), then in OpenIV use Tools > ASI Manager to install ASI Loader and OpenIV.ASI.'
        }
    }

    $bk = Join-Path $bkRoot (Get-Date -Format 'yyyyMMdd-HHmmss-fff')
    New-Item -ItemType Directory -Force $bk | Out-Null
    $tmp = New-TempFolder
    $manual = @(); $packs = @(); $models = @(); $addedFile = Join-Path $bk 'added.txt'
    try {
        $n = 0
        foreach ($m in $mods) {
            $n++; $x = Join-Path $tmp "$n"
            try {
                Expand-Mod $m $x
                if ($Cars) { $plan = @(Get-CarPlan $x) } else { $plan = @(Get-Plan $x $m.Name) }
            } catch { $manual += "$($m.Name): $($_.Exception.Message)"; continue }
            if ($plan.Count -eq 0 -and -not $Cars -and @(Get-ChildItem -LiteralPath $x -Recurse -File -Filter '*.oiv').Count) { Say "$($m.Name): OpenIV installs this one next"; continue }
            if ($plan.Count -eq 0) {
                $inside = @(Get-ChildItem -LiteralPath $x -Recurse -File | Select-Object -First 12 | ForEach-Object { $_.FullName.Substring($x.Length).TrimStart('\', '/') })
                $manual += "$($m.Name): layout not recognized, follow its own instructions. Inside: $($inside -join ', ')"; continue
            }
            # Two loaders at once would start every script twice
            if (@($plan | Where-Object { $_.Rel -eq 'ScriptHookVDotNet-Loader.asi' }).Count) {
                $t = Join-Path $GamePath 'ScriptHookVDotNet.asi'
                if (Test-Path -LiteralPath $t) { Backup-File $GamePath $bk 'ScriptHookVDotNet.asi'; Remove-Item -LiteralPath $t -Force }
            }
            if ($OnlyRel) { $plan = @($plan | Where-Object { $_.Rel -match $OnlyRel }) }
            if ($LightsOnly) {
                # Take out lighting files from this pack that belong to other cars
                $want = @($plan | Where-Object { $_.Rel -and -not $_.Pack } | ForEach-Object { Split-Path $_.Rel -Leaf })
                foreach ($v in Get-ChildItem -LiteralPath $x -Recurse -File -Filter '*.xml' | Where-Object { $want -notcontains $_.Name }) {
                    $rel = [IO.Path]::Combine('ELS', 'pack_default', $v.Name); $t = Join-Path $GamePath $rel
                    if ((Test-Path -LiteralPath $t) -and (Get-FileHash -LiteralPath $t).Hash -eq (Get-FileHash -LiteralPath $v.FullName).Hash) { Backup-File $GamePath $bk $rel; Remove-Item -LiteralPath $t -Force }
                }
                $plan = @($plan | Where-Object { -not $_.Pack })
            }
            foreach ($p in $plan) {
                if ($p.Pack) { $packs += $p.Pack }; if ($p.Model) { $models += $p.Model; continue }
                $leaf = Split-Path $p.Rel -Leaf
                if ($shared[$leaf]) { $p.Rel = $shared[$leaf] }
                $t = Join-Path $GamePath $p.Rel
                if ($shared.ContainsKey($leaf) -and (Test-Path -LiteralPath $t) -and (Get-FileVer $p.From) -lt (Get-FileVer $t)) { Say "  Kept your newer $leaf ($(Get-FileVer $t))"; continue }
                if ($KeepIni -and $t -match '\.ini$' -and (Test-Path -LiteralPath $t)) { continue }
                if (Test-Path -LiteralPath $t) {
                    $known = (Test-Path -LiteralPath $addedFile) -and (@(Get-Content -LiteralPath $addedFile -Encoding UTF8) -contains $p.Rel)
                    if (-not $known) { Backup-File $GamePath $bk $p.Rel }
                } else {
                    New-Item -ItemType Directory -Force (Split-Path $t) | Out-Null
                    Add-Content -LiteralPath $addedFile -Value $p.Rel -Encoding UTF8
                }
                Copy-Item -LiteralPath $p.From $t -Force
                Add-Content -LiteralPath (Join-Path $bk 'mods.txt') -Value "$($m.Name)`t$($p.Rel)" -Encoding UTF8
                if (Get-Command Unblock-File -ErrorAction SilentlyContinue) { try { Unblock-File -LiteralPath $t } catch {} }
            }
            Say "Installed $($m.Name) ($($plan.Count) files)" Green
        }
    } finally { Remove-TempFolder $tmp }

    if ($Cars) {
        if ($packs.Count -and -not $LightsOnly) {
            [IO.File]::WriteAllText((Join-Path $bk 'oiv.txt'), "Car pack $(@($packs | Select-Object -Unique) -join ', ')")
            # OpenIV edits this copy next, so make sure undo can put it back
            $rel = [IO.Path]::Combine('mods', 'update', 'update.rpf'); $copy = Join-Path $GamePath $rel
            if (Test-Path -LiteralPath $copy) { Say 'Backing up mods\update\update.rpf (large file)...'; Backup-File $GamePath $bk $rel }
            else {
                Say 'Copying update.rpf into the mods folder (large file)...'
                New-Item -ItemType Directory -Force (Split-Path $copy) | Out-Null
                Copy-Item -LiteralPath ([IO.Path]::Combine($GamePath, 'update', 'update.rpf')) "$copy.partial" -Force
                Add-Content -LiteralPath $addedFile -Value $rel -Encoding UTF8
                Move-Item -LiteralPath "$copy.partial" $copy
            }
        }
        @{ GamePath = $GamePath; Packs = @($packs | Select-Object -Unique); Models = @($models | Select-Object -Unique) } |
            ConvertTo-Json | Set-Content -LiteralPath (Join-Path $KitRoot 'cars-result.json') -Encoding UTF8
        if ($manual.Count) { Say "`nNeeds installing by hand:" Yellow; $manual | ForEach-Object { Say "  $_" Yellow }; exit 2 }
        return
    }

    $lp = Join-Path (Join-Path $GamePath 'plugins') 'LSPDFR'
    if (Test-Path -LiteralPath (Join-Path $lp 'PolicingRedefined.dll')) {
        foreach ($c in 'StopThePed.dll', 'UltimateBackup.dll', 'CompuLite.dll') {
            $f = Join-Path $lp $c
            if ((Test-Path -LiteralPath $f) -and (Ask "$c conflicts with Policing Redefined. Remove it (a backup is kept)?")) {
                Backup-File $GamePath $bk ([IO.Path]::Combine('plugins', 'LSPDFR', $c)); Remove-Item -LiteralPath $f -Force
            }
        }
    }

    if ((Test-Path -LiteralPath (Join-Path $lp 'PolicingRedefined.dll')) -eq $false) { return }
    Say "`nCheck:" Cyan
    $checks = [ordered]@{
        'RAGE Plugin Hook' = 'RAGEPluginHook.exe'; 'LSPDFR' = 'plugins/LSPD First Response.dll'
        'Damage Tracker' = 'plugins/DamageTrackingFramework.dll'; 'Policing Redefined' = 'plugins/LSPDFR/PolicingRedefined.dll'; 'CommonDataFramework' = 'plugins/LSPDFR/CommonDataFramework.dll'
        'LemonUI' = 'LemonUI.RagePluginHook.dll'; 'MDT Pro' = 'plugins/LSPDFR/MDTPro.dll' }
    foreach ($k in $checks.Keys) {
        $found = Test-Path -LiteralPath (Join-Path $GamePath $checks[$k])
        if ($k -eq 'LemonUI' -and (Test-Path -LiteralPath (Join-Path $lp $checks[$k]))) { $found = $true }
        if ($k -eq 'Damage Tracker' -and (Test-Path -LiteralPath (Join-Path $GamePath 'plugins/DamageTrackerFramework.dll'))) { $found = $true }
        if ($found) { Say "  OK       $k" Green } else { Say "  not yet  $k" Yellow }
    }
    if ($manual.Count) { Say "`nNeeds installing by hand:" Yellow; $manual | ForEach-Object { Say "  $_" Yellow }; exit 2 }
} catch { Say "`nStopped: $($_.Exception.Message)" Red; Write-Log "DETAILS: $($_.Exception.GetType().FullName)`r`n$($_.ScriptStackTrace)"; exit 1 }

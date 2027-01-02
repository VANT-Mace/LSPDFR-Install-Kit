# Puts everything useful for troubleshooting in one text file on the desktop.
# Never copies settings files, and hides API keys, names, emails and IP addresses.
param([string]$GamePath, [string]$OutFolder)
. (Join-Path $PSScriptRoot 'Common.ps1')
$ErrorActionPreference = 'Continue'
$out = New-Object Text.StringBuilder
function Add-Text($t) { [void]$out.AppendLine("$t") }
function Add-Title($t) { Add-Text ''; Add-Text ('=' * 70); Add-Text $t; Add-Text ('=' * 70) }

function Hide-Private($t) {
    $t = $t -replace 'AIza[0-9A-Za-z_\-]{10,}', '[API KEY HIDDEN]' -replace '\b(gsk|sk|xai|pk)[_-][0-9A-Za-z_\-]{10,}', '[API KEY HIDDEN]'
    $t = $t -replace '(?im)((?:api[_ -]?key|token|secret|password)\w*\s*["'']?\s*[=:]\s*["'']?)[^\s"'',;]{6,}', '$1[HIDDEN]'
    $t = $t -replace '[\w.+-]+@[\w-]+\.[\w.-]+', '[EMAIL HIDDEN]'
    $t = $t -replace '(?i)([a-z]:\\+users\\+)[^\\\r\n"]+', '$1[USER]'
    # Leaves version numbers alone: only addresses with a port, or home network addresses
    $t = $t -replace '\b(192\.168|10\.\d{1,3}|172\.(1[6-9]|2\d|3[01]))\.\d{1,3}\.\d{1,3}\b', '[IP HIDDEN]' -replace '\b(?!127\.0\.0\.1)\d{1,3}(\.\d{1,3}){3}(?=:\d{2,5}\b)', '[IP HIDDEN]'
    foreach ($n in $env:USERNAME, $env:COMPUTERNAME) { if ($n -and $n.Length -ge 3) { $t = [regex]::Replace($t, '(?i)(?<![\w])' + [regex]::Escape($n) + '(?![\w])', '[NAME]') } }
    return $t
}

# Reads the start and end of a log, even while the game has it open
function Read-Log($path, $max = 200000) {
    $fs = New-Object IO.FileStream $path, 'Open', 'Read', 'ReadWrite'
    try { $r = New-Object IO.StreamReader $fs; $t = $r.ReadToEnd() } finally { $fs.Dispose() }
    if ($t.Length -le $max) { return $t }
    $head = [int]($max / 4)
    return $t.Substring(0, $head) + "`r`n`r`n[... $($t.Length - $max) characters left out ...]`r`n`r`n" + $t.Substring($t.Length - ($max - $head))
}

function Add-Log($title, $path) {
    if (-not (Test-Path -LiteralPath $path)) { $script:absent += $title; return }
    try { Add-Title "$title  (last changed $((Get-Item -LiteralPath $path).LastWriteTime.ToString('yyyy-MM-dd HH:mm')))"; Add-Text (Read-Log $path); $script:found += $title }
    catch { Add-Text "Could not read it: $($_.Exception.Message)" }
}

$absent = @(); $found = @()
Say 'Collecting information...' Cyan
Add-Text "LSPDFR SETUP KIT LOG   $(Get-Date -Format 'yyyy-MM-dd HH:mm')"
Add-Title 'Computer'
Add-Text "Windows: $([Environment]::OSVersion.VersionString)   PowerShell: $($PSVersionTable.PSVersion)"
try {
    Get-CimInstance Win32_VideoController -ErrorAction Stop | ForEach-Object { Add-Text "Graphics: $($_.Name)  driver $($_.DriverVersion)" }
    Get-CimInstance Win32_Processor -ErrorAction Stop | ForEach-Object { Add-Text "Processor: $($_.Name)" }
    Add-Text "Memory: $([math]::Round((Get-CimInstance Win32_ComputerSystem -ErrorAction Stop).TotalPhysicalMemory / 1GB)) GB"
} catch { Add-Text 'Hardware details not available.' }

Add-Title 'Kit progress'
$p = Join-Path $KitRoot 'progress.txt'
if (Test-Path -LiteralPath $p) { Get-Content -LiteralPath $p | ForEach-Object { Add-Text "done: $_" } } else { Add-Text 'Nothing finished yet.' }
$dl = $Store
Add-Text "Downloads folder: $(if ($Custom) { $Custom } else { 'normal' })"
foreach ($r in @($KitRoot, $Room, [IO.Path]::GetTempPath()) | ForEach-Object { [IO.Path]::GetPathRoot($_) } | Select-Object -Unique) { try { Add-Text ("Free space on {0} {1:N0} GB" -f $r, ((New-Object IO.DriveInfo $r).AvailableFreeSpace / 1GB)) } catch {} }
if (Test-Path -LiteralPath $dl) { Get-ChildItem -LiteralPath $dl -Recurse -File | ForEach-Object { Add-Text ("downloaded: {0}\{1}  {2:N0} KB" -f $_.Directory.Name, $_.Name, ($_.Length / 1KB)) } }

$ok = $GamePath -and (Test-Path -LiteralPath (Join-Path $GamePath 'GTA5.exe'))
Add-Title 'Game'
if ($ok) {
    Add-Text "Folder: $GamePath"
    Add-Text "GTA5.exe version: $((Get-Item -LiteralPath (Join-Path $GamePath 'GTA5.exe')).VersionInfo.FileVersion)"
    try { Add-Text ("Free space: {0:N0} GB" -f ((New-Object IO.DriveInfo ([IO.Path]::GetPathRoot($GamePath))).AvailableFreeSpace / 1GB)) } catch {}
    $row = { param($f, $name) "{0}  {1:N0} KB  {2}  v{3}" -f $name, ($f.Length / 1KB), $f.LastWriteTime.ToString('yyyy-MM-dd'), $f.VersionInfo.FileVersion }
    Add-Text "`r`nMod files beside the game:"
    Get-ChildItem -LiteralPath $GamePath -File | Where-Object { '.asi', '.dll', '.ini' -contains $_.Extension -or $_.Name -eq 'RAGEPluginHook.exe' } | ForEach-Object { Add-Text ('  ' + (& $row $_ $_.Name)) }
    foreach ($d in 'plugins', 'scripts', 'ELS', [IO.Path]::Combine('mods', 'update')) {
        $full = Join-Path $GamePath $d; if (-not (Test-Path -LiteralPath $full)) { continue }
        Add-Text "`r`n${d}:"
        Get-ChildItem -LiteralPath $full -Recurse -File | Where-Object { '.dll', '.ini', '.xml', '.cs', '.asi', '.rpf' -contains $_.Extension } | Select-Object -First 400 |
            ForEach-Object { Add-Text ('  ' + (& $row $_ $_.FullName.Substring($full.Length).TrimStart('\', '/'))) }
    }
} else { Add-Text 'GTA V folder not found.' }

if ($ok) {
    $packs = [IO.Path]::Combine($GamePath, 'mods', 'update', 'x64', 'dlcpacks')
    if (Test-Path -LiteralPath $packs) {
        Add-Title 'How the added police cars drive'
        foreach ($d in Get-ChildItem -LiteralPath $packs -Directory | Where-Object { $_.Name -notmatch '^(mp|patchday|patch\d|patch2day|spupgrade|nve(_|$)|simplehud$)|eup|forest' -and (Test-Path -LiteralPath (Join-Path $_.FullName 'dlc.rpf')) }) {
            Add-Text "$($d.Name):"
            try {
                $cars = @(& (Join-Path $PSScriptRoot 'Install-LSPDFR.ps1') -CarHandling (Join-Path $d.FullName 'dlc.rpf'))
                if ($cars.Count) { foreach ($c in $cars) { Add-Text "  $(Format-Handling $c)" } } else { Add-Text '  could not be read' }
            } catch { Add-Text "  could not be read: $($_.Exception.Message)" }
        }
    }
}

Add-Title 'Recent game crashes recorded by Windows'
try {
    $ev = @(Get-WinEvent -FilterHashtable @{ LogName = 'Application'; ProviderName = 'Application Error'; StartTime = (Get-Date).AddDays(-7) } -ErrorAction Stop |
        Where-Object { $_.Message -match 'GTA5|RAGEPluginHook' } | Select-Object -First 5)
    if ($ev.Count) { $ev | ForEach-Object { Add-Text "$($_.TimeCreated)`r`n$($_.Message)`r`n" } } else { Add-Text 'None in the last 7 days.' }
} catch { Add-Text 'None found.' }

Add-Log 'Setup kit log' (Join-Path $KitRoot 'setup.log')
if ($ok) {
    foreach ($n in 'RagePluginHook.log', 'ScriptHookV.log', 'ScriptHookVDotNet.log', 'asiloader.log', 'ELS.log', 'OpenIV.log', 'PackfileLimitAdjuster.log', 'SimpleHUD.log', 'AddonSpawner\AddonSpawner.log', 'menyooLog.txt') { Add-Log $n (Join-Path $GamePath $n) }
    # Graphics settings, for when the game looks wrong
    Add-Log 'Game graphics settings' ([IO.Path]::Combine([Environment]::GetFolderPath('MyDocuments'), 'Rockstar Games', 'GTA V', 'settings.xml'))
    foreach ($n in 'ResourceAdjuster.ini', 'HeapAdjuster.ini', 'ReShade.ini', 'NVE.ini', 'dxgi.log', 'ReShade.log') { if (Test-Path -LiteralPath (Join-Path $GamePath $n)) { Add-Log $n (Join-Path $GamePath $n) } }
    # Logs written by plugins, newest first
    $lp = Join-Path $GamePath 'plugins'
    if (Test-Path -LiteralPath $lp) {
        Get-ChildItem -LiteralPath $lp -Recurse -File -Filter '*.log' | Sort-Object LastWriteTime -Descending | Select-Object -First 6 | ForEach-Object { Add-Log $_.Name $_.FullName }
    }
}
if ($absent.Count) { Add-Title 'Not there (normal if you have not played yet)'; Add-Text ($absent -join ', ') }

if (-not $OutFolder) { $OutFolder = [Environment]::GetFolderPath('Desktop') }
if (-not $OutFolder -or -not (Test-Path -LiteralPath $OutFolder)) { $OutFolder = $KitRoot }
$file = Join-Path $OutFolder 'LSPDFR-log.txt'
try {
    [IO.File]::WriteAllText($file, (Hide-Private $out.ToString()), (New-Object Text.UTF8Encoding $true))
} catch { Say "Could not save the log: $($_.Exception.Message)" Red; exit 1 }
if ($found.Count) { Say "Included: $($found -join ', ')" }
if ($absent.Count) { Say "Not there yet: $($absent -join ', ')" }
Say "`nSaved LSPDFR-log.txt ($([math]::Ceiling((Get-Item -LiteralPath $file).Length / 1KB)) KB)" Green
Say $file
Say 'API keys, your Windows name, emails and most IP addresses are hidden. Look it over before you share it.' Yellow
if (-not $env:LSPDFR_KIT_TEST_ARGS) { try { Start-Process explorer.exe "/select,`"$file`"" } catch {} }

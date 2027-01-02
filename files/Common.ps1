# Shared by Setup.ps1 and Install-LSPDFR.ps1. In the window, messages and questions
# go through stdout/stdin as marked lines; in a console they are ordinary text.
# The scripts live in the files folder; downloads and progress sit beside it
$KitRoot = if ((Split-Path $PSScriptRoot -Leaf) -eq 'files') { Split-Path $PSScriptRoot -Parent } else { $PSScriptRoot }
$script:InWindow = $env:LSPDFR_KIT_WINDOW -eq '1'
if ($script:InWindow) {
    $u8 = New-Object Text.UTF8Encoding $false
    try { [Console]::OutputEncoding = $u8 } catch {}
}
# Where downloads are kept and unpacked. downloads.txt holds a folder you picked; without it, things stay in the normal places.
# Store is the kept downloads, Room is for OpenIV packages.
$script:FolderFile = Join-Path $KitRoot 'downloads.txt'
function Set-Store($folder) {
    $script:Custom = $folder
    $script:Store = if ($folder) { [IO.Path]::Combine($folder, 'Kit downloads') } else { Join-Path $KitRoot 'Downloads' }
    $script:Room = if ($folder) { $folder } else { $KitRoot }
}
Set-Store $(try { [IO.File]::ReadAllText($script:FolderFile).Trim() } catch { '' })
# Everything shown is also kept in setup.log, for the log button
$script:LogFile = Join-Path $KitRoot 'setup.log'
function Write-Log($t) {
    try {
        if ((Test-Path -LiteralPath $script:LogFile) -and (Get-Item -LiteralPath $script:LogFile).Length -gt 2MB) { Move-Item -LiteralPath $script:LogFile "$($script:LogFile).old" -Force }
        [IO.File]::AppendAllText($script:LogFile, "$(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')  $("$t".Trim())`r`n")
    } catch {}
}
function Send-Line($parts) {
    $clean = @($parts | ForEach-Object { ("$_" -replace "`t", ' ') -replace "`r?`n", '\n' })
    [Console]::Out.WriteLine('@@' + ($clean -join "`t")); [Console]::Out.Flush()
}
function Say($t, $c = 'Gray') { Write-Log $t; if ($script:InWindow) { Send-Line @('SAY', $c, $t) } else { Write-Host $t -ForegroundColor $c } }
function Get-Answer {
    $a = [Console]::In.ReadLine()
    if ($null -eq $a) { throw 'The window was closed.' }
    return $a.Trim()
}
function Ask-YesNo($q) {
    if ($script:InWindow) { Send-Line @('ASK', 'yesno', $q); $yes = (Get-Answer) -eq 'y' }
    else { $yes = (Read-Host "$q (y/n)") -match '^\s*y' }
    Write-Log "Asked: $q  Answer: $(if ($yes) { 'yes' } else { 'no' })"
    return $yes
}
function Ask-Continue($q) {
    if ($script:InWindow) { Send-Line @('ASK', 'ok', $q); [void](Get-Answer) } else { [void](Read-Host $q) }
}
function Ask-Choice($title, $options) {
    if ($script:InWindow) { Send-Line (@('ASK', 'choice', $title) + @($options)); return [int](Get-Answer) }
    Say "`n$title" Cyan
    for ($i = 0; $i -lt $options.Count; $i++) { Say "  $($i + 1)  $($options[$i])" }
    while ($true) { $a = 0; if ([int]::TryParse((Read-Host "Pick 1-$($options.Count)"), [ref]$a) -and $a -ge 1 -and $a -le $options.Count) { return $a - 1 } }
}
function Ask-Many($title, $options) {
    # Returns the indexes picked, possibly none
    if ($script:InWindow) { Send-Line (@('ASK', 'multi', $title) + @($options)); $a = Get-Answer }
    else {
        Say "`n$title" Cyan
        for ($i = 0; $i -lt $options.Count; $i++) { Say "  $($i + 1)  $($options[$i])" }
        $a = (@((Read-Host 'Numbers separated by commas') -split ',' | ForEach-Object { $n = 0; if ([int]::TryParse($_.Trim(), [ref]$n)) { $n - 1 } })) -join ','
    }
    return @($a -split ',' | Where-Object { $_ -match '^\d+$' -and [int]$_ -lt $options.Count } | ForEach-Object { [int]$_ } | Select-Object -Unique)
}
# Like Ask-Many, but with a button for everything
function Ask-Updates($title, $options) {
    if ($script:InWindow) { Send-Line (@('ASK', 'update', $title) + @($options)); $a = Get-Answer }
    else {
        Say "`n$title" Cyan
        for ($i = 0; $i -lt $options.Count; $i++) { Say "  $($i + 1)  $($options[$i])" }
        $a = Read-Host "Numbers separated by commas, or 'all', or Enter for none"
        if ($a -notmatch '(?i)^\s*all') { $a = (@($a -split ',' | ForEach-Object { $n = 0; if ([int]::TryParse($_.Trim(), [ref]$n)) { $n - 1 } })) -join ',' }
    }
    if ($a -match '(?i)^\s*all') { return @(0..($options.Count - 1)) }
    return @($a -split ',' | Where-Object { $_ -match '^\d+$' -and [int]$_ -lt $options.Count } | ForEach-Object { [int]$_ } | Select-Object -Unique)
}
# Windows PowerShell stops at 260 characters, and some mods have very long names inside, so temp folders are kept short
# One line about how a car drives, for the screen and the log file
function Format-Handling($c) {
    if (-not $c.Own) { return "$($c.Car): uses the game's own '$($c.Handling)' handling" }
    $drive = if ($c.Front -le 0.05) { 'rear-wheel' } elseif ($c.Front -ge 0.95) { 'front-wheel' } else { "all-wheel, $([int]($c.Front * 100))% front" }
    $t = "$($c.Car): own handling '$($c.Handling)', $($c.Mass) kg, $drive, power $($c.Power), top $($c.Top), drag $($c.Drag), brakes $($c.Brake), grip $($c.GripMax)/$($c.GripMin), suspension $($c.Suspension), weight height $($c.Height)"
    if ($c.Notes.Count) { $t += ". CHECK: $($c.Notes -join ', ')" }
    return $t
}
function New-TempFolder {
    $in = if ($Custom -and (Test-Path -LiteralPath $Custom)) { $Custom } else { [IO.Path]::GetTempPath() }
    $d = Join-Path $in ('lk' + [guid]::NewGuid().ToString('N').Substring(0, 6)); New-Item -ItemType Directory $d | Out-Null; return $d
}
# Leftover temp files are never a reason to stop
function Remove-TempFolder($d) {
    if (-not $d -or -not (Test-Path -LiteralPath $d)) { return }
    try { Remove-Item -LiteralPath $d -Recurse -Force -ErrorAction Stop } catch {
        try { & "$env:SystemRoot\System32\cmd.exe" /c rd /s /q "\\?\$d" 2>$null | Out-Null } catch {}
        if (Test-Path -LiteralPath $d) { Write-Log "Could not remove temp folder $d" }
    }
}
$script:SkipFile = Join-Path $KitRoot 'skip.flag'
function Start-Waiting($what) { if (Test-Path -LiteralPath $script:SkipFile) { Remove-Item -LiteralPath $script:SkipFile }; if ($script:InWindow) { Send-Line @('WAIT', $what) } }
function Stop-Waiting { if ($script:InWindow) { Send-Line @('ENDWAIT') } }
function Test-Skip {
    if ($script:InWindow) {
        if (Test-Path -LiteralPath $script:SkipFile) { Remove-Item -LiteralPath $script:SkipFile; return $true }
        return $false
    }
    try { return ([Console]::KeyAvailable -and [Console]::ReadKey($true).Key -eq 'S') } catch { return $false }
}

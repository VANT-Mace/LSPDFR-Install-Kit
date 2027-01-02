# Pulls what can be pulled directly (GitHub), opens the official page for the rest,
# picks up each file when your browser finishes, then runs the installer.
param([ValidateSet('', '1', '2', '3', '4', '5', '6', '7', '8', '9', '10', '11', '12', '13', '14', '15', '16', '17', '18', '19', '20', '21')][string]$Stage = '', [ValidateSet('', '1', '2')][string]$VoiceMod = '', [string]$GamePath, [string]$WatchFolder, [string]$DownloadsTo, [switch]$NoBrowser, [int]$TimeoutMinutes = 20)
$ErrorActionPreference = 'Stop'; $ProgressPreference = 'SilentlyContinue'
try { [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12 } catch {}
$lc = 'https://www.lcpdfr.com/downloads/gta5mods'
$core = @{ Name = 'LSPDFR'; Folder = '1-LSPDFR'; Mods = @(
    @{ Name = 'LSPD First Response'; Match = '^(?!.*(kit|log|keys|pursuit|radar|callouts|chatter|door|siren|sound|mtfo)).*(lspdfr|lspd.?first)'; Page = "$lc/g17media/7792-lspd-first-response/"; Tip = 'Choose LEGACY, MANUAL INSTALL.' }) }
$plugins = @{ Name = 'Plugins and CAD'; Folder = '2-Plugins'; Mods = @(
    @{ Name = 'LemonUI'; Match = 'lemonui'; Repo = 'LemonUIbyLemon/LemonUI'; Tag = 'v2.2'; Page = 'https://github.com/LemonUIbyLemon/LemonUI/releases/tag/v2.2' },
    @{ Name = 'MDT Pro (CAD)'; Match = 'mdt.?pro'; Repo = 'stocky789/MDT-Pro'; Page = 'https://github.com/stocky789/MDT-Pro/releases/latest' },
    @{ Name = 'Policing Redefined'; Match = '^(?!.*dispatch).*policing.?redefined'; Page = "$lc/scripts/52191-policing-redefined/" },
    @{ Name = 'Damage Tracker Framework'; Match = 'damage.?track'; Page = "$lc/scripts/42767-damage-tracker-framework/"; Tip = 'Policing Redefined will not load without this.' },
    @{ Name = 'Callout Interface'; Match = 'callout.?interface'; Page = "$lc/scripts/37828-callout-interface/"; Tip = 'MDT Pro needs a file from this one.' },
    @{ Name = 'UnitedCallouts'; Match = 'united.?callouts'; Page = "$lc/scripts/20730-unitedcallouts/" }) }
$lights = @{ Name = 'Emergency lighting'; Folder = '3-Lighting'; Mods = @(
    @{ Name = 'ScriptHookV'; Match = 'script.?hook.?v(?!.?dot)'; Page = 'https://www.dev-c.com/gtav/scripthookv/'; Tip = 'Scroll down to the download button.' },
    @{ Name = 'ELS'; Match = '^(?!.*(pack|advanced)).*(\bels\b|emergency.?light)'; Page = "$lc/scripts/13865-emergency-lighting-system/"; Tip = 'This page has two files. Get ELS 1.05 only. Skip the AdvancedHookV file, it crashes on this game version.' }) }
$limits = @{ Name = 'Memory limits'; Folder = '3b-Limits'; Mods = @($lights.Mods[0],
    @{ Name = 'HeapAdjuster'; Match = 'heap.?adjust|heap.?limit'; Page = 'https://www.nexusmods.com/gta5/mods/2696'; Tip = 'Nexus needs a free account. This stops the out of game memory crash.' },
    @{ Name = 'Packfile Limit Adjuster'; Match = 'packfile'; Page = 'https://www.gta5-mods.com/tools/packfile-limit-adjuster' }) }
# Big car packs and NaturalVision fill the small space the game keeps for textures, and then roads stop showing
$texture = @{ Name = 'Resource Adjuster'; Match = 'resource.?adjust'; Page = 'https://www.gta5-mods.com/tools/resource-adjuster' }
$carset = @{ Name = 'Police cars'; Folder = '4-Cars'; Mods = @(
    @{ Name = 'BCSO car pack'; Match = 'bcso'; Page = "$lc/vehiclemodels/49415-els-bcso-pack-addonreplace/" }) }
$shv = $lights.Mods[0]
$shvdn = @{ Name = 'ScriptHookVDotNet'; Match = 'script.?hook.?v.?dot.?net'; Repo = 'scripthookvdotnet/scripthookvdotnet-nightly'; Page = 'https://github.com/scripthookvdotnet/scripthookvdotnet-nightly/releases/latest' }
$traffic = @{ Name = 'Traffic AI'; Folder = '5-Traffic'; Mods = @($shv, $shvdn,
    @{ Name = 'Real Traffic AI'; Match = 'real.?traffic'; Page = 'https://www.nexusmods.com/gta5/mods/1606'; Tip = 'Nexus needs a free account.' }) }
$callouts = @(
    @{ Name = 'SuperCallouts'; Folder = '8-SuperCallouts'; Label = 'SuperCallouts (36 calls)'; Mods = @(
        @{ Name = 'SuperCallouts'; Match = 'super.?callouts'; Page = "$lc/scripts/23995-supercallouts/" }) },
    @{ Name = 'TACSIMS Casual Callouts'; Folder = '9-TACSIMS'; Label = 'TACSIMS (rural, Sandy Shores)'; Mods = @(
        @{ Name = 'TACSIMS Casual Callouts'; Match = 'tacsims|casual.?callouts'; Page = "$lc/scripts/51062-tacsims-casual-callouts/" }) },
    @{ Name = 'MCCallouts'; Folder = '10-MCCallouts'; Label = 'MCCallouts (longer calls, also installs helper mods)'; Mods = @($shv, $shvdn, $plugins.Mods[0],
        @{ Name = 'Enable All Interiors'; Match = 'enable.?all.?int'; Page = 'https://www.gta5-mods.com/scripts/enable-all-interiors-wip' },
        @{ Name = 'MCCallouts'; Match = 'mc.?callouts'; Page = "$lc/scripts/47079-mccallouts/" }) },
    @{ Name = 'ChillLS Callouts'; Folder = '40-ChillLS'; Label = 'ChillLS Callouts (52 calls, each with several outcomes)'; Dll = 'Chill*LS*.dll'; Mods = @(
        @{ Name = 'ChillLS Callouts'; Match = 'chill.?ls'; Page = "$lc/scripts/54569-chilllscallouts/" }) },
    @{ Name = 'Kuchera Callouts'; Folder = '41-Kuchera'; Label = 'Kuchera Callouts (everyday calls, areas to search)'; Dll = 'Kuchera*.dll'; Mods = @(
        @{ Name = 'Kuchera Callouts'; Match = 'kuchera'; Page = "$lc/scripts/43310-kuchera-callouts/" }) })
$minimap = @{ Name = 'Street-name map'; Folder = '11-Minimap'; Mods = @($shv, $shvdn,
    @{ Name = 'RadarZoom'; Match = 'radar.?zoom'; Page = 'https://www.gta5-mods.com/scripts/radar-zoom-net' },
    @{ Name = 'Callout Interface'; Match = 'callout.?interface'; Page = "$lc/scripts/37828-callout-interface/" },
    @{ Name = 'Street name and postal map'; Match = 'priest|street.?name|postal'; Page = "$lc/datafile/53866-priest0802s-original-street-names-with-postal-numbers-map/" }) }
$location = @{ Name = 'Location display'; Folder = '12-Location'; Mods = @($shv,
    @{ Name = 'Packfile Limit Adjuster'; Match = 'packfile'; Page = 'https://www.gta5-mods.com/tools/packfile-limit-adjuster' },
    @{ Name = 'SimpleHUD'; Match = 'simple.?hud'; Page = "$lc/scripts/39944-simplehud/" }) }
$forest = @{ Name = 'Forest map'; Folder = '13-Forest'; Parts = 'Which parts of the forest do you want? North is Blaine County, south is around Los Santos.'; Mods = @($shv, $shvdn,
    @{ Name = 'Forests of San Andreas'; Match = 'forest|fosa'; Page = 'https://www.gta5-mods.com/maps/forests-of-san-andreas-revised'; Tip = 'Get the file ending in -SP (single-player).' }) }
$exts = '.zip', '.rar', '.7z', '.oiv'
$voice = @(
    @{ Name = 'AIDispatch'; Folder = '6-AIDispatch'; Files = 'ai.?dispatch'; Keys = @('https://aistudio.google.com/'); Mods = @(
        @{ Name = 'AIDispatch'; Match = 'ai.?dispatch'; Page = "$lc/scripts/54324-aidispatch-for-policing-redefined/" }) },
    @{ Name = 'BlueLine Realism'; Folder = '7-BlueLineRealism'; Files = '^blr|blue.?line'; Keys = @('https://aistudio.google.com/', 'https://console.groq.com/keys'); Mods = @(
        @{ Name = 'BlueLine Realism'; Match = 'blr|blue.?line'; Page = 'https://www.patreon.com/bluelinevibes/posts/blueline-realism-165406925'; Tip = 'This one is paid. Buy it or sign in to Patreon, then download it there.' }) })
$realism = @(
    @{ Name = 'Riskier Traffic Stops'; Folder = '14-RiskierStops'; Label = 'Riskier Traffic Stops (some drivers run, fight or shoot)'; Mods = @(
        @{ Name = 'Riskier Traffic Stops'; Match = 'riskier'; Page = "$lc/scripts/44036-riskier-traffic-stops/" }) },
    @{ Name = 'Spotlight'; Folder = '15-Spotlight'; Label = 'Spotlight (press I to turn it on)'; Mods = @(
        @{ Name = 'Spotlight'; Match = 'spotlight'; Page = "$lc/scripts/7922-spotlight/" }) },
    @{ Name = 'Deadly Weapons'; Folder = '17-DeadlyWeapons'; Label = 'Deadly Weapons (getting shot is serious)'; Mods = @(
        ($plugins.Mods | Where-Object { $_.Name -eq 'Damage Tracker Framework' }),
        @{ Name = 'Deadly Weapons'; Match = 'deadly.?weapon'; Page = "$lc/scripts/27453-deadly-weapons/"; Tip = 'If it offers two versions, choose the LSPDFR one, not RPH.' }) },
    @{ Name = 'Ambient events'; Folder = '18-AmbientEvents'; Label = 'Immersive Ambient Events (more going on between calls)'; Mods = @(
        @{ Name = 'Immersive Ambient Events'; Match = 'immersive.?ambient'; Page = "$lc/scripts/44840-immersive-ambient-events/"; Tip = 'Use the normal download, not LML.' }) },
    @{ Name = 'Gas'; Folder = '27-Gas'; Label = 'Gas (fuel gauge, gas stations, running out)'; Mods = @(
        @{ Name = "XR's Fuel Enhancement"; Match = '(?<![a-z])xr.{0,6}fuel|fuel.?(plugin|enhance)'; Page = "$lc/scripts/54317-xrs-fuel-enhancement-jerry-cans-update/" }) },
    @{ Name = 'Seatbelt'; Folder = '28-Seatbelt'; Label = 'Seatbelt (buckle up, or go through the windshield)'; Ini = 'Seatbelt.ini'; Mods = @(
        @{ Name = 'Seatbelt'; Match = 'seat.?belt'; Page = "$lc/scripts/38733-seatbelt/" }) },
    @{ Name = 'Blinkers'; Folder = '29-Blinkers'; Label = 'Blinkers (turn signals and hazards, police cars only)'; Ini = 'TurnSignalV.ini'; Mods = @(
        @{ Name = 'TurnSignalV'; Match = 'turn.?signal' ; Page = "$lc/scripts/55664-turnsignalv/" }) },
    @{ Name = 'Speedometer'; Folder = '30-Speedometer'; Label = 'Speedometer (MPH on screen)'; Ini = 'Simple Speedometer*.ini'; Mods = @(
        @{ Name = 'Simple Speedometer'; Match = 'speedometer'; Page = "$lc/scripts/50701-simple-speedometer-in-kmh-and-mph/" }) },
    @{ Name = 'Smart Pursuit'; Folder = '32-SmartPursuit'; Label = 'Smart Pursuit (better chases and PITs)'; Mods = @(
        @{ Name = 'Smart Pursuit'; Match = 'smart.?pursuit'; Page = "$lc/scripts/55956-lspdfr-smart-pursuit-beta-12/" }) },
    @{ Name = 'MTFO'; Folder = '33-MTFO'; Label = 'MTFO (traffic moves over for your siren)'; Mods = @(
        @{ Name = 'MTFO'; Match = 'mtfo|move.?the.?f'; Page = "$lc/scripts/47768-mtfo-move-the-f-over/"; Tip = 'Use the normal download, not LML.' }) },
    @{ Name = 'Legacy Radar'; Folder = '34-LegacyRadar'; Label = 'Legacy Radar (speed radar and plate reader)'; Mods = @(
        @{ Name = 'Legacy Radar'; Match = 'legacy.?radar'; Page = "$lc/scripts/53762-legacy-radar-modular-speedalpr-system/" }) },
    @{ Name = 'Keep The Door Open'; Folder = '35-DoorOpen'; Label = 'Keep The Door Open (tap to leave it open, hold to close it)'; Mods = @(
        @{ Name = 'Keep The Door Open'; Match = 'door.?open|ktfdo'; Page = "$lc/scripts/54870-keep-the-door-open-revamped/" }) },
    @{ Name = 'Radio chatter'; Folder = '36-RadioChatter'; Label = 'Radio chatter (other units talking in the background)'; Mods = @(
        @{ Name = 'Background Radio Chatter'; Match = 'radio.?chatter'; Page = "$lc/scripts/55334-background-radio-chatter/" }) },
    @{ Name = 'Better Euphoria'; Folder = '37-Euphoria'; Label = 'Better Euphoria (people fall and react like people, OpenIV)'; NeedsPackage = $true; Mods = @(
        @{ Name = 'Better Euphoria'; Match = 'euphoria'; Page = 'https://www.gta5-mods.com/misc/realistic-euphoria-physics-mod-based-on-next-gen-euphoria-by-iammrmikeman'; Tip = 'Get version 1.3 or newer. Version 1.2 does not install.' }) },
    @{ Name = 'Weapon sounds'; Folder = '38-WeaponSounds'; Label = 'Weapon sounds (every gun, OpenIV)'; NeedsPackage = $true; Mods = @(
        @{ Name = 'Realistic Weapon Sounds'; Match = 'weapons?.?sounds?'; Page = 'https://www.nexusmods.com/gta5/mods/1587'; Tip = 'Nexus needs a free account.'; Minutes = 60 }) },
    @{ Name = 'Siren sounds'; Folder = '39-SirenSounds'; Label = 'Siren sounds (real Whelen, Federal Signal and Code 3, OpenIV)'; NeedsPackage = $true; Mods = @(
        @{ Name = 'Modern Siren Pack'; Match = 'modern.?siren'; Page = "$lc/audio/14373-modern-siren-pack/"; Tip = 'If it offers two files, get the OIV one. Not LML.'; Minutes = 60 }) },
    @{ Name = 'Uniforms'; Folder = '19-Uniforms'; Label = 'EUP uniforms (1.8 GB, installs through OpenIV)'; NeedsPackage = $true; Mods = @(
        @{ Name = 'EUP Menu'; Match = 'eup.?menu'; Page = "$lc/scripts/13245-eup-menu/" },
        @{ Name = 'EUP Law and Order'; Match = 'eup(?!horia|.?menu)|law.{0,5}order'; Page = 'https://www.lcpdfr.com/files/file/8151-emergency-uniforms-pack/'; Tip = 'Choose the OIV version, not LML. It is 1.8 GB.'; Minutes = 120 }) })
# Mods the kit used to add and now only takes out. This one froze the game with ELS.
$retired = @(@{ Name = 'Siren cutoff'; Folder = '16-SirenCutoff'; Mods = @(@{ Name = 'SmartSirenCutout'; Match = 'smart.?siren' }) })
$graphics = @(
    @{ Name = 'VisualV'; Folder = '20-VisualV'; Label = 'VisualV: free, better weather and lighting, light on your PC'; NeedsPackage = $true; Main = '^visual.?v[\s\d._-]*(\(?legacy\)?)?\.oiv$'; Mods = @(
        @{ Name = 'VisualV'; Match = 'visual.?v(?!ision)'; Page = 'https://www.gta5-mods.com/misc/visualv'; Tip = 'Get the file marked Legacy.' }) },
    @{ Name = 'NaturalVision'; Folder = '21-NaturalVision'; Label = 'NaturalVision Evolved: RTX lighting and DLSS, heavier'; NeedsPackage = $true; InOrder = $true; Mods = @(
        @{ Name = 'NaturalVision Evolved'; Match = 'natural.?vision|^nve'; Page = 'https://content.razedmods.com'; Tip = 'Sign in there with Discord. Get NaturalVision EVOLVED, Single Player, for Legacy. Not Enhanced, and not FiveM.'; Minutes = 240 }) })
# Sets the time of day. Version 2.4.2 added support for game build 3889.
$menyoo = @{ Name = 'Trainer'; Folder = '23-Menyoo'; Mods = @($shv,
    @{ Name = 'Menyoo'; Match = 'menyoo'; Repo = 'itsjustcurtis/MenyooSP'; Page = 'https://github.com/itsjustcurtis/MenyooSP/releases/latest'; Tip = 'Get MenyooSP.zip.' }) }
# How bright police lights are, by day and by night. The middle one is what Improved Emergency Lights by Cj24 suggests for VisualV.
$lightLevels = @(@{ Name = 'Medium'; Day = 1000; Night = 500 }, @{ Name = 'Bright'; Day = 1400; Night = 700 }, @{ Name = 'Very bright'; Day = 1900; Night = 950 })
$lightPackage = 'Kit - Police lights.oiv'
# Online cars vanish in story mode without this. Version 1.7.1 fixed it for build 3889.
$spawner = @{ Name = 'Add-On Vehicle Spawner'; Match = 'add.?on.?(vehicle.?)?(spawner|loader)'; Repo = 'ikt32/GTAVAddonLoader'; Page = 'https://www.gta5-mods.com/scripts/add-on-vehicle-spawner' }
$helper = @{ Name = 'Online car helper'; Folder = '22-TrafficCars'; Mods = @($spawner) }
# Files: what the kit takes from the download, and where it goes inside update.rpf. Nothing else in it is used.
$trafficCars = @(
    @{ Name = 'Los Angeles Traffic'; Folder = '22-TrafficCars'; Label = 'Los Angeles Traffic: realistic mix of cars, times and places'; NeedsPackage = $true
        Files = @{ 'popgroups.ymt' = 'x64\levels\gta5\popgroups.ymt'; 'popcycle.dat' = 'common\data\levels\gta5\popcycle.dat' }; Mods = @($shv, $spawner,
        @{ Name = 'Los Angeles Traffic'; Match = '(?<![a-z])la.?traffic|los.?angeles.?traffic'; Page = 'https://www.gta5-mods.com/misc/los-angeles-traffic-v1-0'; Tip = 'Do not use the big Download button. Scroll to All Versions and get EASY BASE CONFIG (56 KB).' }) },
    @{ Name = 'Traffic Variety'; Folder = '23-TrafficVariety'; Label = 'Traffic Variety: the most kinds of cars, also in the countryside'; NeedsPackage = $true
        Files = @{ 'popgroups.ymt' = 'x64\levels\gta5\popgroups.ymt'; 'vehiclemodelsets.meta' = 'common\data\ai\vehiclemodelsets.meta' }; Mods = @($shv, $spawner,
        @{ Name = 'Traffic Variety'; Match = 'traffic.?variety'; Page = 'https://www.gta5-mods.com/misc/popgroups-for-wov-and-gang-of-los-santos-2' }) })
# Skip: optional extras in the download that would fight with other mods here
$driving = @{ Name = 'Realistic driving'; Folder = '26-RealisticDriving'; NeedsPackage = $true; NoUninstaller = $true; Skip = 'traffic|optional|(?<![a-z])ai(?![a-z])|(?<![a-z])enb'; Mods = @($shv, $spawner,
    @{ Name = 'InversePower'; Match = 'inverse.?power'; Page = 'https://www.gta5-mods.com/scripts/inversepower' },
    @{ Name = 'Drive V'; Match = '(?<![a-z])drive.?v(?![a-z])'; Page = 'https://www.gta5-mods.com/vehicles/drive-v-realistic-driving-car-handling'; Tip = 'Get the newest version, 7.5 or later.' }) }
# Car packs for the Other vehicles box. To offer another one, add a line here. Each has to be an add-on pack.
$vehicles = @(
    @{ Name = 'BCSO Mega Pack'; Folder = '24-BCSOMegaPack'; Label = 'BCSO Mega Pack: 22 cars, red, blue and white (1.3 GB)'; Mods = @(
        @{ Name = 'BCSO Mega Pack'; Match = '(bcso|blaine).*mega'; Page = "$lc/vehiclemodels/52083-els-blaine-county-sheriffs-office-mega-pack-addonrbw/"; Tip = 'This one is 1.3 GB, so it can take a while.'; Minutes = 180 }) },
    @{ Name = 'Undercover Charger'; Folder = '25-UndercoverCharger'; Label = '2018 Charger undercover/slicktop, with side runners'; Mods = @(
        @{ Name = 'Undercover Charger'; Match = 'charger.*(slicktop|undercover)'; Page = "$lc/vehiclemodels/47052-els-hybrid-add-on-2018-dodge-charger-slicktopundercover/" }) })
$voiceFiles = 'grammar.?police|vocal.?dispatch|nexus.?dispatch|dynamic.?dispatch|ai.?dispatch|^blr|blue.?line'
. (Join-Path $PSScriptRoot 'Common.ps1')

function Get-DownloadsFolder {
    if ($WatchFolder) { return $WatchFolder }
    try {
        $p = (Get-ItemProperty 'HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\User Shell Folders').'{374DE290-123F-4565-9164-39C4925E467B}'
        $p = [Environment]::ExpandEnvironmentVariables($p); if ($p -and (Test-Path -LiteralPath $p)) { return $p }
    } catch {}
    return (Join-Path $HOME 'Downloads')
}

# Where a browser may save: your picked folder, and the normal one
function Get-WatchFolders {
    $w = Get-DownloadsFolder
    return @(@($Custom, $w) | Where-Object { $_ -and (Test-Path -LiteralPath $_) } | Select-Object -Unique)
}
# With a picked folder, a download is moved there so it does not stay on the other drive too
function Save-Download($file, $to) {
    Copy-Item -LiteralPath $file.FullName "$to.part" -Force; Move-Item -LiteralPath "$to.part" $to -Force
    if ($Custom) { try { Remove-Item -LiteralPath $file.FullName -Force -ErrorAction Stop } catch { Write-Log "Could not remove $($file.FullName)" } }
}
function Get-Size($files) { $n = 0; foreach ($x in $files) { $n += $x.Length }; return $n }
function Format-Size($n) { if ($n -ge 1GB) { return ('{0:N1} GB' -f ($n / 1GB)) }; return ('{0:N0} MB' -f [math]::Ceiling($n / 1MB)) }

# Before a step: use the folder an older kit had, and make sure it is there
function Confirm-Store {
    if (-not (Test-Path -LiteralPath $FolderFile) -and -not (Get-ChildItem -LiteralPath $Store -Recurse -File -ErrorAction SilentlyContinue | Where-Object { $exts -contains $_.Extension })) {
        foreach ($k in Get-OldKits) {
            $p = try { [IO.File]::ReadAllText((Join-Path $k 'downloads.txt')).Trim() } catch { '' }
            if ($p -and (Test-Path -LiteralPath $p)) { [IO.File]::WriteAllText($FolderFile, $p); Set-Store $p; Say "Using the downloads folder from your older kit: $p" Green; break }
        }
    }
    if ($Custom -and -not (Test-Path -LiteralPath $Custom)) { throw "Your downloads folder $Custom is not there. Connect that drive, or click Change beside Downloads and pick another folder." }
    [void][IO.Directory]::CreateDirectory($Store)
    # Left behind when a step was stopped partway
    if ($Custom) { Get-ChildItem -LiteralPath $Custom -Directory | Where-Object { $_.Name -match '^lk[0-9a-f]{6}$' -and $_.LastWriteTime -lt (Get-Date).AddHours(-6) } | ForEach-Object { Remove-TempFolder $_.FullName } }
}

# Moves the downloads folder. Nothing is deleted from the old place until all of it is in the new one.
function Move-Store($to) {
    $to = "$to".Trim().Trim('"'); if ($to -eq 'normal') { $to = '' }
    if ($to) {
        if ($to -match '^[A-Za-z]:[\\/]?$') { $to = $to.Substring(0, 2) + '\LSPDFR Downloads' }
        if (-not [IO.Path]::IsPathRooted($to)) { throw 'Pick a full path, like D:\LSPDFR Downloads.' }
        $to = [IO.Path]::GetFullPath($to).TrimEnd('\', '/')
        # Some mods have very long file names inside, and Windows stops at 260 characters
        if ($to.Length -gt 50) { throw 'That path is too long for some of the mods. Pick a shorter one, like D:\LSPDFR Downloads.' }
        foreach ($no in @($GamePath, $Store, (Join-Path $KitRoot 'files')) | Where-Object { $_ }) {
            if ("$to/".Replace('\', '/').StartsWith("$($no.TrimEnd('\', '/'))/".Replace('\', '/'), [StringComparison]::OrdinalIgnoreCase)) { throw 'Pick a folder outside your GTA V folder and outside the kit.' }
        }
        try { [void][IO.Directory]::CreateDirectory($to); $t = [IO.Path]::Combine($to, 'kit-test.tmp'); [IO.File]::WriteAllText($t, 'x'); [IO.File]::Delete($t) }
        catch { throw "Windows does not let the kit save in $to. Pick another folder." }
    }
    if ($to -eq $Custom) { Say 'That is already the downloads folder.' Green; return }
    $from = $Store; $was = $Custom
    $new = if ($to) { [IO.Path]::Combine($to, 'Kit downloads') } else { Join-Path $KitRoot 'Downloads' }
    $files = @(if (Test-Path -LiteralPath $from) { Get-ChildItem -LiteralPath $from -Directory | ForEach-Object { Get-ChildItem -LiteralPath $_.FullName -Recurse -File } })
    $size = Get-Size $files; $root = (Get-Item -LiteralPath $from -ErrorAction SilentlyContinue).FullName
    $same = [IO.Path]::GetPathRoot($from) -eq [IO.Path]::GetPathRoot($new)
    if ($files.Count) {
        $free = try { (New-Object IO.DriveInfo ([IO.Path]::GetPathRoot($new))).AvailableFreeSpace } catch { [int64]::MaxValue }
        if (-not $same -and $free -lt $size + 1GB) { throw "Your downloads need $(Format-Size ($size + 1GB)) there, and that drive has $(Format-Size $free) free. Nothing was changed." }
        Say "Moving $($files.Count) downloads ($(Format-Size $size))..." Cyan
        foreach ($x in $files) {
            $dest = [IO.Path]::Combine($new, $x.FullName.Substring($root.Length).TrimStart('\', '/')); [void][IO.Directory]::CreateDirectory((Split-Path $dest))
            if ((Test-Path -LiteralPath $dest) -and (Get-Item -LiteralPath $dest).Length -eq $x.Length) { continue }
            if (-not $same) { Say "  $($x.Name)"; Copy-Item -LiteralPath $x.FullName "$dest.part" -Force; Move-Item -LiteralPath "$dest.part" $dest -Force }
            else { Move-Item -LiteralPath $x.FullName $dest -Force }
        }
    }
    [void][IO.Directory]::CreateDirectory($new)
    [IO.File]::WriteAllText($FolderFile, $to); Set-Store $to
    foreach ($x in $files) { if (Test-Path -LiteralPath $x.FullName) { try { Remove-Item -LiteralPath $x.FullName -Force -ErrorAction Stop } catch { Say "  Could not delete the old copy of $($x.Name)" Yellow } } }
    if ($root) { Get-ChildItem -LiteralPath $root -Recurse -Directory | Sort-Object { $_.FullName.Length } -Descending | Where-Object { -not @(Get-ChildItem -LiteralPath $_.FullName -Force).Count } | ForEach-Object { Remove-Item -LiteralPath $_.FullName -Force } }
    if ($was -and $root -and -not @(Get-ChildItem -LiteralPath $root -Force).Count) { Remove-Item -LiteralPath $root -Force }
    if (-not $to) { Say 'Downloads are back in the normal places.' Green; return }

    Say "Downloads are now kept and unpacked in $to" Green
    Clear-Copies
    Say "`nIf your browser still saves to another folder, that is fine: the kit moves each mod here once it has downloaded. To skip that, set your browser's download folder to $to" Yellow
}

# The same files often sit in the Windows Downloads folder too
function Clear-Copies {
    $w = Get-DownloadsFolder; if (-not (Test-Path -LiteralPath $w) -or $w -eq $Custom) { return }
    $mine = @(Get-ChildItem -LiteralPath $Store -Recurse -File | Where-Object { $exts -contains $_.Extension }); $hash = @{}; $copies = @()
    foreach ($x in Get-ChildItem -LiteralPath $w -File | Where-Object { $exts -contains $_.Extension -and $_.Length -gt 0 }) {
        foreach ($y in $mine | Where-Object { $_.Length -eq $x.Length }) {
            try { foreach ($z in $x, $y) { if (-not $hash[$z.FullName]) { $hash[$z.FullName] = (Get-FileHash -LiteralPath $z.FullName -Algorithm SHA256).Hash } } } catch { continue }
            if ($hash[$x.FullName] -and $hash[$x.FullName] -eq $hash[$y.FullName]) { $copies += $x; break }
        }
    }
    if (-not $copies.Count) { return }
    Say "`nThese are also in $w, as exact copies:"; foreach ($x in $copies) { Say "  $($x.Name)  ($(Format-Size $x.Length))" }
    if (-not (Ask-YesNo "Delete those $($copies.Count) extra copies to free $(Format-Size (Get-Size $copies))? The kit keeps its own.")) { return }
    $n = 0; foreach ($x in $copies) { try { Remove-Item -LiteralPath $x.FullName -Force -ErrorAction Stop; $n++ } catch { Say "  Could not delete $($x.Name)" Yellow } }
    Say "Deleted $n extra copies." Green
}

function Get-Archives($folder) { @(Get-ChildItem -LiteralPath $folder -File | Where-Object { '.zip', '.rar', '.7z' -contains $_.Extension }) }

# Other copies of this kit on this PC, newest first
function Get-OldKits {
    if ($null -ne $script:oldKits) { return $script:oldKits }
    $here = (Get-Item -LiteralPath $KitRoot).FullName
    $up = Split-Path $here -Parent
    $roots = @((Get-DownloadsFolder), [Environment]::GetFolderPath('Desktop'), [Environment]::GetFolderPath('MyDocuments'), $up, $(if ($up) { Split-Path $up -Parent }), $GamePath)
    $found = @{}
    foreach ($r in $roots | Where-Object { $_ -and (Test-Path -LiteralPath $_) } | Select-Object -Unique) {
        $level = @(Get-Item -LiteralPath $r -Force)
        foreach ($depth in 0..2) {
            foreach ($d in $level) {
                if ($d.FullName -ne $here -and ((Test-Path -LiteralPath (Join-Path $d.FullName 'Install-LSPDFR.ps1')) -or (Test-Path -LiteralPath ([IO.Path]::Combine($d.FullName, 'files', 'Install-LSPDFR.ps1')))) -and (Test-Path -LiteralPath (Join-Path $d.FullName 'Downloads'))) { $found[$d.FullName] = $d }
            }
            if ($depth -lt 2) { $level = @($level | ForEach-Object { Get-ChildItem -LiteralPath $_.FullName -Directory -ErrorAction SilentlyContinue }) }
        }
    }
    $script:oldKits = @($found.Values | Sort-Object { (Get-Item -LiteralPath (Join-Path $_.FullName 'Downloads')).LastWriteTime } -Descending | ForEach-Object { $_.FullName })
    return $script:oldKits
}

function Copy-Whole($file, $dest) {
    $to = Join-Path $dest $file.Name
    Copy-Item -LiteralPath $file.FullName "$to.part" -Force; Move-Item -LiteralPath "$to.part" $to -Force
}

# Copies one mod's download out of an older kit. The older kit is left as it is.
function Get-FromOldKit($m, $dest) {
    foreach ($k in Get-OldKits) {
        $f = Get-ChildItem -LiteralPath (Join-Path $k 'Downloads') -Recurse -File | Where-Object { $_.Length -gt 0 -and $exts -contains $_.Extension -and $_.Name -match $m.Match } | Sort-Object LastWriteTime -Descending | Select-Object -First 1
        if ($f) { Copy-Whole $f $dest; return $f.Name }
    }
}

# Brings over everything an older kit already downloaded
function Import-OldKits {
    if (-not @(Get-OldKits).Count) { return }
    $mine = $Store; $got = 0
    foreach ($set in @($core, $plugins, $lights, $limits, $carset, $traffic, $minimap, $location, $forest, $menyoo, $driving) + $callouts + $realism + $graphics + $trafficCars + $vehicles) {
        $dest = Join-Path $mine $set.Folder
        foreach ($m in $set.Mods) {
            if (Get-ChildItem -LiteralPath $mine -Recurse -File | Where-Object { $exts -contains $_.Extension -and $_.Name -match $m.Match }) { continue }
            New-Item -ItemType Directory -Force $dest | Out-Null
            $n = Get-FromOldKit $m $dest
            if ($n) { if (-not $got) { Say 'Found an older copy of this kit. Copying its downloads...' Cyan }; $got++; Say "  $n" }
        }
    }
    if ($got) { Say "Copied $got files from the older kit.`n" Green }
}

# Car packs you had put in an older kit's Cars folder
function Import-OldCars {
    $cars = Join-Path $KitRoot 'Cars'; $new = @(); $seen = @{}
    foreach ($k in Get-OldKits) {
        $c = Join-Path $k 'Cars'; if (-not (Test-Path -LiteralPath $c)) { continue }
        foreach ($f in Get-Archives $c) { if (-not $seen[$f.Name] -and -not (Test-Path -LiteralPath (Join-Path $cars $f.Name))) { $seen[$f.Name] = $true; $new += $f } }
    }
    if ($new.Count -and (Ask-YesNo "Also use the car packs from your older kit: $(($new | ForEach-Object { $_.Name }) -join ', ')?")) { foreach ($f in $new) { Copy-Whole $f $cars } }
}

function Get-FromGitHub($m, $dest) {
    $tail = 'latest'; if ($m.Tag) { $tail = "tags/$($m.Tag)" }
    $r = Invoke-RestMethod "https://api.github.com/repos/$($m.Repo)/releases/$tail" -Headers @{ 'User-Agent' = 'LSPDFR-Setup-Kit' }
    $a = @($r.assets | Where-Object { $exts -contains [IO.Path]::GetExtension($_.name) })
    if ($a.Count -gt 1) { $a = @($a | Where-Object { $_.name -match $m.Match }) }
    if ($a.Count -ne 1) { throw 'could not tell which release file to use' }
    $out = Join-Path $dest ([IO.Path]::GetFileName($a[0].name))
    # Keep a recognizable name so the installer sorts it correctly
    if ($a[0].name -notmatch $m.Match) { $out = Join-Path $dest (($m.Repo -split '/')[1] + [IO.Path]::GetExtension($a[0].name)) }
    Invoke-WebRequest $a[0].browser_download_url -OutFile "$out.part" -UseBasicParsing
    if ($a[0].digest -match '^sha256:(.+)$' -and (Get-FileHash -LiteralPath "$out.part" -Algorithm SHA256).Hash -ne $Matches[1]) {
        Remove-Item -LiteralPath "$out.part"; throw 'the download did not match its checksum'
    }
    Move-Item -LiteralPath "$out.part" $out -Force; $script:gotTag = $r.tag_name
    Say "  Downloaded $($r.tag_name) from GitHub" Green
}

function Get-FromBrowser($m, $dest) {
    $watch = @(Get-WatchFolders)
    $before = @{}; Get-ChildItem -LiteralPath $watch -File | ForEach-Object { $before[$_.FullName] = $_.LastWriteTimeUtc }
    if ($m.Tip) { Say "  $($m.Tip)" Yellow }
    Say "  Opening its page. Click download there. Watching $($watch -join ' and ') $(if (-not $script:InWindow) { '(press S to skip)' })"
    if (-not $NoBrowser) { Start-Process $m.Page }
    $end = (Get-Date).AddMinutes([Math]::Max($TimeoutMinutes, [int]$m.Minutes))
    while ((Get-Date) -lt $end) {
        Start-Sleep -Seconds 1
        if (Test-Skip) { Say '  Skipped' Yellow; return $false }
        $new = Get-ChildItem -LiteralPath $watch -File | Where-Object { $exts -contains $_.Extension -and $_.Length -gt 0 -and
            (-not $before.ContainsKey($_.FullName) -or $before[$_.FullName] -ne $_.LastWriteTimeUtc) } | Select-Object -First 1
        if (-not $new) { continue }
        $size = $new.Length; Start-Sleep -Seconds 2; $new.Refresh()
        if (-not $new.Exists -or $new.Length -ne $size) { continue }
        try { $s = [IO.File]::Open($new.FullName, 'Open', 'Read', 'None'); $s.Close() } catch { continue }
        $name = $new.Name
        if ($name -notmatch $m.Match) {
            if (-not (Ask-YesNo "  Is '$name' the $($m.Name) download?")) { $before[$new.FullName] = $new.LastWriteTimeUtc; continue }
            $name = "$($m.Name) - $name"
        }
        Save-Download $new (Join-Path $dest $name)
        Say "  Got $($new.Name)" Green; return $true
    }
    Say '  Timed out' Yellow; return $false
}

function Get-Set($set) {
    $dest = Join-Path $Store $set.Folder
    New-Item -ItemType Directory -Force $dest | Out-Null
    $missing = @()
    foreach ($m in $set.Mods) {
        Say "`n$($m.Name)" Cyan
        if (Get-ChildItem -LiteralPath $dest -File | Where-Object { $exts -contains $_.Extension -and $_.Name -match $m.Match }) { Say '  Already downloaded' Green; continue }
        # Another step may have downloaded it already
        $have = Get-ChildItem -LiteralPath $Store -Recurse -File | Where-Object { $exts -contains $_.Extension -and $_.Name -match $m.Match } | Select-Object -First 1
        if ($have) { Copy-Item -LiteralPath $have.FullName $dest; Say '  Already downloaded' Green; continue }
        $have = $null; if (-not $script:wantNewest) { $have = Get-FromOldKit $m $dest }
        if ($have) { Say "  Using $have from your older kit" Green; continue }
        # Or it may still be in the Windows Downloads folder
        $have = Get-ChildItem -LiteralPath @(Get-WatchFolders) -File | Where-Object { $exts -contains $_.Extension -and $_.Name -match $m.Match } | Sort-Object LastWriteTime -Descending | Select-Object -First 1
        if ($have -and -not $script:wantNewest -and (Ask-YesNo "Use $($have.Name) from your Downloads folder?$(if ($Custom) { " It moves to $Custom." })")) { Save-Download $have (Join-Path $dest $have.Name); Say '  Using it' Green; continue }
        if ($m.Repo) {
            try { Get-FromGitHub $m $dest; continue } catch { Say "  GitHub download failed: $($_.Exception.Message)" Yellow }
        }
        Start-Waiting $m.Name
        $ok = Get-FromBrowser $m $dest
        Stop-Waiting
        if (-not $ok) { $missing += $m.Name }
    }
    if ($missing.Count) { throw "Still missing: $($missing -join ', '). Run this again; it keeps what you already have." }
}

$script:progress = Join-Path $KitRoot 'progress.txt'
function Test-Done($n) { (Test-Path -LiteralPath $script:progress) -and (@(Get-Content -LiteralPath $script:progress) -contains $n) }
function Set-Done($n) { if (-not (Test-Done $n)) { Add-Content -LiteralPath $script:progress -Value $n } }

function Invoke-Installer($opts) {
    $global:LASTEXITCODE = 0
    & $installer @pass @opts
    if ($LASTEXITCODE -ne 0) { throw 'That step did not finish. Fix the message above, then run this again.' }
}

# Takes OpenIV packages out of an archive without its folders, because those can make the path too long.
# Packages for GTA V Enhanced are left out, because this kit is for Legacy. If there are none, it unpacks everything.
function Expand-Packages($file, $dest) {
    if ($file.Extension -eq '.zip') {
        Add-Type -AssemblyName System.IO.Compression.FileSystem
        $zip = [IO.Compression.ZipFile]::OpenRead($file.FullName)
        try {
            $n = 0
            foreach ($e in $zip.Entries | Where-Object { $_.Name -like '*.oiv' -and $_.FullName -notmatch 'enhanced' }) {
                $to = Join-Path $dest $e.Name; if (Test-Path -LiteralPath $to) { $n++; $to = Join-Path $dest "$n $($e.Name)" }
                [IO.Compression.ZipFileExtensions]::ExtractToFile($e, $to)
            }
        } finally { $zip.Dispose() }
        if (-not @(Get-ChildItem -LiteralPath $dest -File -Filter '*.oiv').Count) { Expand-Archive -LiteralPath $file.FullName -DestinationPath $dest -Force }
        return
    }
    $z = @("$env:ProgramFiles\7-Zip\7z.exe", "${env:ProgramFiles(x86)}\7-Zip\7z.exe") | Where-Object { Test-Path -LiteralPath $_ } | Select-Object -First 1
    if ($z) {
        & $z e $file.FullName "-o$dest" '*.oiv' -r '-xr!*enhanced*' '-xr!*Enhanced*' -aou -y | Out-Null
        if (-not @(Get-ChildItem -LiteralPath $dest -File -Filter '*.oiv').Count) { & $z x $file.FullName "-o$dest" -y | Out-Null }
        return
    }
    $tar = "$env:SystemRoot\System32\tar.exe"
    if (Test-Path -LiteralPath $tar) { & $tar -xf $file.FullName -C $dest 2>$null }
    if (-not @(Get-ChildItem -LiteralPath $dest -Recurse -File).Count) { throw 'Install 7-Zip (7-zip.org), then run this again.' }
}

# Makes an OpenIV package from the loose files in a traffic download. The caller removes its folder.
function Get-PackageName($set) { "Kit - $($set.Name).oiv" }
function New-TrafficPackage($set, $src) {
    $m = $set.Mods[-1]; $tmp = New-TempFolder; $dir = New-TempFolder
    try {
        $f = Get-ChildItem -LiteralPath $src -File | Where-Object { $_.Name -match $m.Match } | Sort-Object LastWriteTime -Descending | Select-Object -First 1
        if ($f.Extension -eq '.oiv') { $all = @($f) } else { Expand-Packages $f $tmp; $all = @(Get-ChildItem -LiteralPath $tmp -Recurse -File) }
        # A full version brings its own gameconfig, which can be wrong for this game
        $bad = @($all | Where-Object { $_.Name -match '^gameconfig|\.oiv$' }).Count
        $files = @{}
        if (-not $bad) {
            foreach ($n in $set.Files.Keys) {
                $hit = @($all | Where-Object { $_.Name -eq $n -and $_.FullName.Substring($tmp.Length) -notmatch '(?i)[\\/][^\\/]*(backup|original|vanilla|enhanced|fivem)[^\\/]*[\\/]' })
                if ($hit.Count -ne 1) { $bad = 1; break }
                $files[$set.Files[$n]] = [IO.File]::ReadAllBytes($hit[0].FullName)
            }
        }
        if ($bad) {
            Remove-Item -LiteralPath $f.FullName -Force
            throw "$($f.Name) is not the version this kit can use. Click this again and choose no if it offers that file. $($m.Tip)"
        }
        $out = Join-Path $dir (Get-PackageName $set)
        New-CarPackage @() $null $out $files $set.Name
        return $out
    } catch { Remove-TempFolder $dir; throw } finally { Remove-TempFolder $tmp }
}

# For sets that may also hold an OpenIV package or an add-on pack
function Install-SetPlus($set) {
    if (Test-Done $set.Name) { Say "`n$($set.Name): already installed" Green; return }
    $src = Join-Path $Store $set.Folder
    Say "`n=== Installing: $($set.Name) ===" Cyan
    if ($set.Files) {
        $oiv = New-TrafficPackage $set $src
        try { Install-Set @{ Name = "part:$($set.Name)"; Folder = $set.Folder; Mods = @($set.Mods | Select-Object -SkipLast 1) } @{ KeepIni = $true }; Clear-Done "part:$($set.Name)"; Install-Oiv $oiv } finally { Remove-TempFolder (Split-Path $oiv) }
        Set-Done $set.Name; return
    }
    if ((Get-Archives $src).Count) { Invoke-Installer @{ Source = $src; Yes = $true; KeepIni = $true } }
    $tmp = New-TempFolder
    try {
        $last = $set.Mods[-1]
        foreach ($f in Get-ChildItem -LiteralPath $src -File | Where-Object { $_.Name -match $last.Match }) {
            if ($f.Extension -eq '.oiv') { Copy-Item -LiteralPath $f.FullName $tmp } else { Expand-Packages $f $tmp }
        }
        $oiv = @(Get-ChildItem -LiteralPath $tmp -Recurse -File -Filter '*.oiv' | Where-Object { $_.Name -notmatch 'uninstall|remove|compatib' -and $_.FullName.Substring($tmp.Length) -notmatch 'enhanced' } | Sort-Object Name)
        if ($set.Skip) { $x = @($oiv | Where-Object { $_.Name -notmatch $set.Skip }); if ($x.Count) { $oiv = $x } }
        # The download also holds small optional packages. Only the mod itself is wanted.
        if ($set.Main) {
            $oiv = @($oiv | Where-Object { $_.Name -match $set.Main } | Select-Object -First 1)
            if (-not $oiv.Count) { throw "$($last.Name)'s own package was not found in the download. Check that you got the file marked Legacy." }
        }
        if ($set.InOrder) {
            # Numbered parts that all have to go in, first to last
            $n = @{ ONE = 1; TWO = 2; THREE = 3; FOUR = 4; FIVE = 5 }
            $oiv = @($oiv | Where-Object { $_.Name -match '(?i)part|^\s*\d+\s*[.\-]|installer' } | Sort-Object { if ($_.Name -match '(?i)part\s*(one|two|three|four|five)') { $n[$Matches[1]] } elseif ($_.Name -match '(\d+)') { [int]$Matches[1] } else { 99 } })
            if (-not $oiv.Count) { throw "$($last.Name) has no installer packages inside. Check that you got the Single Player version for Legacy." }
            Say "It has $($oiv.Count) parts. OpenIV opens once for each. Wait for one to finish before you go on to the next." Yellow
            foreach ($o in $oiv) { Say "`n$($o.BaseName)" Cyan; Install-Oiv $o.FullName }
        }
        elseif ($oiv.Count -gt 1 -and $set.Parts) {
            $picked = @(Ask-Many $set.Parts @($oiv | ForEach-Object { $_.BaseName }))
            if (-not $picked.Count) { Say 'Nothing picked.' Yellow; return }
            foreach ($i in $picked) { Say "`n$($oiv[$i].BaseName)" Cyan; Install-Oiv $oiv[$i].FullName }
        }
        elseif ($oiv.Count) { $pick = 0; if ($oiv.Count -gt 1) { $pick = Ask-Choice 'Which package do you want?' @($oiv | ForEach-Object { $_.Name }) }; Install-Oiv $oiv[$pick].FullName }
        elseif (@(Get-ChildItem -LiteralPath $tmp -Recurse -File -Filter 'dlc.rpf').Count) { Install-Cars $src '' $false }
        elseif ($set.NeedsPackage) { throw "$($last.Name) has no OpenIV package inside, so it needs installing by hand. Its instructions are in the download." }
        Restore-GameConfig
    } finally { Remove-TempFolder $tmp }
    Set-Done $set.Name
}

# Some callout packs come as plain files, some as an OpenIV package that holds the same files
function Install-Callouts($set) {
    $there = { $set.Dll -and @(Get-ChildItem -LiteralPath (Join-Path $pass.GamePath 'plugins') -Recurse -File -Filter $set.Dll -ErrorAction SilentlyContinue).Count }
    $src = Join-Path $Store $set.Folder
    if (-not $set.Dll -or (Get-Archives $src).Count) { Install-Set $set @{ KeepIni = $true } }
    if (-not $set.Dll -or (& $there)) { return }
    Clear-Done $set.Name; $pk = $set.Clone(); $pk.NeedsPackage = $true
    Install-SetPlus $pk; Set-Done "oiv:$($set.Name)"
    if (-not (& $there)) { Say "$($set.Name): its plugin file did not show up in the plugins folder, so its calls may not load. Make a log file after one shift." Yellow }
}

# ----- mods you already have -----
# Files that other mods need too, so removing one mod never takes them out
$keepMods = 'ScriptHookV', 'ScriptHookVDotNet', 'Callout Interface', 'Damage Tracker Framework', 'Packfile Limit Adjuster', 'HeapAdjuster', 'Add-On Vehicle Spawner'
function Get-OwnMods($set) { if ($set.Name -eq $helper.Name) { return @($spawner) }; @($set.Mods | Where-Object { $keepMods -notcontains $_.Name }) }
function Test-Have($set) {
    if (Test-Done $set.Name) { return $true }
    foreach ($m in Get-OwnMods $set) { if ($modFile[$m.Name] -and (Test-Game $modFile[$m.Name])) { return $true } }
    return ($set.Name -eq 'Traffic AI' -and @(Get-ChildItem -LiteralPath (Join-Path $pass.GamePath 'scripts') -File -Filter 'real*traffic*.dll' -ErrorAction SilentlyContinue).Count -gt 0)
}
function Get-Label($set) { "$($set.Label)$(if (Test-Have $set) { '  (installed)' })" }

# Asks what to do with the ones already there. Returns the ones to install.
function Resolve-Have($sets, $again = 'Install again') {
    $have = @($sets | Where-Object { Test-Have $_ }); if (-not $have.Count) { return $sets }
    $names = ($have | ForEach-Object { $_.Name }) -join ', '
    $a = Ask-Choice "You already have $names. What do you want to do?" @($again, 'Remove', 'Leave it')
    if ($a -eq 0) { foreach ($s in $have) { Clear-Done $s.Name }; return $sets }
    if ($a -eq 1) { foreach ($s in $have) { Remove-Set $s } }
    return @($sets | Where-Object { $have -notcontains $_ })
}

# What the buttons call a mod that is known here by its package name
function Get-PlainName($n) {
    switch -Regex ($n) {
        '^Car pack (.+)$' { return "$($Matches[1]) (Other vehicles)" }
        '^Kit - Police lights' { return 'Brighter police lights (Back to normal)' }
        '^Kit - Remove car pack' { return 'a car pack you took out (only Undo everything can go back past that)' }
        '^Kit - (.+)$' { return "$($Matches[1]) (Traffic cars)" }
        'visual.?v|earth.?s?.?atmos' { return 'VisualV (Graphics mod)' }
        'natural.?vision' { return 'NaturalVision (Graphics mod)' }
        '(?<![a-z])drive.?v(?![a-z])' { return 'Realistic driving' }
        'forest' { return 'Forest map' }
        'street|postal|priest' { return 'Minimap with street names' }
        'euphoria' { return 'Better Euphoria (Realism add-ons)' }
        'siren' { return 'Siren sounds (Realism add-ons)' }
        'weapon|gun.?sound' { return 'Weapon sounds (Realism add-ons)' }
        'eup|uniform|law.{0,5}order' { return 'EUP uniforms (Realism add-ons)' }
    }
    return $n
}
function Remove-Set($set) {
    Say "`n=== Removing: $($set.Name) ===" Cyan
    $own = @(Get-OwnMods $set); $match = ($own | ForEach-Object { "($($_.Match))" }) -join '|'; $left = $false
    $downloads = $Store
    if ($set.NeedsPackage -or (Test-Done "oiv:$($set.Name)")) {
        $tmp = New-TempFolder
        try {
            foreach ($f in Get-ChildItem -LiteralPath $downloads -Recurse -File | Where-Object { -not $set.Files -and $exts -contains $_.Extension -and $_.Name -match $own[-1].Match }) { if ($f.Extension -eq '.oiv') { Copy-Item -LiteralPath $f.FullName $tmp } else { Expand-Packages $f $tmp } }
            $all = @(Get-ChildItem -LiteralPath $tmp -Recurse -File -Filter '*.oiv' | Where-Object { $_.FullName.Substring($tmp.Length) -notmatch 'enhanced' })
            $out = @($all | Where-Object { $_.Name -match 'uninstall|remover' }); $in = @($all | Where-Object { $_.Name -notmatch 'uninstall|remove|compatib' })
            if ($set.NoUninstaller) { $out = @() }
            $rels = @(); foreach ($o in $in) { try { $rels += (@((Read-Oiv $o.FullName).Rels) -join '|') } catch {} }
            # The kit made this package, so its name is known. The second name keeps it from matching older installs that have no name.
            if ($set.Files) { $in = @(@{ Name = (Get-PackageName $set) }); $rels = @('mods/update/update.rpf|made by the kit') }
            if (-not (Ask-YesNo "This puts back the game files from before $($set.Name). Anything you changed in them yourself with OpenIV since then goes too. Go on?")) { Say 'Left as it was.'; return }
            $code = 4
            if ($in.Count) { $global:LASTEXITCODE = 0; $global:KitNewer = @(); $global:KitUndone = 0; & $installer @pass -Packages @($in | ForEach-Object { $_.Name }) -PackageRels $rels -Quiet; $code = $LASTEXITCODE }
            if ($code -eq 1) { throw 'That step did not finish. Fix the message above, then run this again.' }
            if ($code -ne 0) {
                # Its own uninstaller leaves newer mods alone. Only the parts that are there need it.
                $use = @($out | Where-Object { $x = (Read-Oiv $_.FullName).Xml.OuterXml; $p = [regex]::Matches($x, '(?i)dlcpacks[\\/:]+([\w-]+)') | ForEach-Object { $_.Groups[1].Value }; -not $p -or @($p | Where-Object { Test-Path -LiteralPath ([IO.Path]::Combine($pass.GamePath, 'mods', 'update', 'x64', 'dlcpacks', $_)) }).Count })
                if ($use.Count) { foreach ($o in $use) { Say "`n$($o.BaseName)" Cyan; Install-Oiv $o.FullName }; Restore-GameConfig }
                else { $left = $true }
            }
        } finally { Remove-TempFolder $tmp }
        if ($left) {
            if ($code -eq 3) {
                $after = @($global:KitNewer | ForEach-Object { Get-PlainName $_ } | Select-Object -Unique)
                if ($global:KitUndone) { Say "The newest copy of $($set.Name) is out, but an older copy is still there." Yellow } else { Say "$($set.Name) was not removed yet." Yellow }
                Say "These changed the same game files after it, so take them out first, in this order:" Yellow
                for ($i = 0; $i -lt $after.Count; $i++) { Say "  $($i + 1). $($after[$i])" Yellow }
                Say "Then remove $($set.Name) again. You can add the others back afterward." Yellow
            }
            else { Say "There is no record of how $($set.Name) went in, so its game files were left alone. Undo everything can still take it out." Yellow }
            return
        }
    }
    $also = @()
    foreach ($m in $own) {
        if (-not $modFile[$m.Name]) { continue }
        # Settings and logs the mod made for itself
        $dir = Split-Path $modFile[$m.Name]; $base = [IO.Path]::GetFileNameWithoutExtension($modFile[$m.Name]); $full = Join-Path $pass.GamePath $dir
        if ($dir -and (Test-Path -LiteralPath $full)) {
            $also += @(Get-ChildItem -LiteralPath $full -File | Where-Object { $_.BaseName -eq $base }) + @(Get-ChildItem -LiteralPath $full -Directory | Where-Object { $_.Name -eq $base } | ForEach-Object { Get-ChildItem -LiteralPath $_.FullName -Recurse -File }) | ForEach-Object { $_.FullName.Substring($pass.GamePath.TrimEnd('\', '/').Length).TrimStart('\', '/') }
        }
    }
    if ($set.Name -eq 'Traffic AI') { $also += @(Get-ChildItem -LiteralPath (Join-Path $pass.GamePath 'scripts') -File -Filter 'real*traffic*' -ErrorAction SilentlyContinue | ForEach-Object { [IO.Path]::Combine('scripts', $_.Name) }) }
    if ($set.Name -eq $menyoo.Name) { $also += 'menyooLog.txt' }
    if ($set.Name -eq $helper.Name) { $also += @('AddonSpawner.asi') + @(Get-ChildItem -LiteralPath (Join-Path $pass.GamePath 'AddonSpawner') -Recurse -File -ErrorAction SilentlyContinue | ForEach-Object { $_.FullName.Substring($pass.GamePath.TrimEnd('\', '/').Length).TrimStart('\', '/') }) }
    Invoke-Installer @{ RemoveFiles = $true; Only = $match; Source = $downloads; Also = $also }
    Clear-Done $set.Name; Clear-Done "oiv:$($set.Name)"
    if (Test-Path -LiteralPath $versionFile) { [IO.File]::WriteAllLines($versionFile, [string[]]@(Get-Content -LiteralPath $versionFile | Where-Object { ($own | ForEach-Object { $_.Name }) -notcontains ($_ -split "`t")[0] })) }
    Say "$($set.Name) is removed.$(if ($retired -notcontains $set) { ' Its download is kept, so you can add it again without downloading.' })" Green
}

function Get-FileStamps($rels) {
    ($rels | ForEach-Object { $f = Join-Path $pass.GamePath $_; if (Test-Path -LiteralPath $f) { $i = Get-Item -LiteralPath $f; "$_|$($i.Length)|$($i.LastWriteTimeUtc.Ticks)" } else { "$_|none" } }) -join ';'
}

# Reads what the package will change, backs that up, then hands it to OpenIV.
# The game files an OpenIV package changes, and its instructions
function Read-Oiv($path) {
    Add-Type -AssemblyName System.IO.Compression.FileSystem
    $zip = [IO.Compression.ZipFile]::OpenRead($path)
    try {
        $e = $zip.Entries | Where-Object { $_.FullName -eq 'assembly.xml' } | Select-Object -First 1
        if (-not $e) { throw 'That is not a working OpenIV package.' }
        $d = New-Object Xml.XmlDocument; $st = $e.Open(); try { $d.Load($st) } finally { $st.Close() }
    } finally { $zip.Dispose() }
    $rels = @()
    foreach ($n in $d.SelectNodes('/package/content/archive[@path]')) { $rels += 'mods/' + $n.GetAttribute('path') }
    foreach ($n in $d.SelectNodes('/package/content/add')) { $t = $n.InnerText.Trim(); $rels += "mods/$t"; $rels += $t }
    $rels = @($rels | Where-Object { $_ -notmatch '\.\.|:' } | ForEach-Object { [IO.Path]::Combine([string[]]@($_ -split '[\\/]+' | Where-Object { $_ })) } | Select-Object -Unique)
    if (-not $rels.Count) { $rels = @([IO.Path]::Combine('mods', 'update', 'update.rpf')) }
    return @{ Xml = $d; Rels = $rels }
}

# Backups and mod copies of game files are big. Running out halfway would leave broken files.
function Assert-Space($rels) {
    $need = 0
    foreach ($r in $rels) {
        $f = Join-Path $pass.GamePath $r; if (-not (Test-Path -LiteralPath $f)) { $f = Join-Path $pass.GamePath ($r -replace '^mods[\\/]', '') }
        if (Test-Path -LiteralPath $f) { $need += (Get-Item -LiteralPath $f).Length }
    }
    try { $free = (New-Object IO.DriveInfo ([IO.Path]::GetPathRoot($pass.GamePath))).AvailableFreeSpace } catch { return }
    if ($free -lt $need + 2GB) { throw ("This needs about {0:N0} GB free on the game's drive, and it has {1:N0} GB. Make room, then run this again. Nothing was changed." -f [math]::Ceiling(($need + 2GB) / 1GB), [math]::Floor($free / 1GB)) }
}
function Install-Oiv($path, $track = $true) {
    Wait-OpenIV
    $info = Read-Oiv $path; $d = $info.Xml; $rels = @($info.Rels)
    if ($track) { Assert-Space $rels; Invoke-Installer @{ Track = $rels; TrackName = (Split-Path $path -Leaf) } }
    $keep = Join-Path $Room (Split-Path $path -Leaf); Copy-Item -LiteralPath $path $keep -Force
    $before = Get-FileStamps $rels
    Say "`nOpenIV will open an installer. Click Install, and choose the MODS FOLDER." Yellow
    Say "If it does not open: in OpenIV, Tools > Package Installer, and pick $keep"
    while ($true) {
        if (-not $NoBrowser) { try { Start-Process $keep } catch {} }
        Ask-Continue 'Press Enter here once OpenIV says it is finished'
        if ((Get-FileStamps $rels) -ne $before) { break }
        Say 'Nothing changed in the mods folder, so it is not installed yet.' Yellow
        if (-not (Ask-YesNo 'Try again?')) { throw 'Not finished. Run this again to continue.' }
    }
    Remove-Item -LiteralPath $keep -Force
    if ($d.OuterXml -match 'gameconfig') { $script:otherConfig = $true }
}

# A package can bring its own gameconfig, which may be too old for this game
function Restore-GameConfig {
    if (-not $script:otherConfig -or -not (Test-Path -LiteralPath ([IO.Path]::Combine($pass.GamePath, 'mods', 'update', 'update.rpf')))) { return }
    $script:otherConfig = $false
    $cfg = Get-GameConfig; if (-not $cfg) { return }
    Say "`
That package has its own gameconfig, which can be too old for your game. OpenIV will open once more to put the right one back. Choose the MODS FOLDER." Yellow
    $fix = Join-Path $KitRoot 'Install-Gameconfig.oiv'; New-CarPackage @() $cfg $fix
    if (-not $NoBrowser) { try { Start-Process $fix } catch {} }
    Ask-Continue 'Press Enter here once OpenIV says it is finished'
    Remove-Item -LiteralPath $fix -Force
}

function Assert-Base {
    if (-not (Test-Path -LiteralPath ([IO.Path]::Combine($pass.GamePath, 'plugins', 'LSPDFR', 'PolicingRedefined.dll')))) { throw 'Install LSPDFR, plugins and CAD first.' }
}

function Set-ReloadKey {
    # Enable All Interiors loads its maps when the script reload key is pressed
    $f = Join-Path $pass.GamePath 'ScriptHookVDotNet.ini'
    if (-not (Test-Path -LiteralPath $f)) { return }
    $t = [IO.File]::ReadAllText($f); $n = [regex]::Replace($t, '(?m)^(ReloadKey(?:Binding)?)[ \t]*=.*?(\r?)$', '$1=Insert$2')
    if ($n -ne $t) { Invoke-Installer @{ Track = @('ScriptHookVDotNet.ini') }; [IO.File]::WriteAllText($f, $n) }
}

function Test-Old($set) { @($set.Mods | Where-Object { Test-Game $modFile[$_.Name] }).Count -gt 0 }
function Remove-Retired($ask = $true) {
    foreach ($s in $retired | Where-Object { Test-Old $_ }) {
        if ($ask -and -not (Ask-YesNo "$($s.Name) makes the game freeze, so the kit no longer uses it. Remove it?")) { continue }
        Remove-Set $s
    }
}
function Install-Set($set, $extra = @{}) {
    if (Test-Done $set.Name) { Say "`n$($set.Name): already installed" Green; return }
    Say "`n=== Installing: $($set.Name) ===" Cyan
    Invoke-Installer (@{ Source = (Join-Path $Store $set.Folder); Yes = $true; Only = (($set.Mods | ForEach-Object { "($($_.Match))" }) -join '|') } + $extra)
    Set-Done $set.Name
}

function Clear-Done($n) {
    if (Test-Path -LiteralPath $script:progress) { [IO.File]::WriteAllLines($script:progress, [string[]]@(Get-Content -LiteralPath $script:progress | Where-Object { $_ -ne $n })) }
}

function Add-Voice($set) {
    $dir = [IO.Path]::Combine($pass.GamePath, 'plugins', 'LSPDFR')
    if (-not (Test-Path -LiteralPath (Join-Path $dir 'PolicingRedefined.dll'))) { throw 'Run option 1 or 2 first. AI dispatch needs LSPDFR and Policing Redefined.' }
    if (Test-Have $set) {
        if (-not @(Resolve-Have @($set) 'Download the newest').Count) { return }
        $old = Join-Path $Store $set.Folder
        if (Test-Path -LiteralPath $old) { Remove-Item -LiteralPath $old -Recurse -Force }
        Clear-Done $set.Name; $script:wantNewest = $true
    }
    Get-Set $set
    # Only one voice mod can listen at a time
    $others = @(Get-ChildItem -LiteralPath $dir -File -Filter '*.dll' | Where-Object { $_.BaseName -match $voiceFiles -and $_.BaseName -notmatch $set.Files })
    if ($others.Count) {
        Say "`nFound another voice mod: $($others.Name -join ', ')" Yellow
        if (-not (Ask-YesNo 'Only one should run at a time. Turn it off? Your settings are kept')) { throw 'Nothing was installed. Turn off the other voice mod first.' }
        Invoke-Installer @{ Disable = ($others | ForEach-Object { '^' + [regex]::Escape($_.BaseName) + '$' }) -join '|' }
        foreach ($v in $voice) { if ($v.Name -ne $set.Name) { Clear-Done $v.Name } }
    }
    Install-Set $set @{ KeepIni = $true }
    $ini = @(Get-ChildItem -LiteralPath $dir -Recurse -File -Filter '*.ini' | Where-Object { $_.BaseName -match $set.Files })
    Say "`nLast step: your own free API keys" Cyan
    Say '  The key pages and the settings file open now. Paste each key into the settings file and save.'
    Say '  Treat keys like passwords. Do not share that file or show it on stream.'
    if (-not $ini.Count) { Say '  Settings file not found yet. Go on duty once so the mod can create it, or check its readme.' Yellow }
    Say '  Oklahoma 10-codes are in oklahoma-dispatch-codes.txt, if the mod lets you edit its prompt.'
    if (-not $NoBrowser) {
        foreach ($k in $set.Keys) { Start-Process $k }
        foreach ($f in $ini) { Start-Process notepad.exe ('"' + $f.FullName + '"') }
    }
}

function Test-GameBuild {
    $v = (Get-Item -LiteralPath (Join-Path $pass.GamePath 'GTA5.exe')).VersionInfo
    $script:build = $v.FilePrivatePart; if (-not $script:build) { $script:build = $v.FileBuildPart }
    if ($script:build -and $script:build -ne 3889) {
        Say "Your GTA V is build $($script:build). These mods were checked against build 3889, so they may crash." Yellow
        if (-not (Ask-YesNo 'Continue anyway?')) { throw 'Stopped because of the game version.' }
    }
}

function Wait-OpenIV {
    $asi = Join-Path $pass.GamePath 'OpenIV.asi'
    if (Test-Path -LiteralPath $asi) { return }
    Say "`nOne-time OpenIV setup" Cyan
    Say '  1. Install OpenIV if you do not have it, and point it at your GTA V folder.'
    Say '  2. In OpenIV: Tools > ASI Manager. Install OpenIV.ASI (ASI Loader is already there).'
    Say "  This continues by itself when that is done. $(if (-not $script:InWindow) { 'Press S to stop here.' })"
    if (-not $NoBrowser) {
        $exe = Join-Path $env:LOCALAPPDATA 'New Technology Studio\Apps\OpenIV\OpenIV.exe'
        if (Test-Path -LiteralPath $exe) { Start-Process $exe } else { Start-Process 'https://openiv.com/' }
    }
    $end = (Get-Date).AddMinutes($TimeoutMinutes); Start-Waiting 'OpenIV'
    while (-not (Test-Path -LiteralPath $asi)) {
        Start-Sleep -Seconds 1
        if (Test-Skip) { Stop-Waiting; throw 'OpenIV is not set up yet. Run this again when it is.' }
        if ((Get-Date) -gt $end) { throw 'Timed out waiting for OpenIV.asi. Run this again when it is installed.' }
    }
    Stop-Waiting
}

# Builds an OpenIV package that registers the cars and adds a gameconfig, so nothing is edited by hand.
function New-CarPackage($packs, $config, $out, $extra = @{}, $title = 'cars', $drop = @(), $lines = $null) {
    Add-Type -AssemblyName System.IO.Compression
    $items = ($packs | ForEach-Object { '<add append="Last" xpath="/SMandatoryPacksData/Paths"><Item>dlcpacks:/' + [Security.SecurityElement]::Escape($_) + '/</Item></add>' }) -join "`n        "
    $gc = ''; if ($config) { $gc = '<add source="gameconfig.xml">common\data\gameconfig.xml</add>' }
    $list = "<xml path=`"common\data\dlclist.xml`">`n        $items`n      </xml>"; $about = 'Registers your add-on police cars.'
    if ($drop.Count) {
        $about = 'Takes a car pack out again.'
        $cut = ($drop | ForEach-Object { '<remove xpath="/SMandatoryPacksData/Paths/Item[.=&quot;dlcpacks:/' + [Security.SecurityElement]::Escape($_) + '/&quot;]" />' }) -join "`n        "
        $list = "<xml path=`"common\data\dlclist.xml`">`n        $cut`n      </xml>"
    }
    if ($lines) {
        $about = 'Sets how bright police lights are.'
        $set = ($lines.Keys | Sort-Object | ForEach-Object { "<replace line=`"$_`" condition=`"StartWith`">$_    $($lines[$_])</replace>" }) -join "`n        "
        $list = "<text path=`"common\data\visualsettings.dat`" createIfNotExist=`"False`">`n        $set`n      </text>"
    }
    if ($extra.Count) { $about = 'Changes which cars drive around.'; $list = ($extra.Keys | Sort-Object | ForEach-Object { "<add source=`"$(Split-Path $_ -Leaf)`">$_</add>" }) -join "`n      " }
    $xml = @"
<?xml version="1.0" encoding="UTF-8"?>
<package version="2.1" id="{$([guid]::NewGuid().ToString().ToUpper())}" target="Five">
  <metadata>
    <name>LSPDFR Setup Kit $title</name>
    <version><major>1</major><minor>0</minor></version>
    <author><displayName>LSPDFR Setup Kit</displayName></author>
    <description><![CDATA[$about Choose the mods folder when asked.]]></description>
  </metadata>
  <colors>
    <headerBackground useBlackTextColor="False">`$FF23366A</headerBackground>
    <iconBackground>`$FF3B5998</iconBackground>
  </colors>
  <content>
    <archive path="update\update.rpf" createIfNotExist="False" type="RPF7">
      $gc
      $list
    </archive>
  </content>
</package>
"@
    [void][xml]$xml
    if (Test-Path -LiteralPath $out) { Remove-Item -LiteralPath $out }
    $enc = New-Object Text.UTF8Encoding $false
    $fs = [IO.File]::Create($out); $zip = New-Object IO.Compression.ZipArchive $fs, ([IO.Compression.ZipArchiveMode]::Create)
    try {
        $files = [ordered]@{ 'assembly.xml' = $enc.GetBytes($xml); 'content/readme.txt' = $enc.GetBytes('LSPDFR Setup Kit') }
        if ($config) { $files['content/gameconfig.xml'] = $config }
        foreach ($k in $extra.Keys) { $files["content/$(Split-Path $k -Leaf)"] = $extra[$k] }
        foreach ($k in $files.Keys) { $st = $zip.CreateEntry($k).Open(); $st.Write($files[$k], 0, $files[$k].Length); $st.Close() }
    } finally { $zip.Dispose(); $fs.Dispose() }
}

function Get-GameConfig {
    try {
        $tmp = [IO.Path]::GetTempFileName()
        Invoke-WebRequest 'https://raw.githubusercontent.com/pnwparksfan/gameconfig/master/versions/latest/gameconfig.xml' -OutFile $tmp -UseBasicParsing
        $b = [IO.File]::ReadAllBytes($tmp); Remove-Item -LiteralPath $tmp
        $t = [Text.Encoding]::UTF8.GetString($b)
        if ($t -notmatch 'gameconfig\.xml for GTA V (\d+)') { throw 'unexpected file' }
        if ($script:build -and "$($script:build)" -ne $Matches[1]) { throw "it is for build $($Matches[1])" }
        Say "Got gameconfig.xml for build $($Matches[1])" Green; return , $b
    } catch { Say "Skipping gameconfig.xml: $($_.Exception.Message). The game may crash on startup with more cars." Yellow; return $null }
}

function Get-Stamp($f) { (Get-FileHash -LiteralPath $f -Algorithm SHA256).Hash }

# Leaves out the game's own police cars, which LSPDFR already lists
function Get-NewCars($names) {
    $stock = 'police police2 police3 police4 police5 policeb policet policeold1 policeold2 sheriff sheriff2 fbi fbi2 pranger riot riot2 polmav predator ambulance firetruk pbus' -split ' '
    return @($names | Where-Object { $_ -and $stock -notcontains $_ } | Select-Object -Unique)
}

function Test-Game($parts) { Test-Path -LiteralPath (Join-Path $pass.GamePath $parts) }

# What is installed but missing something it needs
$preload = '(?im)^(\s*Main\.PreloadAllModels\s*=\s*)true\b'
function Test-Preload { $f = [IO.Path]::Combine($pass.GamePath, 'lspdfr', 'lspdfr.ini'); (Test-Path -LiteralPath $f) -and [IO.File]::ReadAllText($f) -match $preload }
function Set-Preload {
    $rel = [IO.Path]::Combine('lspdfr', 'lspdfr.ini'); $f = Join-Path $pass.GamePath $rel
    Invoke-Installer @{ Track = @($rel) }; [IO.File]::WriteAllText($f, [regex]::Replace([IO.File]::ReadAllText($f), $preload, '${1}false'))
    Say 'LSPDFR now loads models only when it needs them.' Green
}
function Get-Problems {
    $p = @(); $lp = 'plugins/LSPDFR'
    $pr = Test-Game "$lp/PolicingRedefined.dll"
    if ($pr -and -not ((Test-Game 'DamageTrackerLib.dll') -and ((Test-Game 'plugins/DamageTrackingFramework.dll') -or (Test-Game 'plugins/DamageTrackerFramework.dll')))) { $p += @{ Text = 'Policing Redefined cannot load: Damage Tracker Framework is missing'; Fix = 'damage' } }
    $needApi = @('MDTPro', 'TACSIMS Casual Callouts', 'SuperCallouts', 'MCCallouts' | Where-Object { Test-Game "$lp/$_.dll" })
    if ($needApi.Count -and -not ((Test-Game 'CalloutInterfaceAPI.dll') -or (Test-Game "$lp/CalloutInterfaceAPI.dll"))) { $p += @{ Text = "CalloutInterfaceAPI is missing ($($needApi -join ', ') needs it)"; Fix = 'callout' } }
    if (Test-Game 'ELS.asi') {
        if (-not (Test-Game 'AdvancedHookV.dll') -or (Get-Item -LiteralPath (Join-Path $pass.GamePath 'AdvancedHookV.dll')).LastWriteTime.Year -ge 2020) { $p += @{ Text = 'ELS has the wrong AdvancedHookV file, which crashes it'; Fix = 'els' } }
        if (-not ((Test-Game 'ScriptHookV.dll') -and (Test-Game 'dinput8.dll'))) { $p += @{ Text = 'ELS needs ScriptHookV'; Fix = 'shv' } }
    }
    $dt = @('DamageTrackingFramework.dll', 'DamageTrackerFramework.dll' | ForEach-Object { [IO.Path]::Combine($pass.GamePath, 'plugins', $_) } | Where-Object { Test-Path -LiteralPath $_ })
    if ($dt.Count -and (Test-Game 'DamageTrackerLib.dll')) {
        $a = (Get-Item -LiteralPath $dt[0]).VersionInfo.FileVersion; $b = (Get-Item -LiteralPath (Join-Path $pass.GamePath 'DamageTrackerLib.dll')).VersionInfo.FileVersion
        if ($a -and $b -and $a -ne $b) { $p += @{ Text = "Damage Tracker's two files do not match ($a and $b). Download Damage Tracker Framework again and copy both"; Fix = '' } }
    }
    if (@($retired | Where-Object { Test-Old $_ }).Count) { $p += @{ Text = 'Siren cutoff makes the game freeze, so the kit no longer uses it'; Fix = 'retired' } }
    # Realism add-ons
    if (((Test-Game "$lp/RiskierTrafficStops.dll") -or $pr) -and -not (Test-Game "$lp/CommonDataFramework.dll")) { $p += @{ Text = 'CommonDataFramework is missing. It comes with Policing Redefined'; Fix = 'cdf' } }
    if ((Test-Game "$lp/ImmersiveAmbientEvents.dll") -and -not (Test-Game 'Newtonsoft.Json.dll')) { $p += @{ Text = 'Immersive Ambient Events needs Newtonsoft.Json.dll beside GTA5.exe'; Fix = 'json' } }
    $menus = @('PolicingRedefined', 'ImmersiveAmbientEvents', 'CalloutInterface' | Where-Object { Test-Game "$lp/$_.dll" }); if (Test-Game 'plugins/EUPMenu.dll') { $menus += 'EUPMenu' }
    if ($menus.Count -and -not (Test-Game 'RAGENativeUI.dll')) { $p += @{ Text = "RAGENativeUI.dll is missing ($($menus -join ', ') needs it). Install LSPDFR again to get it back"; Fix = '' } }
    if (-not $pr -and (Test-Game "$lp/DeadlyWeapons.dll") -and -not (Test-Game 'DamageTrackerLib.dll')) { $p += @{ Text = 'Deadly Weapons cannot load: Damage Tracker Framework is missing'; Fix = 'damage' } }
    $dw = @(Get-ChildItem -LiteralPath (Join-Path $pass.GamePath 'plugins') -File -Filter 'DeadlyWeapons*.dll' -ErrorAction SilentlyContinue)
    if ($dw.Count -and (Test-Game "$lp/DeadlyWeapons.dll")) { $p += @{ Text = "Deadly Weapons is installed twice. Delete $($dw[0].Name) from the plugins folder and keep the one in plugins\LSPDFR"; Fix = '' } }
    if ((Test-Game 'plugins/EUPMenu.dll') -and -not (Test-Eup)) { $p += @{ Text = 'EUP Menu is installed without the EUP uniforms. Run Realism add-ons and pick EUP uniforms'; Fix = '' } }
    $packs = @(Get-AddedPacks)
    if (($packs.Count -or (Test-Eup)) -and -not ((Test-Game 'HeapAdjuster.asi') -and (Test-Game 'PackfileLimitAdjuster.asi'))) { $p += @{ Text = 'Add-on packs are installed without the memory limit files (out of game memory crash)'; Fix = 'limits' } }
    $big = ($packs | ForEach-Object { (Get-Item -LiteralPath $_.File).Length } | Measure-Object -Sum).Sum -gt 2GB
    if (($big -or (Test-Done 'NaturalVision')) -and -not (Test-Game 'GTAV.ResourceAdjuster.asi')) { $p += @{ Text = 'Your big car packs or NaturalVision need Resource Adjuster, or roads and buildings can vanish'; Fix = 'texture' } }
    if ($big -and (Test-Preload)) { $p += @{ Text = 'LSPDFR loads every police model at the start, which is too much with big car packs'; Fix = 'preload' } }
    if ((Test-Game 'HeapAdjuster.asi') -and (Test-Game 'GTAV.HeapAdjuster.asi')) { $p += @{ Text = 'Two HeapAdjuster files load at once. Only one is needed'; Fix = 'heap' } }
    if ((Test-Game 'plugins/Seatbelt.dll') -and -not (Test-Game 'NAudio.dll')) { $p += @{ Text = 'Seatbelt needs NAudio 2.2.1, or it turns itself off. Copy NAudio.dll and its other NAudio files from the Seatbelt or MCCallouts download to beside GTA5.exe'; Fix = '' } }
    if ((Test-Game "$lp/BackgroundRadioChatter.dll") -and -not ((Test-Game 'NAudio.dll') -or (Test-Game "$lp/NAudio.dll"))) { $p += @{ Text = 'Radio chatter is missing NAudio.dll. Copy it from its download to beside GTA5.exe'; Fix = '' } }
    if ($packs.Count -and -not (Test-Game 'OpenIV.asi')) { $p += @{ Text = 'The mods folder needs OpenIV.asi: in OpenIV, Tools > ASI Manager'; Fix = '' } }
    if (@(@($trafficCars) + $driving | Where-Object { Test-Done $_.Name }).Count -and -not (Test-Game 'AddonSpawner.asi')) { $p += @{ Text = 'Add-On Vehicle Spawner is missing, so online cars vanish from traffic'; Fix = 'spawner' } }
    $scripts = Join-Path $pass.GamePath 'scripts'
    if ((Test-Path -LiteralPath $scripts) -and -not ((Test-Game 'ScriptHookVDotNet.asi') -or (Test-Game 'ScriptHookVDotNet-Loader.asi')) -and @(Get-ChildItem -LiteralPath $scripts -File -Filter '*.dll' | Where-Object { $_.Name -notlike 'LemonUI*' }).Count) { $p += @{ Text = 'Scripts are installed without ScriptHookVDotNet'; Fix = 'shvdn' } }
    if ((Test-Game "$lp/MCCallouts.dll") -and -not (Test-Game 'NAudio.dll')) { $p += @{ Text = 'MCCallouts is missing NAudio.dll. Copy it from the MCCallouts download into the GTA V folder'; Fix = '' } }
    foreach ($k in $packs) {
        $names = @(Get-NewCars @(& $installer -CarNames $k.File)); if (-not $names.Count) { continue }
        $f = [IO.Path]::Combine($pass.GamePath, 'lspdfr', 'data', 'duty_selection.xml')
        $have = if (Test-Path -LiteralPath $f) { [IO.File]::ReadAllText($f) } else { '' }
        $lost = @($names | Where-Object { $have -notmatch ('(?i)[>"]\s*' + [regex]::Escape($_) + '\s*[<"]') })
        if ($lost.Count) { $p += @{ Text = "$($k.Name): not in the LSPDFR garage yet ($($lost -join ', '))"; Fix = 'garage' } }
    }
    return , $p
}

function Test-Eup {
    $d = [IO.Path]::Combine($pass.GamePath, 'mods', 'update', 'x64', 'dlcpacks')
    return [bool]((Test-Path -LiteralPath $d) -and @(Get-ChildItem -LiteralPath $d -Directory | Where-Object { $_.Name -match 'eup' }).Count)
}

# EUP Menu and Spotlight's editor both open with F11
function Set-EditorKey {
    $rel = [IO.Path]::Combine('plugins', 'Spotlight Resources', 'General.ini'); $f = Join-Path $pass.GamePath $rel
    if (-not ((Test-Game 'plugins/EUPMenu.dll') -and (Test-Game 'plugins/Spotlight.dll'))) { return }
    if (-not (Test-Path -LiteralPath $f)) { Say 'EUP Menu and the Spotlight editor both use F11. After playing once, change one of them in Edit controls.' Yellow; return }
    $t = [IO.File]::ReadAllText($f); $n = [regex]::Replace($t, '(?m)^(EditorKey[ \t]*=[ \t]*)F11', '${1}None')
    if ($n -ne $t) { Invoke-Installer @{ Track = @($rel) }; [IO.File]::WriteAllText($f, $n); Say 'Turned off the F11 key for the Spotlight editor, because EUP Menu uses F11.' }
}

function Get-AddedPacks {
    $d = [IO.Path]::Combine($pass.GamePath, 'mods', 'update', 'x64', 'dlcpacks')
    if (-not (Test-Path -LiteralPath $d)) { return }
    return @(Get-ChildItem -LiteralPath $d -Directory | Where-Object { $_.Name -notmatch '^(mp|patchday|patch\d|patch2day|spupgrade|nve(_|$)|simplehud$)|eup|forest' } | ForEach-Object { @{ Name = $_.Name; File = (Join-Path $_.FullName 'dlc.rpf') } } | Where-Object { Test-Path -LiteralPath $_.File })
}

# A freshly unzipped kit does not know what an older copy installed
function Restore-Progress {
    if (Test-Path -LiteralPath $script:progress) { return }   # this copy already keeps track
    if ((Test-Game 'plugins/LSPD First Response.dll')) { Set-Done $core.Name }
    if ((Test-Game 'plugins/LSPDFR/PolicingRedefined.dll') -and (Test-Game 'plugins/LSPDFR/MDTPro.dll') -and (Test-Game 'plugins/LSPDFR/UnitedCallouts.dll')) { Set-Done $plugins.Name }
    if ((Test-Game 'ELS.asi') -and (Test-Game 'ScriptHookV.dll')) { Set-Done $lights.Name }
    foreach ($k in Get-AddedPacks) { Set-Done "pack:$($k.Name)"; if ($k.Name -match 'bcso rz') { Set-Done $carset.Name } }
}

# Policing Redefined and MDT Pro keep a copy in plugins\LSPDFR; some mods only look beside the game
function Copy-Json {
    $from = [IO.Path]::Combine($pass.GamePath, 'plugins', 'LSPDFR', 'Newtonsoft.Json.dll')
    if ((Test-Game 'Newtonsoft.Json.dll') -or -not (Test-Path -LiteralPath $from)) { return }
    Invoke-Installer @{ Track = @('Newtonsoft.Json.dll') }; Copy-Item -LiteralPath $from (Join-Path $pass.GamePath 'Newtonsoft.Json.dll')
}

# ----- the kit's own update -----
# files\repo.txt names the GitHub repo. Only the kit's own files are replaced, never Downloads, Cars or progress.
function Update-Kit {
    $repo = "$(Get-Content -LiteralPath (Join-Path $PSScriptRoot 'repo.txt') -ErrorAction SilentlyContinue | Select-Object -First 1)".Trim()
    if ($repo -notmatch '^[\w.-]+/[\w.-]+$') { Say 'Kit updates are not set up yet.' Yellow; return }
    $mine = "$(Get-Content -LiteralPath (Join-Path $PSScriptRoot 'version.txt') | Select-Object -First 1)".Trim()
    Say 'Checking for a newer kit...' Cyan
    try { $latest = "$(Invoke-RestMethod "https://raw.githubusercontent.com/$repo/main/files/version.txt" -Headers @{ 'Cache-Control' = 'no-cache' } -TimeoutSec 20)".Trim() }
    catch { throw "Could not reach github.com/$repo. It has to be a public repo. ($($_.Exception.Message))" }
    if (-not (Test-Newer $latest $mine)) { Say "You have the newest version ($mine)." Green; return }
    if (-not (Ask-YesNo "Version $latest is out. You have $mine. Update now?")) { return }
    $tmp = New-TempFolder
    try {
        Invoke-WebRequest "https://codeload.github.com/$repo/zip/refs/heads/main" -OutFile (Join-Path $tmp 'kit.zip') -UseBasicParsing
        Expand-Archive -LiteralPath (Join-Path $tmp 'kit.zip') -DestinationPath (Join-Path $tmp 'x')
        $from = @(Get-ChildItem -LiteralPath (Join-Path $tmp 'x') -Directory)[0].FullName
        foreach ($need in 'LSPDFR Setup Kit.exe', 'files/Setup.ps1', 'files/Install-LSPDFR.ps1', 'files/Common.ps1') { if (-not (Test-Path -LiteralPath (Join-Path $from $need))) { throw "The download is incomplete ($need is missing). Nothing was changed." } }
        $list = @(Get-ChildItem -LiteralPath (Join-Path $from 'files') -Recurse -File) + @('LSPDFR Setup Kit.exe', 'README.txt', 'oklahoma-dispatch-codes.txt' | ForEach-Object { Join-Path $from $_ } | Where-Object { Test-Path -LiteralPath $_ } | ForEach-Object { Get-Item -LiteralPath $_ })
        $done = @()
        try {
            foreach ($f in $list) {
                $to = Join-Path $KitRoot $f.FullName.Substring($from.Length).TrimStart('\', '/')
                if (Test-Path -LiteralPath "$to.old") { Remove-Item -LiteralPath "$to.old" -Force }
                # A program that is open cannot be overwritten, but it can be renamed
                $had = Test-Path -LiteralPath $to; if ($had) { Move-Item -LiteralPath $to "$to.old" }
                $done += @{ To = $to; Had = $had }
                New-Item -ItemType Directory -Force (Split-Path $to) | Out-Null; Copy-Item -LiteralPath $f.FullName $to
            }
        } catch {
            foreach ($d in $done) { if (Test-Path -LiteralPath $d.To) { Remove-Item -LiteralPath $d.To -Force }; if ($d.Had) { Move-Item -LiteralPath "$($d.To).old" $d.To -Force } }
            throw "The kit was put back as it was. $($_.Exception.Message)"
        }
        foreach ($d in $done) { if ($d.Had) { try { Remove-Item -LiteralPath "$($d.To).old" -Force } catch {} } }
    } finally { Remove-TempFolder $tmp }
    Say "Updated to $latest." Green
    if ($script:InWindow) { Send-Line @('RESTART') } else { Say 'Open the kit again to use it.' }
}

# ----- mod updates -----
# Where each mod's version can be read. Mods without a file here go by their download's name.
$modFile = @{ 'LSPD First Response' = 'plugins/LSPD First Response.dll'; 'MDT Pro (CAD)' = 'plugins/LSPDFR/MDTPro.dll'; 'Policing Redefined' = 'plugins/LSPDFR/PolicingRedefined.dll'
    'Damage Tracker Framework' = 'DamageTrackerLib.dll'; 'Callout Interface' = 'plugins/LSPDFR/CalloutInterface.dll'; 'UnitedCallouts' = 'plugins/LSPDFR/UnitedCallouts.dll'
    'SuperCallouts' = 'plugins/LSPDFR/SuperCallouts.dll'; 'TACSIMS Casual Callouts' = 'plugins/LSPDFR/TACSIMS Casual Callouts.dll'; 'MCCallouts' = 'plugins/LSPDFR/MCCallouts.dll'
    'ScriptHookVDotNet' = 'ScriptHookVDotNet3.dll'; 'SimpleHUD' = 'SimpleHUD.asi'; 'ELS' = 'ELS.asi'; 'AIDispatch' = 'plugins/LSPDFR/AIDispatch.dll'
    'Riskier Traffic Stops' = 'plugins/LSPDFR/RiskierTrafficStops.dll'; 'Spotlight' = 'plugins/Spotlight.dll'; 'SmartSirenCutout' = 'plugins/LSPDFR/SmartSirenCutout.dll'
    'Deadly Weapons' = 'plugins/LSPDFR/DeadlyWeapons.dll'; 'Immersive Ambient Events' = 'plugins/LSPDFR/ImmersiveAmbientEvents.dll'; 'EUP Menu' = 'plugins/EUPMenu.dll'
    'ScriptHookV' = 'ScriptHookV.dll'; 'HeapAdjuster' = 'HeapAdjuster.asi'; 'Packfile Limit Adjuster' = 'PackfileLimitAdjuster.asi'; 'Add-On Vehicle Spawner' = 'AddonSpawner.asi'; 'Menyoo' = 'Menyoo.asi'
    'InversePower' = 'InversePower.asi'; "XR's Fuel Enhancement" = 'plugins/LSPDFR/XRsFuelEnhancement.dll'
    'Seatbelt' = 'plugins/Seatbelt.dll'; 'TurnSignalV' = 'plugins/TurnSignalV.dll'; 'Simple Speedometer' = 'plugins/Simple Speedometer 1.4.5.dll'; 'Resource Adjuster' = 'GTAV.ResourceAdjuster.asi'
    'Smart Pursuit' = 'plugins/LSPDFR/SmartPursuit.dll'; 'MTFO' = 'plugins/LSPDFR/MTFO.dll'; 'Background Radio Chatter' = 'plugins/LSPDFR/BackgroundRadioChatter.dll' }
# These go in through OpenIV or need care, so the kit only tells you about them
$byHand = @($vehicles | ForEach-Object { $_.Name }) + 'Drive V', 'ELS', 'BCSO car pack', 'EUP Law and Order', 'Street name and postal map', 'Forests of San Andreas', 'BlueLine Realism', 'Modern Siren Pack'
$versionFile = Join-Path $KitRoot 'versions.txt'

function Get-Numbers($t) {
    # "0.4.9 (Build 9695)" is what LSPDFR calls 0.4.9695
    if ("$t" -match '^\s*v?(\d+)\.(\d+)\.\d+.*build\D{0,3}(\d{4,})') { return , @([int]$Matches[1], [int]$Matches[2], [int]$Matches[3]) }
    if ("$t" -match '\d+(\.\d+)+') { return , @($Matches[0] -split '\.' | ForEach-Object { [int64]$_ }) }
    return , @()
}
function Test-Newer($new, $old) {
    $a = Get-Numbers $new; $b = Get-Numbers $old
    for ($i = 0; $i -lt $a.Count; $i++) { $o = if ($i -lt $b.Count) { $b[$i] } else { 0 }; if ($a[$i] -ne $o) { return $a[$i] -gt $o } }
    return $false
}
function Get-SavedVersion($name) {
    if (Test-Path -LiteralPath $versionFile) { foreach ($l in Get-Content -LiteralPath $versionFile) { $p = $l -split "`t"; if ($p[0] -eq $name) { return $p[1] } } }
}
function Save-Version($name, $v) {
    $keep = @(); if (Test-Path -LiteralPath $versionFile) { $keep = @(Get-Content -LiteralPath $versionFile | Where-Object { ($_ -split "`t")[0] -ne $name }) }
    [IO.File]::WriteAllLines($versionFile, [string[]]@($keep + "$name`t$v"))
}

# The newest of: the installed file's own version, what an update recorded, and the download's name
function Get-InstalledVersion($m) {
    $best = $null; $seen = @(Get-SavedVersion $m.Name)
    if ($modFile[$m.Name]) { $v = (Get-Item -LiteralPath (Join-Path $pass.GamePath $modFile[$m.Name])).VersionInfo; $seen += "$($v.FileMajorPart).$($v.FileMinorPart).$($v.FileBuildPart).$($v.FilePrivatePart)" }
    $seen += @(Get-ChildItem -LiteralPath $Store -Recurse -File | Where-Object { $exts -contains $_.Extension -and $_.Name -match $m.Match } | ForEach-Object { if ($_.BaseName -match '(?i)v?\.?(\d{1,4}(\.\d{1,5})+)') { $Matches[1] } })
    foreach ($s in $seen | Where-Object { $_ -and $_ -ne '0.0.0.0' }) { if (-not $best -or (Test-Newer $s $best)) { $best = $s } }
    return $best
}

function Get-LatestVersion($m) {
    if ($m.Repo) { return (Invoke-RestMethod "https://api.github.com/repos/$($m.Repo)/releases/latest" -Headers @{ 'User-Agent' = 'LSPDFR-Setup-Kit' } -TimeoutSec 15).tag_name }
    # The site's own version lookup, the same one the plugins use in game
    if ($m.Page -match 'lcpdfr\.com/.*/(\d+)-') { return "$(Invoke-RestMethod "https://www.lcpdfr.com/applications/downloadsng/interface/api.php?do=checkForUpdates&fileId=$($Matches[1])&textOnly=1" -Headers @{ 'User-Agent' = 'LSPDFR-Setup-Kit' } -TimeoutSec 15)".Trim() }
}

function Get-InstalledMods {
    $seen = @{}
    foreach ($set in @($core, $plugins, $lights, $limits, $carset, $traffic, $minimap, $location, $forest, $menyoo, $driving) + $callouts + $voice + $realism + $graphics + $trafficCars + $vehicles) {
        foreach ($m in $set.Mods) {
            if ($seen[$m.Name] -or $m.Tag) { continue }   # a fixed version is chosen on purpose
            $on = if ($modFile[$m.Name]) { Test-Game $modFile[$m.Name] } else { Test-Done $set.Name }
            if ($on) { $seen[$m.Name] = $true; @{ Mod = $m; Set = $set } }
        }
    }
}

function Update-Mods {
    Say 'Checking for newer versions...' Cyan
    $new = @(); $hand = @(); $blind = @(); $failed = @()
    foreach ($x in @(Get-InstalledMods)) {
        $m = $x.Mod
        if (-not $m.Repo -and $m.Page -notmatch 'lcpdfr\.com/.*/\d+-') { $blind += $m; continue }
        $have = Get-InstalledVersion $m
        try { $x.Latest = Get-LatestVersion $m } catch { $failed += $m.Name; Write-Log "Version lookup for $($m.Name): $($_.Exception.Message)"; continue }
        if (-not (Get-Numbers $x.Latest).Count) { $failed += $m.Name; Write-Log "Version lookup for $($m.Name) returned: $($x.Latest)"; continue }
        $x.Have = if ($have) { $have } else { 'unknown' }
        if (-not $have) { $hand += $x; continue }
        if (Test-Newer $x.Latest $have) { if ($byHand -contains $m.Name -or (Test-Done "oiv:$($x.Set.Name)")) { $hand += $x } else { $new += $x } }
        else { Say "  Up to date  $($m.Name)  $have" Green }
    }
    foreach ($x in $new) { Say "  New         $($x.Mod.Name)  $($x.Have) -> $($x.Latest)" Yellow }
    foreach ($x in $hand) { Say "  By hand     $($x.Mod.Name)  yours: $($x.Have), newest: $($x.Latest)" Yellow }
    if ($failed.Count) { Say "`nCould not check: $($failed -join ', ')" Yellow }
    if ($blind.Count) { Say "`nTheir sites have no version lookup, so check these yourself: $(($blind | ForEach-Object { $_.Name }) -join ', ')" }
    if ($hand.Count -and (Ask-YesNo "Open the page for $(($hand | ForEach-Object { $_.Mod.Name }) -join ', ')?")) { if (-not $NoBrowser) { foreach ($x in $hand) { Start-Process $x.Mod.Page } } }
    if (-not $new.Count) { if (-not $failed.Count) { Say "`nNothing to update." Green }; return }

    $pick = @(Ask-Updates 'Which mods do you want to update?' @($new | ForEach-Object { "$($_.Mod.Name)  $($_.Have) -> $($_.Latest)" }))
    if (-not $pick.Count) { Say "`nNothing was updated."; return }
    Assert-Closed
    $script:wantNewest = $true; $bad = @(); $done = 0
    foreach ($x in $pick | ForEach-Object { $new[$_] }) {
        $m = $x.Mod
        # Keep the old download until the new one is in
        $old = @(Get-ChildItem -LiteralPath $Store -Recurse -File | Where-Object { $exts -contains $_.Extension -and $_.Name -match $m.Match } | ForEach-Object { Move-Item -LiteralPath $_.FullName "$($_.FullName).old" -Force; $_.FullName })
        $one = @{ Name = "update:$($m.Name)"; Folder = $x.Set.Folder; Mods = @($m) }
        try {
            Get-Set $one
            Install-Set $one $(if ($m.Name -eq 'Riskier Traffic Stops') { @{} } else { @{ KeepIni = $true } })
            $old | ForEach-Object { Remove-Item -LiteralPath "$_.old" -Force }
            Save-Version $m.Name ((Get-Numbers $x.Latest) -join '.'); $done++
        } catch {
            foreach ($f in $old) { Move-Item -LiteralPath "$f.old" $f -Force }
            $bad += $m.Name; Say "$($m.Name) was not updated: $($_.Exception.Message)" Red
        } finally { Clear-Done $one.Name }
    }
    if ($done) { Say "`nUpdated $done of $($pick.Count)." Green }
    if ($bad.Count) { Say "Not updated: $($bad -join ', '). Run this again to retry." Yellow }
    # An LSPDFR update resets the garage lists
    if (@(Get-Problems | Where-Object { $_.Fix -eq 'garage' }).Count) { Add-PackCars }
    $left = Get-Problems
    if ($left.Count) { Say "`nNeeds attention. Click Check and repair:" Yellow; $left | ForEach-Object { Say "  - $($_.Text)" Yellow } }
}

function Assert-Closed {
    if (Get-Process -Name 'GTA5', 'RAGEPluginHook' -ErrorAction SilentlyContinue) { throw 'Close GTA V first, then run this again.' }
}

function Add-PackCars($more = @()) {
    # Every installed pack, because the lists start over from the original each time
    $names = @($more); foreach ($k in Get-AddedPacks) { $names += @(Get-NewCars @(& $installer -CarNames $k.File)) }
    $names = @($names | Select-Object -Unique)
    if (-not $names.Count) { Invoke-Installer @{ ResetGarage = $true }; return }
    Invoke-Installer @{ Garage = @($names | Select-Object -Unique); ResetGarage = $true }
    Say "Cars: $($names -join ', ')"
}

function Repair-Install {
    Say 'Checking...' Cyan
    Restore-Progress
    foreach ($k in Get-AddedPacks) {
        $n = @(& $installer -CarNames $k.File)
        if (-not $n.Count) { Say "$($k.Name): its car names are locked, so this cannot add it to the garage" Yellow }
        elseif (-not @(Get-NewCars $n).Count) { Say "$($k.Name): replaces the normal police cars ($($n -join ', ')), so pick those in the garage" }
        else { Say "$($k.Name): $($n -join ', ')" }
    }
    $found = Get-Problems
    if (-not $found.Count) { Say 'Nothing is missing.' Green }
    else {
        Say "Found $($found.Count):" Yellow; $found | ForEach-Object { Say "  - $($_.Text)" Yellow }
        $todo = @($found | ForEach-Object { $_.Fix } | Where-Object { $_ })
        if ($todo.Count -and -not (Ask-YesNo 'Fix these now?')) { return }
        $one = { param($m, $folder) @{ Name = "repair:$($m.Name)"; Folder = $folder; Mods = @($m) } }
        $by = { param($n) $plugins.Mods | Where-Object { $_.Name -eq $n } }
        $jobs = @{ damage = (& $one (& $by 'Damage Tracker Framework') $plugins.Folder); callout = (& $one (& $by 'Callout Interface') $plugins.Folder); shv = (& $one $shv $lights.Folder); shvdn = (& $one $shvdn '5-Traffic'); cdf = (& $one (& $by 'Policing Redefined') $plugins.Folder); els = (& $one ($lights.Mods | Where-Object { $_.Name -eq 'ELS' }) $lights.Folder); spawner = (& $one $spawner $helper.Folder); limits = $limits; texture = (& $one $texture '31-Textures') }
        foreach ($t in 'shv', 'els', 'limits', 'texture', 'damage', 'cdf', 'callout', 'shvdn', 'spawner') {
            if ($todo -notcontains $t) { continue }
            Get-Set $jobs[$t]; Clear-Done $jobs[$t].Name
            $x = @{ KeepIni = $true }; if ($t -eq 'els') { $x.OnlyRel = '^AdvancedHookV\.dll$' }
            Install-Set $jobs[$t] $x
            if ($t -ne 'limits') { Clear-Done $jobs[$t].Name }
        }
        if ($todo -contains 'texture' -and (Test-Game 'GTAV.ResourceAdjuster.asi')) { Say 'If the game will not start after this, take GTAV.ResourceAdjuster.asi out of the GTA V folder.' Yellow }
        if ($todo -contains 'preload') { Set-Preload }
        if ($todo -contains 'heap') { Invoke-Installer @{ RemoveFiles = $true; Only = '(?!)'; Also = @('GTAV.HeapAdjuster.asi') } }
        if ($todo -contains 'retired') { Remove-Retired $false }
        if ($todo -contains 'json') { Copy-Json }
        if ($todo -contains 'garage') {
            Add-PackCars
            if ((Test-Game 'ELS.asi') -and (Get-AddedPacks | Where-Object { $_.Name -match 'bcso rz' })) {
                Say "`nMatching the emergency lights to those cars..." Cyan
                Get-Set $carset
                Invoke-Installer @{ Cars = $true; LightsOnly = $true; Source = (Join-Path $Store $carset.Folder); Yes = $true }
                $j = Join-Path $KitRoot 'cars-result.json'; if (Test-Path -LiteralPath $j) { Remove-Item -LiteralPath $j }
            }
        }
        $left = Get-Problems
        if ($left.Count) { Say "`nStill to do:" Yellow; $left | ForEach-Object { Say "  - $($_.Text)" Yellow } } else { Say "`nEverything checks out." Green }
    }
    Say "`nRestart the game if it is open."
    Say "One thing to check yourself: hold Shift while starting Play LSPDFR, open the Plugins tab, and choose to load all plugins on startup."
}

function Install-Cars($source, $label, $garage = $true, $only = '') {
    if ($label -and (Test-Done $label)) { Say "`n${label}: already installed" Green; return }
    Wait-OpenIV
    Say "`n=== Installing: police cars ===" Cyan
    $script:lastPacks = @(); $o = @{ Cars = $true; Source = $source; Yes = $true }; if ($only) { $o.Only = '^' + [regex]::Escape($only) + '$' }
    Invoke-Installer $o
    $r = Get-Content -LiteralPath (Join-Path $KitRoot 'cars-result.json') -Raw | ConvertFrom-Json
    Remove-Item -LiteralPath (Join-Path $KitRoot 'cars-result.json')
    $packs = @($r.Packs | Where-Object { $_ -and -not (Test-Done "pack:$_") })
    if ($packs.Count) {
        $rpf = [IO.Path]::Combine($pass.GamePath, 'mods', 'update', 'update.rpf')
        Say 'Preparing the OpenIV package...'
        $before = Get-Stamp $rpf
        $oiv = Join-Path $KitRoot 'Install-Cars.oiv'
        New-CarPackage $packs (Get-GameConfig) $oiv
        Say "`nOpenIV will open an installer. Click Install, and choose the MODS FOLDER." Yellow
        Say "If it does not open: in OpenIV, Tools > Package Installer, and pick $oiv"
        while ($true) {
            if (-not $NoBrowser) { try { Start-Process $oiv } catch {} }
            Ask-Continue 'Press Enter here once OpenIV says it is finished'
            if ((Get-Stamp $rpf) -ne $before) { break }
            Say 'The mods folder has not changed, so the cars are not registered yet.' Yellow
            if (-not (Ask-YesNo 'Try again?')) { throw 'Cars are not finished. Run this again to continue.' }
        }
        $packs | ForEach-Object { Set-Done "pack:$_" }
    }
    $script:lastPacks = @($r.Packs | Where-Object { $_ })
    if ($label) { Set-Done $label }
    if (-not $garage) { return }
    $models = @(Get-NewCars @($r.Models))
    if ($models.Count) {
        try { Add-PackCars $models } catch { Say 'The cars are installed, but you will need to add them to the LSPDFR garage yourself.' Yellow }
    } elseif (@($r.Models).Count) { Say 'These cars replace the normal police cars, so they show up as those.' Green } else { Say 'This pack hides its car names, so add them to the LSPDFR garage yourself.' Yellow }
}

# Which pack folders each download brought: from:<name>|<folder>|<folder>
function Get-PackSources($added) {
    $h = @{}; if (-not (Test-Path -LiteralPath $script:progress)) { return $h }
    foreach ($l in Get-Content -LiteralPath $script:progress | Where-Object { $_ -like 'from:*' }) {
        $p = $l.Substring(5) -split '\|'; $there = @($p | Select-Object -Skip 1 | Where-Object { $_ -and $added -contains $_ })
        if ($there.Count) { $h[$p[0]] = $there }
    }
    return $h
}

# Takes one car pack out: its entry in the game's list, its files, its lights and its garage entries
function Remove-Pack($folders, $name) {
    if (-not (Ask-YesNo "Remove $name? If it was the last thing you added, anything you changed in the same game files yourself since then goes too.")) { Say 'Left as it was.'; return }
    Say "`n=== Removing: $name ===" Cyan
    $there = { @(Get-AddedPacks | Where-Object { $folders -contains $_.Name }) }
    $cars = @(& $there | ForEach-Object { & $installer -CarNames $_.File }); $kept = @(Get-AddedPacks | Where-Object { $folders -notcontains $_.Name } | ForEach-Object { & $installer -CarNames $_.File })
    # If nothing came after it, the game files from before it go back. The second name keeps it from matching older installs that have no name.
    $global:LASTEXITCODE = 0; & $installer @pass -Packages @("Car pack $($folders -join ', ')") -PackageRels @('mods/update/update.rpf|made by the kit') -Quiet
    if ($LASTEXITCODE -eq 1) { throw 'That step did not finish. Fix the message above, then run this again.' }
    $left = @(& $there)
    if ($left.Count) {
        # Otherwise only its own entry comes out, so what came after it stays
        $tmp = New-TempFolder
        try { $oiv = Join-Path $tmp 'Kit - Remove car pack.oiv'; New-CarPackage @() $null $oiv @{} 'car pack removal' @($left | ForEach-Object { $_.Name }); Install-Oiv $oiv } finally { Remove-TempFolder $tmp }
        $lights = [IO.Path]::Combine($pass.GamePath, 'ELS', 'pack_default')
        $also = @($left | ForEach-Object { [IO.Path]::Combine('mods', 'update', 'x64', 'dlcpacks', $_.Name, 'dlc.rpf') })
        if (Test-Path -LiteralPath $lights) { $also += @(Get-ChildItem -LiteralPath $lights -File -Filter '*.xml' | Where-Object { $cars -contains $_.BaseName -and $kept -notcontains $_.BaseName } | ForEach-Object { [IO.Path]::Combine('ELS', 'pack_default', $_.Name) }) }
        Invoke-Installer @{ RemoveFiles = $true; RemovePack = $true; Only = '(?!)'; Also = $also }
        if (@(& $there).Count) { throw "$name could not be taken out completely. Make a log file so this can be fixed." }
    }
    foreach ($f in $folders) { Clear-Done "pack:$f"; if ($f -match 'bcso rz') { Clear-Done $carset.Name } }
    Clear-Done $name
    if (Test-Path -LiteralPath $script:progress) { [IO.File]::WriteAllLines($script:progress, [string[]]@(Get-Content -LiteralPath $script:progress | Where-Object { -not $_.StartsWith("from:$name|") })) }
    Add-PackCars
    Say "$name is removed." Green
}

# One box for every car pack: the ones the kit knows, the ones in the Cars folder, and the ones already installed
function Select-Vehicles {
    $added = @(Get-AddedPacks | ForEach-Object { $_.Name }); $from = Get-PackSources $added; $known = @($from.Values | ForEach-Object { $_ }); $list = @()
    foreach ($v in $vehicles) { $list += @{ Name = $v.Name; Text = $v.Label; Set = $v; Folders = $from[$v.Name] } }
    foreach ($f in Get-Archives (Join-Path $KitRoot 'Cars')) { $list += @{ Name = $f.Name; Text = "$($f.BaseName)  (in your Cars folder)"; File = $f.Name; Folders = $from[$f.Name] } }
    foreach ($a in $added | Where-Object { $known -notcontains $_ }) { $list += @{ Name = $a; Text = $a; Folders = @($a) } }
    $pick = @(Ask-Many 'Other vehicles. Tick one to add it, or an installed one to remove it. Anything you put in the Cars folder shows up here too.' @($list | ForEach-Object { "$($_.Text)$(if ($_.Folders) { '  (installed)' })" }))
    if (-not $pick.Count) { Say 'Nothing picked.' Yellow; return }
    $pick = @($pick | ForEach-Object { $list[$_] })
    foreach ($x in $pick | Where-Object { $_.Folders }) { Remove-Pack @($x.Folders) $x.Name }
    $new = @($pick | Where-Object { -not $_.Folders }); if (-not $new.Count) { return }
    if (-not (Test-Done $limits.Name)) { Get-Set $limits; Install-Set $limits @{ KeepIni = $true } }
    foreach ($x in $new | Where-Object { $_.Set }) { Get-Set $x.Set }
    foreach ($x in $new) {
        Say "`n$($x.Name)" Cyan
        if ($x.Set) { Install-Cars (Join-Path $Store $x.Set.Folder) '' } else { Install-Cars (Join-Path $KitRoot 'Cars') '' $true $x.File }
        if ($script:lastPacks.Count) { Set-Done "from:$($x.Name)|$($script:lastPacks -join '|')"; if ($x.Set) { Set-Done $x.Name } }
    }
    Say "`nThe new cars are in the sheriff garage. Play for a bit before adding another pack, so you know this one works." Yellow
}

# A letter or sign that no installed mod uses. ELS.ini holds numbers, the others hold names.
function Get-FreeLetter {
    $g = $pass.GamePath; $used = @{}
    $ini = @(Get-ChildItem -LiteralPath $g -File -Filter '*.ini' -ErrorAction SilentlyContinue)
    foreach ($d in 'lspdfr', 'plugins', 'scripts') { $ini += @(Get-ChildItem -LiteralPath (Join-Path $g $d) -Recurse -File -Filter '*.ini' -ErrorAction SilentlyContinue) }
    foreach ($f in $ini | Where-Object { $_.Length -lt 1000000 }) {
        $els = $f.Name -eq 'ELS.ini'
        foreach ($m in [regex]::Matches([IO.File]::ReadAllText($f.FullName), '(?m)^[^;#=\r\n]+=\s*"?(\w+)')) { $v = $m.Groups[1].Value; if ($els) { if ($v -eq '190') { $v = 'OemPeriod' } elseif ($v -eq '188') { $v = 'Oemcomma' } elseif ($v -match '^(6[5-9]|[78]\d|90)$') { $v = "$([char][int]$v)" } else { continue } }; $used[$v] = $true }
    }
    foreach ($n in 'N', 'K', 'Y', 'OemPeriod', 'Oemcomma') { if (-not $used[$n]) { return $n } }
    return 'N'
}
function Find-PluginIni($n) { Get-ChildItem -LiteralPath (Join-Path $pass.GamePath 'plugins') -Recurse -File -Filter $n -ErrorAction SilentlyContinue }

# First settings for the driving add-ons, so their keys do not clash with Policing Redefined's
function Set-RideKeys($new) {
    foreach ($s in $new) {
        $f = Find-PluginIni $s.Ini | Select-Object -First 1; $t = if ($f) { [IO.File]::ReadAllText($f.FullName) } else { '' }; $n = $t
        if ($s.Name -eq 'Seatbelt') {
            $k = Get-FreeLetter; $n = [regex]::Replace($t, '(?im)^(\s*"?(?:SeatbeltKeyboardKey|SeatbeltKey|KeyboardKey)"?\s*[=:]\s*"?)\w+', "`${1}$k"); if ($n -eq $t) { $n = [regex]::Replace($t, '(?im)^([^;#=:\r\n]*(?<!Modifier)Key\w*\s*[=:]\s*"?)(LControlKey|LeftControl|LControl)\b', "`${1}$k") }
            if ($n -eq $t) { Write-Log "Seatbelt settings: $(if ($f) { $f.FullName } else { 'no file' }): $((@($t -split '\r?\n' | Where-Object { $_ -match '(?i)key' } | Select-Object -First 8)) -join ' / ')" }
            if ($n -ne $t) { Say "Seatbelt: press $(@{ OemPeriod = '. (period)'; Oemcomma = ', (comma)' }[$k] + $(if ($k.Length -eq 1) { $k })) to buckle and unbuckle." Yellow }
            else { Say 'Seatbelt: it uses Left Ctrl, which is also part of Ctrl + B for backup. Change it in Edit controls, or type OpenSeatbeltSettings in the F4 console.' Yellow }
        }
        if ($s.Name -eq 'Speedometer') {
            $n = [regex]::Replace($t, '(?im)^(\s*DefaultUnit\s*=\s*"?)km/?h\b', { param($m) $m.Groups[1].Value + $(if ($m.Value -cmatch 'K') { 'MPH' } else { 'mph' }) })
            $mph = $n -ne $t
            $n = [regex]::Replace($n, '(?im)^([^;#=\r\n]*=\s*"?)F10\b', '${1}None')
            if (-not $mph) { Say 'Speedometer: if it shows km/h, press F10 in the game to switch to MPH.' Yellow }
        }
        if ($s.Name -eq 'Blinkers') { Say 'Blinkers: Left and Right arrow to signal, Down arrow for hazards. Same key again turns them off. They only work in police cars, and menus that use the arrows will set them off too.' Yellow }
        if ($n -ne $t) { foreach ($x in Find-PluginIni $s.Ini) { if ([IO.File]::ReadAllText($x.FullName) -eq $t) { [IO.File]::WriteAllText($x.FullName, $n) } } }
    }
}

# An F key that no installed mod uses. Keys are written as names (F7), or as numbers in ELS.ini.
function Get-FreeKey {
    $g = $pass.GamePath; $used = @{}
    $ini = @(Get-ChildItem -LiteralPath $g -File -Filter '*.ini' -ErrorAction SilentlyContinue)
    foreach ($d in 'lspdfr', 'plugins', 'scripts', 'AddonSpawner') { $ini += @(Get-ChildItem -LiteralPath (Join-Path $g $d) -Recurse -File -Filter '*.ini' -ErrorAction SilentlyContinue) }
    foreach ($f in $ini | Where-Object { $_.Length -lt 1000000 }) {
        $t = [IO.File]::ReadAllText($f.FullName)
        foreach ($m in [regex]::Matches($t, '(?im)^[^;#=\r\n]+=[^;\r\n]*?\bF(\d{1,2})\b')) { $used[[int]$m.Groups[1].Value] = $true }
        if ($f.Name -eq 'ELS.ini') { foreach ($m in [regex]::Matches($t, '(?m)^[^;#=\r\n]+=\s*(1[12]\d)\b')) { $used[[int]$m.Groups[1].Value - 111] = $true } }
    }
    foreach ($n in 7, 6, 11, 9, 10) { if (-not $used[$n]) { return $n } }
    return 7
}

function Add-TimeMenu {
    if (-not @(Resolve-Have @($menyoo)).Count) { return }
    $ini = [IO.Path]::Combine($pass.GamePath, 'menyooStuff', 'menyooConfig.ini'); $had = Test-Path -LiteralPath $ini
    $script:gotTag = ''; Get-Set $menyoo
    Install-Set $menyoo @{ KeepIni = $true }
    if (-not (Test-Game 'Menyoo.asi')) { Clear-Done $menyoo.Name; throw 'Menyoo did not go in. Check that the download is MenyooSP.zip.' }
    if ($script:gotTag -and (Get-Numbers $script:gotTag).Count) { Save-Version 'Menyoo' ((Get-Numbers $script:gotTag) -join '.') }
    $t = [IO.File]::ReadAllText($ini)
    if (-not $had) {
        # It opens with F8, which callout packs use. Its free camera (F3) and object editor (F9) stay in its menus without a key.
        $n = Get-FreeKey
        foreach ($k in @(@('open_key', (111 + $n)), @('SpoonerModeHotkey', 0), @('FreeCamButton', 0))) { $t = [regex]::Replace($t, "(?m)^(\s*$($k[0])\s*=\s*)\d+", "`${1}$($k[1])") }
        [IO.File]::WriteAllText($ini, $t)
    }
    $key = if ($t -match '(?m)^\s*open_key\s*=\s*(\d+)' -and [int]$Matches[1] -ge 112 -and [int]$Matches[1] -le 123) { "F$([int]$Matches[1] - 111)" } else { 'its key' }
    Say "`nIn the game, press $key, then pick Time Options. Night (23:00) jumps to night, and Hour moves one hour at a time." Yellow
    Say 'Turn on Pause Clock Time there to keep it that way. You can change the key with Edit controls.' Yellow
    Say 'Its other menus have cheats. Story mode only.' Yellow
}

# Reads how the cars in your packs drive. Cars with their own numbers do not follow Drive V.
function Show-CarHandling {
    $packs = @(Get-AddedPacks); if (-not $packs.Count) { Say 'You have no added police cars.' Yellow; return }
    Say "`nReading how your police cars drive..." Cyan; $own = 0; $bad = 0; $all = 0
    foreach ($k in $packs) {
        $cars = @(& $installer -CarHandling $k.File)
        if (-not $cars.Count) { if (@(& $installer -CarNames $k.File).Count) { Say "$($k.Name): its handling could not be read" Yellow }; continue }
        Say "`n$($k.Name)" Cyan
        foreach ($c in $cars) { $all++; if ($c.Own) { $own++ }; if ($c.Notes.Count) { $bad++ }; Say "  $(Format-Handling $c)" $(if ($c.Notes.Count) { 'Yellow' } else { 'Gray' }) }
    }
    if (-not $all) { return }
    Say "`n$own of $all cars have their own handling$(if ($bad) { ". Cars with a number that looks wrong: $bad" } else { '. None of the numbers look broken' })." $(if ($bad) { 'Yellow' } else { 'Green' })
    if ($own) { Say 'Those keep their own feel with Drive V. The rest follow it.' }
    Say 'These numbers also go in the log file.'
}

function Set-Driving {
    $i = Ask-Choice 'Realistic driving' @((Get-Label @{ Label = 'Add Drive V: realistic weight, grip, power and crash damage'; Name = $driving.Name; Mods = @($driving.Mods[-1]) }), 'Check how my police cars drive', 'Cancel')
    if ($i -eq 1) { Show-CarHandling; return }
    if ($i -ne 0) { return }
    if (-not @(Resolve-Have @($driving)).Count) {
        if ((Test-Game 'AddonSpawner.asi') -and -not @(@($trafficCars) + $driving | Where-Object { Test-Have $_ }).Count) { Remove-Set $helper }
        return
    }
    if (-not (Test-Done $limits.Name)) { Get-Set $limits; Install-Set $limits @{ KeepIni = $true } }
    Get-Set $driving
    Say "`nIf it asks which package, pick the main Drive V one, not traffic or AI." Yellow
    Install-SetPlus $driving
    Say "`nBrakes and grip are weaker, like a real car, so slow down earlier." Yellow
    if (Test-Done 'Traffic Variety') { Say 'Drive V and Traffic Variety share a file, so some of the traffic cars may change.' Yellow }
    Show-CarHandling
}

# The brightness VisualV itself uses, read from its download
function Get-VisualVLights {
    $v = $graphics[0]; $src = Join-Path $Store $v.Folder; $r = @{}
    if (-not (Test-Done $v.Name) -or -not (Test-Path -LiteralPath $src)) { return $r }
    $f = Get-ChildItem -LiteralPath $src -File | Where-Object { $_.Name -match $v.Mods[-1].Match } | Sort-Object LastWriteTime -Descending | Select-Object -First 1
    if (-not $f) { return $r }
    $tmp = New-TempFolder
    try {
        if ($f.Extension -eq '.oiv') { Copy-Item -LiteralPath $f.FullName $tmp } else { Expand-Packages $f $tmp }
        $o = Get-ChildItem -LiteralPath $tmp -Recurse -File | Where-Object { $_.Name -match $v.Main } | Select-Object -First 1; if (-not $o) { return $r }
        $zip = [IO.Compression.ZipFile]::OpenRead($o.FullName)
        try {
            $e = $zip.Entries | Where-Object { $_.Name -eq 'visualsettings.dat' } | Select-Object -First 1; if (-not $e) { return $r }
            $rd = New-Object IO.StreamReader $e.Open(); try { $t = $rd.ReadToEnd() } finally { $rd.Close() }
        } finally { $zip.Dispose() }
        foreach ($m in [regex]::Matches($t, '(?m)^\s*(car\.(?:default|siren)light\.(?:day|night)\.emissive\.on)\s+([\d.]+)')) { $r[$m.Groups[1].Value] = $m.Groups[2].Value }
    } finally { Remove-TempFolder $tmp }
    return $r
}

function Install-Lights($lines, $track) {
    $tmp = New-TempFolder
    try { $o = Join-Path $tmp $lightPackage; New-CarPackage @() $null $o @{} 'police lights' @() $lines; Install-Oiv $o $track } finally { Remove-TempFolder $tmp }
}

function Set-PoliceLights {
    $name = 'Brighter police lights'; $on = Test-Done $name
    $opts = @($lightLevels | ForEach-Object { "$($_.Name)$(if ($on -and (Test-Done "lights:$($_.Name)")) { ' (now)' })" }); if ($on) { $opts += 'Back to normal' }
    $i = Ask-Choice 'How bright should police lights be? Start with Bright if you use VisualV.' ($opts + 'Cancel')
    $rels = @('mods/update/update.rpf|made by the kit')
    if ($i -lt $lightLevels.Count) {
        $l = $lightLevels[$i]; $lines = @{}
        foreach ($k in 'default', 'siren') { $lines["car.${k}light.day.emissive.on"] = "$($l.Day).0"; $lines["car.${k}light.night.emissive.on"] = "$($l.Night).0" }
        # Going from one level to another needs no second backup, as long as nothing else came after the first
        $global:LASTEXITCODE = 0; & $installer @pass -Packages @($lightPackage) -PackageRels $rels -Check; $track = $LASTEXITCODE -ne 0
        Install-Lights $lines $track
        foreach ($x in $lightLevels) { Clear-Done "lights:$($x.Name)" }; Set-Done $name; Set-Done "lights:$($l.Name)"
        Say "`nPolice lights are set to $($l.Name). Look at them at night on light stage 3, with Post FX and Shaders on Very High." Yellow
        Say 'Some other lights, like taxi signs, get brighter too. Click this again to change it.' Yellow
        return
    }
    if (-not $on -or $i -ne $lightLevels.Count) { return }
    if (-not (Ask-YesNo 'This puts back the game files from before the brighter lights. Anything you changed in them yourself with OpenIV since then goes too. Go on?')) { Say 'Left as it was.'; return }
    $global:LASTEXITCODE = 0; & $installer @pass -Packages @($lightPackage) -PackageRels $rels -Quiet
    if ($LASTEXITCODE -eq 1) { throw 'That step did not finish. Fix the message above, then run this again.' }
    if ($LASTEXITCODE -ne 0) {
        $lines = Get-VisualVLights
        if (-not $lines.Count) { Say 'Another mod changed the same game files after this, so the old numbers cannot be put back on their own. Remove the newer mod first, then click this again.' Yellow; return }
        Say "Something else came after the brighter lights, so only VisualV's own numbers go back."
        Install-Lights $lines $true
    }
    foreach ($x in $lightLevels) { Clear-Done "lights:$($x.Name)" }; Clear-Done $name
    Say 'Police lights are back to normal.' Green
}

function Set-Graphics {
    $f = [IO.Path]::Combine([Environment]::GetFolderPath('MyDocuments'), 'Rockstar Games', 'GTA V', 'settings.xml')
    if (-not (Test-Path -LiteralPath $f) -or (Test-Done 'graphics')) { return }
    if (-not (Ask-YesNo "`nApply the suggested graphics settings (MSAA off, FXAA on, no Ultra grass, extended distance 0)?")) { return }
    if (-not (Test-Path -LiteralPath "$f.kit-backup")) { Copy-Item -LiteralPath $f "$f.kit-backup" }
    $d = New-Object Xml.XmlDocument; $d.Load($f)
    $want = @{ MSAA = '0'; FXAA_Enabled = 'true'; TXAA_Enabled = 'false'; MaxLodScale = '0.000000' }
    foreach ($k in $want.Keys) { $n = $d.SelectSingleNode("//graphics/$k"); if ($n) { $n.SetAttribute('value', $want[$k]) } }
    $g = $d.SelectSingleNode('//graphics/GrassQuality'); if ($g -and [int]$g.GetAttribute('value') -gt 2) { $g.SetAttribute('value', '2') }
    $d.Save($f); Set-Done 'graphics'; Say 'Graphics settings applied' Green
}

function New-PlayShortcut {
    try {
        $l = (New-Object -ComObject WScript.Shell).CreateShortcut((Join-Path ([Environment]::GetFolderPath('Desktop')) 'Play LSPDFR.lnk'))
        $l.TargetPath = Join-Path $pass.GamePath 'RAGEPluginHook.exe'; $l.WorkingDirectory = $pass.GamePath; $l.Save()
        Say 'Added "Play LSPDFR" to your desktop' Green
    } catch { Say 'Could not make a desktop shortcut. Start RAGEPluginHook.exe from the GTA V folder.' Yellow }
}

try {
    $installer = Join-Path $PSScriptRoot 'Install-LSPDFR.ps1'; $pass = @{}; $build = 0
    if (-not $Stage) {
        Say "LSPDFR SETUP KIT`n" Cyan
        Say '  1  Set up everything: LSPDFR, plugins, CAD, lighting, police cars'
        Say '  2  LSPDFR, plugins and CAD only'
        Say '  3  Other vehicles: add or remove car packs'
        Say '  4  Add Real Traffic AI'
        Say '  5  Add AI voice dispatch: AIDispatch or BlueLine Realism'
        Say '  6  Add callout packs'
        Say '  7  Add the minimap with street names and postal numbers'
        Say '  8  Add the location display (SimpleHUD)'
        Say '  9  Add the forest map'
        Say '  10 Undo everything'
        Say '  11 Make a log file for troubleshooting'
        Say '  12 Check and repair'
        Say "  13 Add realism add-ons: stops, spotlight, weapons, events, gas, seatbelt, blinkers, chases, traffic, radar, sounds, uniforms"
        Say "  14 Check for mod updates"
        Say '  15 Update this kit'
        Say '  16 Add a graphics mod'
        Say "  17 Add more kinds of cars to traffic"
        Say "  18 Brighter police lights"
        Say "  19 Trainer (time of day)"
        Say "  20 Realistic driving"
        Say "  21 Keep downloads on another drive`n"
        $Stage = (Read-Host 'Pick 1-21').Trim()
    }
    if (@(1..21 | ForEach-Object { "$_" }) -notcontains $Stage) { throw 'Pick a number from 1 to 21.' }
    if ($Stage -eq '15') { Update-Kit; return }
    if ($Stage -eq '21') {
        if (-not $DownloadsTo) { Say "Now: $(if ($Custom) { $Custom } else { 'the normal places' })"; $DownloadsTo = (Read-Host "Paste the new folder, or type normal").Trim() }
        if (-not $DownloadsTo) { throw 'No folder was given.' }
        Write-Log "---- Moving the downloads folder to $DownloadsTo ----"; Move-Store $DownloadsTo; return
    }
    if (-not $GamePath) { $GamePath = & $installer -FindOnly }
    if ($Stage -eq '11') { & (Join-Path $PSScriptRoot 'Report.ps1') -GamePath $GamePath; return }
    Write-Log "---- Started step $Stage ----"
    if (-not $GamePath) { $GamePath = (Read-Host 'Paste the path of your GTA V folder (the one with GTA5.exe)').Trim('" ') }
    if (-not (Test-Path -LiteralPath (Join-Path $GamePath 'GTA5.exe'))) { throw "GTA5.exe is not in '$GamePath'. This kit is for GTA V Legacy, not Enhanced." }
    $pass.GamePath = $GamePath

    if ($Stage -eq '10') {
        Assert-Closed
        if (-not (Ask-YesNo 'Undo everything this kit installed? This also resets mods\update\update.rpf')) { return }
        # Put back any keys changed in Edit controls first
        $keys = Join-Path $GamePath '_LSPDFR_Kit_Keys'
        if (Test-Path -LiteralPath $keys) {
            $keys = (Get-Item -LiteralPath $keys).FullName
            foreach ($f in Get-ChildItem -LiteralPath $keys -Recurse -File) {
                $to = Join-Path $GamePath $f.FullName.Substring($keys.Length).TrimStart('\', '/')
                if (Test-Path -LiteralPath $to) { Copy-Item -LiteralPath $f.FullName $to -Force }
            }
            Remove-Item -LiteralPath $keys -Recurse -Force
        }
        Invoke-Installer @{ UndoAll = $true; Yes = $true }
        $f = [IO.Path]::Combine([Environment]::GetFolderPath('MyDocuments'), 'Rockstar Games', 'GTA V', 'settings.xml')
        if (Test-Path -LiteralPath "$f.kit-backup") { Move-Item -LiteralPath "$f.kit-backup" $f -Force }
        # Steps run again next time; downloads are kept
        if (Test-Path -LiteralPath $script:progress) { Remove-Item -LiteralPath $script:progress }
        return
    }
    Test-GameBuild
    if ($Stage -ne '14') { Assert-Closed }
    Confirm-Store; Import-OldKits
    if ($Stage -eq '14') { Restore-Progress; Update-Mods; return }
    if ($Stage -eq '12') { Repair-Install; return }
    Restore-Progress
    if ($Stage -eq '3') { Import-OldCars; Select-Vehicles; return }
    if ($Stage -eq '4') { if (@(Resolve-Have @($traffic)).Count) { Get-Set $traffic; Install-Set $traffic }; return }

    if ($Stage -eq '5') {
        if (-not $VoiceMod) { Say "`n  1  AIDispatch: basic 10-codes, needs a Gemini key"
        Say "  2  BlueLine Realism: paid, full 10-codes by state, needs Gemini and Groq keys`n" }
        $v = $VoiceMod; if (-not $v) { $v = (Read-Host 'Pick 1 or 2').Trim() }
        if ('1', '2' -notcontains $v) { throw 'Pick 1 or 2.' }
        Add-Voice $voice[[int]$v - 1]; return
    }

    if ($Stage -eq '6') {
        Assert-Base
        $picked = @(Ask-Many 'Which callout packs do you want?' @($callouts | ForEach-Object { Get-Label $_ }))
        if (-not $picked.Count) { Say 'Nothing picked.' Yellow; return }
        $sets = @(Resolve-Have @($picked | ForEach-Object { $callouts[$_] })); if (-not $sets.Count) { return }
        foreach ($s in $sets) { if (-not (Test-Done $s.Name)) { Get-Set $s } }
        foreach ($s in $sets) { Install-Callouts $s }
        if ($sets | Where-Object { $_.Name -eq 'MCCallouts' }) { Set-ReloadKey; Say "`nMCCallouts: once the game has loaded, press Insert so the interiors load." Yellow }
        Say "`nPlay a shift before adding anything else, so you know these work." Cyan; return
    }
    if ($Stage -eq '13') {
        Assert-Base; Remove-Retired
        $picked = @(Ask-Many 'Which realism add-ons do you want?' @($realism | ForEach-Object { Get-Label $_ }))
        if (-not $picked.Count) { Say 'Nothing picked.' Yellow; return }
        $sets = @(Resolve-Have @($picked | ForEach-Object { $realism[$_] })); if (-not $sets.Count) { return }
        $eup = @($sets | Where-Object { $_.NeedsPackage })
        $suit = @($eup | Where-Object { $_.Name -eq 'Uniforms' })
        if ($suit.Count -and -not (Test-Done $limits.Name)) { Get-Set $limits; Install-Set $limits @{ KeepIni = $true } }
        $new = @($sets | Where-Object { $_.Ini -and -not (Find-PluginIni $_.Ini) })
        foreach ($s in $sets) { if (-not (Test-Done $s.Name)) { Get-Set $s } }
        # Riskier Traffic Stops asks for its own settings file to be replaced
        foreach ($s in $sets) { if (-not $s.NeedsPackage) { Install-Set $s $(if ($s.Name -eq 'Riskier Traffic Stops') { @{} } else { @{ KeepIni = $true } }) } }
        Copy-Json
        foreach ($s in $eup) { Install-SetPlus $s }
        Say ''; Set-RideKeys $new
        Set-EditorKey
        $left = Get-Problems
        if ($left.Count) { Say "`nStill needs attention. Click Check and repair:" Yellow; $left | ForEach-Object { Say "  - $($_.Text)" Yellow } }
        Say "`nSpotlight, Seatbelt, Blinkers, Speedometer, Keep The Door Open, EUP Menu and Damage Tracker only run if RAGE loads all plugins on startup: hold Shift while starting Play LSPDFR, then the Plugins tab." Yellow
        if ($sets | Where-Object { $_.Name -eq 'Spotlight' }) { Say 'Spotlight moves with Numpad 2, 4, 6 and 8, and Callout Interface also uses Numpad 6. Run the Key setup wizard in Edit controls to sort that out.' Yellow }
        if ($sets | Where-Object { $_.Name -eq 'Gas' }) { Say 'Gas: fill up a patrol car early in your first shift, to see how it works and if it charges you.' Yellow }
        $has = { param($n) @($sets | Where-Object { $_.Name -eq $n }).Count }
        if (& $has 'Smart Pursuit') { Say 'Smart Pursuit: do not add a second pursuit AI mod. Its README suggests three lines for lspdfr.ini, which the kit leaves alone.' Yellow }
        if (& $has 'Legacy Radar') { Say 'Legacy Radar: Left Ctrl + I for speed, Right Ctrl + I for plates, Shift + O to move it. It only works in a police car with the siren off.' Yellow }
        if (& $has 'Keep The Door Open') { Say 'Keep The Door Open: tap F to get out and leave the door open, hold F to close it.' Yellow }
        if (& $has 'Weapon sounds') { Say 'Weapon sounds are much louder than normal. Start with SFX volume at 50 to 60 percent.' Yellow; if ((Test-Done 'Siren sounds') -and -not (& $has 'Siren sounds')) { Say 'They can change the siren sounds too. If your sirens sound wrong, pick Siren sounds again and choose Install again.' Yellow } }
        if ($suit.Count) { Say 'EUP uniforms need a multiplayer character. Press F11 in the game to make one.' Yellow }
        return
    }
    if ($Stage -eq '16') {
        Assert-Base
        $i = Ask-Choice 'Which graphics mod? Only one can be used at a time.' (@($graphics | ForEach-Object { Get-Label $_ }) + 'Cancel')
        if ($i -ge $graphics.Count) { return }
        $g = $graphics[$i]; if (-not @(Resolve-Have @($g)).Count) { return }
        foreach ($o in $graphics | Where-Object { $_.Name -ne $g.Name -and (Test-Have $_) }) {
            if (-not (Ask-YesNo "$($o.Name) has to come out first. Remove it?")) { Say 'Nothing was changed.'; return }
            Remove-Set $o; if (Test-Have $o) { return }
        }
        Get-Set $g
        if ($g.Name -eq 'NaturalVision') { Say "`nThis one is large, so unpacking can take several minutes." Yellow }
        Install-SetPlus $g
        if (-not (Test-Done $g.Name)) { return }
        if (Test-Done 'Brighter police lights') {
            # It brings its own brightness numbers
            Clear-Done 'Brighter police lights'; foreach ($x in $lightLevels) { Clear-Done "lights:$($x.Name)" }
            Say "`nThis reset the police lights. Click Brighter police lights to set them again." Yellow
        }
        Say "`nIn the game's graphics settings, use DirectX 11 and turn MSAA off." Yellow
        if ($g.Name -eq 'NaturalVision') {
            if (-not (Test-Game 'GTAV.ResourceAdjuster.asi')) { Say 'Now click Check and repair, which adds Resource Adjuster. Without it, roads and buildings can vanish.' Yellow }
            if (-not ((Test-Game 'dxgi.dll') -or (Test-Game 'dxgi.asi') -or (Test-Game 'd3d11.dll'))) { Say 'Its ReShade files were not recognized, so copy them from the ReShade folder in the download to beside GTA5.exe yourself. RTX and DLSS need them.' Yellow }
            if ((Test-Game 'HeapAdjuster.asi') -and (Test-Game 'GTAV.HeapAdjuster.asi')) { Say 'It brought a second HeapAdjuster. Click Check and repair, which takes one out.' Yellow }
            Say 'If textures look blurry, set Texture Quality one step lower and restart the game. It can look sharper that way.' Yellow
            Say 'RTX lighting and DLSS are in the NVE ReShade Graphics menu in the game. RTX needs an RTX 20 series card or newer.' Yellow
            Say 'Play LSPDFR may not start with it. If so: start GTA V from Steam, wait for its main menu, open RAGEPluginHook.exe, and pick Story Mode once it has loaded.' Yellow
        }
        return
    }
    if ($Stage -eq '20') { Assert-Base; Set-Driving; return }
    if ($Stage -eq '19') { Assert-Base; Remove-Retired; Add-TimeMenu; return }
    if ($Stage -eq '18') { Assert-Base; Set-PoliceLights; return }
    if ($Stage -eq '17') {
        Assert-Base
        $i = Ask-Choice 'Which traffic mod? Only one can be used at a time.' (@($trafficCars | ForEach-Object { Get-Label $_ }) + 'Cancel')
        if ($i -ge $trafficCars.Count) { return }
        $g = $trafficCars[$i]
        if (-not @(Resolve-Have @($g)).Count) {
            if ((Test-Game 'AddonSpawner.asi') -and -not @(@($trafficCars) + $driving | Where-Object { Test-Have $_ }).Count) { Remove-Set $helper }
            return
        }
        foreach ($o in $trafficCars | Where-Object { $_.Name -ne $g.Name -and (Test-Have $_) }) {
            if (-not (Ask-YesNo "$($o.Name) has to come out first. Remove it?")) { Say 'Nothing was changed.'; return }
            Remove-Set $o; if (Test-Have $o) { return }
        }
        if (-not (Test-Done $limits.Name)) { Get-Set $limits; Install-Set $limits @{ KeepIni = $true } }
        Get-Set $g
        Install-SetPlus $g
        Say "`nDrive around for a few minutes to see the new cars. They come in gradually." Yellow
        Say 'Add-On Vehicle Spawner keeps the online cars from vanishing. F5 opens its menu. You can change that key in AddonSpawner\settings_menu.ini.' Yellow
        return
    }
    if ($Stage -eq '7') {
        Assert-Base; $minimap.NeedsPackage = $true
        if (-not @(Resolve-Have @($minimap)).Count) { return }
        if (-not (Test-Done $minimap.Name)) { Get-Set $minimap }
        Install-SetPlus $minimap
        Say "`nIf the map flickers or zooms by itself while driving, press Z to turn on RadarZoom." Yellow
        return
    }
    if ($Stage -eq '8') {
        Assert-Base
        if (-not @(Resolve-Have @($location)).Count) { return }
        if (-not (Test-Done $location.Name)) { Get-Set $location }
        Install-SetPlus $location
        if (Test-Done $minimap.Name) { Say "`nIts postal numbers do not match the street-name map, so turn postals off in SimpleHUD.ini." Yellow }
        return
    }
    if ($Stage -eq '9') {
        Assert-Base; $forest.NeedsPackage = $true
        if (-not @(Resolve-Have @($forest)).Count) { return }
        if (-not (Test-Done $limits.Name)) { Get-Set $limits; Install-Set $limits @{ KeepIni = $true } }
        if (-not (Test-Done $forest.Name)) { Get-Set $forest }
        Install-SetPlus $forest; return
    }

    $sets = @($core, $plugins); if ($Stage -eq '1') { $sets += $lights, $limits }
    Say "`nFirst, the downloads. You click download on each page and this does the rest."
    foreach ($s in $sets) { if (-not (Test-Done $s.Name)) { Get-Set $s } }
    if ($Stage -eq '1' -and -not (Test-Done $carset.Name)) { Get-Set $carset }
    foreach ($s in $sets) { Install-Set $s }
    if ($Stage -eq '1') { Install-Cars (Join-Path $Store $carset.Folder) $carset.Name }
    $left = Get-Problems
    if ($left.Count) { Say "`nSomething still needs attention. Click Check and repair:" Yellow; $left | ForEach-Object { Say "  - $($_.Text)" Yellow } }
    Set-Graphics
    New-PlayShortcut
    Say "`nAll set. Turn BattlEye off in your launcher, then use Play LSPDFR. Story mode only." Cyan
} catch { Say "`nStopped: $($_.Exception.Message)" Red; Write-Log "DETAILS: $($_.Exception.GetType().FullName)`r`n$($_.ScriptStackTrace)"; exit 1 }

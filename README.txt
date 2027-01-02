LSPDFR SETUP KIT - GTA V LEGACY (PC)

BEFORE YOU START
  - Back up your GTA V folder. Leave about 20 GB free.
  - Start GTA V story mode once, then close it.
  - Install 7-Zip (7-zip.org). Some of the mods are .rar files.
  - Turn BattlEye off for GTA V in your launcher.

OPEN "LSPDFR Setup Kit.exe" AND CLICK "Set up everything"
  Extract the whole zip first. The exe needs the files folder beside it.
  Windows may warn you, because the exe is not signed: More info, Run anyway.
  If Windows blocks it completely, use "Open without the exe.bat" in the files
  folder. It opens the same window. "Text menu.bat" is a plain text version.
  1. It gets what it can from GitHub and opens the official page for each
     other mod. Click download; it picks the file up by itself.
     If it asks whether a file is the right download, answer yes or no.
  2. It installs LSPDFR, the plugins, the CAD and the lighting.
  3. It asks you to set up OpenIV once: Tools > ASI Manager > OpenIV.ASI.
  4. OpenIV opens the car installer. Click Install, choose the MODS FOLDER.
  5. It adds the cars to the sheriff garage, offers graphics settings, and
     puts "Play LSPDFR" on your desktop.
  If it stops, run it again. It continues where it left off.
  If Windows says access denied, use Reopen as administrator.

PLAY
  Use Play LSPDFR. Story mode only, never GTA Online.
  CAD: go on duty and open the address shown in-game, usually
  http://127.0.0.1:9000

EXTRAS (ADD ONE AT A TIME, PLAY A SHIFT AFTER EACH)
  Callout packs       SuperCallouts, TACSIMS (rural), MCCallouts, ChillLS
                      and Kuchera.
                      MCCallouts also needs helper mods; the kit adds them.
                      Press Insert once in-game so its interiors load.
  Minimap             Street names and postal numbers on the map. If it
                      flickers or zooms by itself, press Z (RadarZoom).
                      Goes in through OpenIV: choose the MODS FOLDER.
  Location display    SimpleHUD: road, county, heading, speed limit.
                      Its postal numbers differ from the map's, so with both
                      installed, turn postals off in SimpleHUD.ini.
  Forest map          Thicker woods. Also through OpenIV.
  Realism add-ons     Riskier Traffic Stops, Spotlight, Deadly Weapons,
                      Immersive Ambient Events, gas, seatbelt, blinkers,
                      a speedometer, Smart Pursuit, MTFO (traffic moves over),
                      Legacy Radar, Keep The Door Open, radio chatter, Better
                      Euphoria, weapon sounds, siren sounds and EUP uniforms.
                      Tick the ones you want. Euphoria, the weapon and siren
                      sounds and EUP go in through OpenIV.
  Other vehicles      A box with every car pack: ones the kit can get, ones
                      you put in the Cars folder, and ones you have. Tick one
                      to add it, or an installed one to remove it.
  Graphics mod        VisualV, or NaturalVision Evolved with RTX lighting and
                      DLSS. One at a time. Both go in through OpenIV.
  Brighter police     Three levels, for ELS and normal police lights. Goes in
  lights              through OpenIV. Click it again to change or undo it.
  Realistic driving   Drive V: real weight, grip, power and crash damage. It
                      can also list how each car in your packs drives, and
                      point out numbers that look wrong. Goes in through
                      OpenIV.
  Traffic cars        Los Angeles Traffic or Traffic Variety: more kinds of
                      cars on the road. One at a time, through OpenIV. Also
                      adds Add-On Vehicle Spawner (F5 in the game), because
                      online cars vanish in story mode without it.
  Trainer             Menyoo. Its Time Options jump to night, noon
                      or any hour, and can stop the clock. The kit picks a
                      free key for it and tells you which.

AI VOICE DISPATCH (OPTIONAL)
  After LSPDFR works, click AIDispatch or BlueLine Realism.
    AIDispatch         basic 10-codes, needs a Gemini key
    BlueLine Realism   paid on Patreon, 10-codes by state, needs Gemini
                       and Groq keys
  Only one can run at a time. To switch, click the other one;
  the script turns the first one off and keeps its settings.
  You enter the API keys yourself in the mod's settings file.
  oklahoma-dispatch-codes.txt has Oklahoma codes to paste into BLR's prompt.

CONTROLS
  Click Edit controls, then Key setup wizard. It asks about only the keys you
  use most, suggests free ones, or fixes the clashes for you.
  Or do it by hand: Edit controls shows every mod's keys. Click an action, then
  click Change key, and press the new key. Yellow means another mod uses the
  same key. Click Save, then restart the game if it is open.
  Go on duty once first: some mods only create their key settings then.
  GTA's own controls are still changed in the game's pause menu.

NOT MUCH ROOM ON C:?
  Click Change beside Downloads and pick a folder on another drive. Downloads
  you already have move there, and mods are kept and unpacked there from then
  on. If your browser saves somewhere else, the kit moves each mod over once it
  has downloaded. It can also delete extra copies left in your Windows Downloads
  folder; it asks first. OpenIV and Windows still use a little room on C:.

CHECK AND REPAIR
  Looks for missing or wrong files in what is installed, then fixes them.
  Works with a new copy of this kit on an older install.

REMOVING A MOD
  Click the button of a mod you already have and choose Remove. Files it shares
  with other mods stay. Map, forest, uniform, graphics and traffic car mods also
  change game files, so the one you added last has to come out first. Car packs come out
  one at a time under Other vehicles. LSPDFR itself comes out with Undo
  everything.

UPDATING YOUR MODS
  Check for mod updates looks up the newest version of what you have. Click the
  mods you want and Update selected, or Update all. Your settings and keys are
  kept. Mods from Nexus and gta5-mods have to be checked by hand.

UPDATING THE KIT
  Extract the new kit to its own folder. It finds an older kit in Downloads,
  Desktop, Documents, next to it or in the GTA V folder, and copies the mod files
  already downloaded there. The older kit is not changed.

IF IT CRASHES
  Click Check and repair first.
  Click Make a log file. It puts LSPDFR-log.txt on your desktop with the game
  and mod logs, and hides API keys, your Windows name and emails.
  Click Undo everything, then LSPDFR, plugins and CAD only. If that works, the problem is lighting or cars.
  After a GTA V update, expect a crash until the mods update too.

UNDO
  Undo everything restores the files the kit replaced and removes what it added,
  including mods\update\update.rpf. Anything you added to that file yourself
  after using the kit is lost. Backups are in _LSPDFR_Kit_Backups in your
  GTA V folder; they can be large.

DO NOT add Stop The Ped, Ultimate Backup or CompuLite. They conflict with
Policing Redefined.
The kit clears the Windows "downloaded file" block on what it installs, so
only use files from the pages it opens.

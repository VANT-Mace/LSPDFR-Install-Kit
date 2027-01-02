// The LSPDFR Setup Kit window. It only shows buttons and text; Setup.ps1 does the work.
using System;
using System.Collections.Generic;
using System.Diagnostics;
using System.Drawing;
using System.IO;
using System.Text;
using System.Windows.Forms;

[assembly: System.Reflection.AssemblyTitle("LSPDFR Setup Kit")]
[assembly: System.Reflection.AssemblyVersion("0.4.8.0")]

namespace LspdfrKit
{
    public static class App
    {
        [STAThread]
        public static void Run(string kit)
        {
            Application.EnableVisualStyles();
            Application.Run(new MainForm(kit));
        }
        [STAThread]
        public static void Main(string[] args)
        {
            string kit = args.Length > 0 ? args[0] : AppDomain.CurrentDomain.BaseDirectory.TrimEnd('\\', '/');
            if (!File.Exists(Path.Combine(kit, Path.Combine("files", "Setup.ps1"))))
            {
                MessageBox.Show("The files folder is missing. Extract the whole zip first, then open LSPDFR Setup Kit.exe from the extracted folder.", "LSPDFR Setup Kit");
                return;
            }
            Run(kit);
        }
    }

    class MainForm : Form
    {
        static readonly Color Bg = Color.FromArgb(24, 28, 36), Card = Color.FromArgb(34, 40, 51), Line = Color.FromArgb(52, 60, 75),
            Fg = Color.FromArgb(230, 234, 240), Dim = Color.FromArgb(152, 162, 178), Blue = Color.FromArgb(47, 111, 224),
            Green = Color.FromArgb(88, 196, 128), Yellow = Color.FromArgb(236, 190, 84), Red = Color.FromArgb(240, 110, 104);

        readonly string kit, shell;
        string game = "";
        Process proc;
        bool stopping, restart;
        readonly List<Button> actions = new List<Button>();
        readonly Dictionary<string, Label> status = new Dictionary<string, Label>();
        readonly RichTextBox log = new RichTextBox();
        readonly Label pathLabel = new Label(), downLabel = new Label(), stateLabel = new Label(), askLabel = new Label();
        readonly Panel askPanel = new Panel();
        readonly FlowLayoutPanel askButtons = new FlowLayoutPanel();
        readonly ProgressBar bar = new ProgressBar();
        Button play, skip, stop, change, moveDown, admin, logButton, copy;

        public MainForm(string kitFolder)
        {
            kit = kitFolder;
            string s = Environment.GetEnvironmentVariable("LSPDFR_KIT_SHELL");
            shell = string.IsNullOrEmpty(s) ? "powershell.exe" : s;
            Text = "LSPDFR Setup Kit";
            BackColor = Bg; ForeColor = Fg;
            Font = new Font("Segoe UI", 9.5f);
            ClientSize = new Size(1060, 903); MinimumSize = new Size(1000, 700);
            try { Icon = Icon.ExtractAssociatedIcon(Application.ExecutablePath); } catch { }
            StartPosition = FormStartPosition.CenterScreen;
            Build();
            Shown += delegate { Intro(); FindGame(); };
            try { File.Delete(Path.Combine(kit, "LSPDFR Setup Kit.exe.old")); } catch { }
            try { Text += " " + File.ReadAllText(Path.Combine(Path.Combine(kit, "files"), "version.txt")).Trim(); } catch { }
            FormClosing += OnClosingForm;
        }

        void Build()
        {
            // Left side: actions
            Panel left = new Panel { Dock = DockStyle.Left, Width = 286, BackColor = Card, AutoScroll = true };
            int y = 18;
            left.Controls.Add(new Label { Text = "LSPDFR Setup Kit", Font = new Font("Segoe UI", 13f, FontStyle.Bold), ForeColor = Fg, Location = new Point(14, y), Size = new Size(168, 30) });
            Button kitUpdate = MakeButton("Update kit", Card); kitUpdate.Location = new Point(184, 18); kitUpdate.Size = new Size(86, 28);
            kitUpdate.Click += delegate { Start("15", "", "Update this kit"); };
            left.Controls.Add(kitUpdate); kitUpdate.BringToFront(); actions.Add(kitUpdate);
            y += 46;
            AddAction(left, "Set up everything", "1", "", ref y, true);
            AddAction(left, "LSPDFR, plugins and CAD only", "2", "", ref y, false);
            y = Heading(left, "ADD MORE", y);
            AddAction(left, "Callout packs", "6", "", ref y, false);
            AddAction(left, "Minimap with street names", "7", "", ref y, false);
            AddAction(left, "Location display (street, county)", "8", "", ref y, false);
            AddAction(left, "Forest map", "9", "", ref y, false);
            AddAction(left, "Other vehicles", "3", "", ref y, false);
            AddAction(left, "Realism add-ons", "13", "", ref y, false);
            AddAction(left, "Graphics mod (RTX, DLSS)", "16", "", ref y, false);
            AddAction(left, "Brighter police lights", "18", "", ref y, false);
            AddAction(left, "Realistic driving", "20", "", ref y, false);
            AddAction(left, "Traffic cars (more variety)", "17", "", ref y, false);
            AddAction(left, "Real Traffic AI", "4", "", ref y, false);
            AddAction(left, "AIDispatch", "5", "1", ref y, false);
            AddAction(left, "BlueLine Realism (paid)", "5", "2", ref y, false);
            AddAction(left, "Trainer (time of day)", "19", "", ref y, false);
            y = Heading(left, "TOOLS", y);
            Button repair = MakeButton("Check and repair", Card); repair.ForeColor = Yellow; Place(left, repair, ref y);
            repair.Click += delegate { Start("12", "", "Check and repair"); };
            actions.Add(repair);
            AddAction(left, "Check for mod updates", "14", "", ref y, false);
            Button keys = MakeButton("Edit controls", Card); Place(left, keys, ref y);
            keys.Click += delegate { using (ControlsForm f = new ControlsForm(game)) f.ShowDialog(this); };
            actions.Add(keys);
            Button cars = MakeButton("Open Cars folder", Card); Place(left, cars, ref y);
            cars.Click += delegate { Open(Path.Combine(kit, "Cars")); };
            logButton = MakeButton("Make a log file", Card); Place(left, logButton, ref y);
            logButton.Click += delegate { Start("11", "", "Make a log file"); };
            admin = MakeButton("Reopen as administrator", Card); Place(left, admin, ref y);
            admin.Click += delegate { ReopenAsAdmin(); };
            actions.Add(admin);
            Button undo = MakeButton("Undo everything", Card); undo.ForeColor = Red; Place(left, undo, ref y);
            undo.Click += delegate { Start("10", "", "Undo everything"); };
            actions.Add(undo);

            // Bottom: state and controls
            Panel bottom = new Panel { Dock = DockStyle.Bottom, Size = new Size(774, 62), BackColor = Bg };
            stateLabel.Location = new Point(18, 8); stateLabel.Size = new Size(360, 20); stateLabel.ForeColor = Dim; stateLabel.Text = "Ready"; stateLabel.AutoEllipsis = true;
            bar.Location = new Point(18, 34); bar.Size = new Size(300, 10); bar.Style = ProgressBarStyle.Marquee; bar.Visible = false;
            play = MakeButton("Play LSPDFR", Card); play.Size = new Size(130, 36); play.Enabled = false;
            play.Click += delegate { Play(); };
            stop = MakeButton("Stop", Card); stop.Size = new Size(76, 36); stop.Visible = false;
            stop.Click += delegate { StopWork(); };
            skip = MakeButton("Do this later", Card); skip.Size = new Size(116, 36); skip.Visible = false;
            skip.Click += delegate { try { File.WriteAllText(Path.Combine(kit, "skip.flag"), ""); } catch { } skip.Visible = false; };
            FlowLayoutPanel buttons = new FlowLayoutPanel { Dock = DockStyle.Right, Width = 450, FlowDirection = FlowDirection.RightToLeft, WrapContents = false, Padding = new Padding(0, 10, 12, 0) };
            copy = MakeButton("Copy text", Card); copy.Size = new Size(96, 36);
            copy.Click += delegate { CopyText(); };
            buttons.Controls.AddRange(new Control[] { play, copy, stop, skip });
            stateLabel.Width = 300; bar.Width = 280;
            bottom.Controls.AddRange(new Control[] { stateLabel, bar, buttons });

            // Top: game folder and checkmarks
            Panel top = new Panel { Dock = DockStyle.Top, Size = new Size(774, 332), BackColor = Bg };
            top.Controls.Add(new Label { Text = "GTA V folder", ForeColor = Dim, Location = new Point(18, 16), Size = new Size(92, 20) });
            pathLabel.Location = new Point(112, 16); pathLabel.Size = new Size(top.Width - 230, 20); pathLabel.Anchor = AnchorStyles.Top | AnchorStyles.Left | AnchorStyles.Right; pathLabel.AutoEllipsis = true; pathLabel.Text = "Looking for it...";
            change = MakeButton("Change", Card); change.Size = new Size(84, 28); change.Location = new Point(top.Width - 100, 11); change.Anchor = AnchorStyles.Top | AnchorStyles.Right;
            change.Click += delegate { PickGame(); };
            top.Controls.Add(pathLabel); top.Controls.Add(change);
            top.Controls.Add(new Label { Text = "Downloads", ForeColor = Dim, Location = new Point(18, 48), Size = new Size(92, 20) });
            downLabel.Location = new Point(112, 48); downLabel.Size = pathLabel.Size; downLabel.Anchor = pathLabel.Anchor; downLabel.AutoEllipsis = true;
            moveDown = MakeButton("Change", Card); moveDown.Size = change.Size; moveDown.Location = new Point(top.Width - 100, 43); moveDown.Anchor = change.Anchor;
            ContextMenuStrip menu = new ContextMenuStrip();
            menu.Items.Add("Pick another folder...", null, delegate { PickDownloads(); });
            menu.Items.Add("Open it", null, delegate { Open(DownloadsFolder == "" ? Path.Combine(kit, "Downloads") : DownloadsFolder); });
            menu.Items.Add("Go back to the normal places", null, delegate { Start("21", "", "Move downloads back", "normal"); });
            moveDown.Click += delegate { menu.Items[2].Enabled = DownloadsFolder != ""; menu.Show(moveDown, new Point(0, moveDown.Height)); };
            top.Controls.Add(downLabel); top.Controls.Add(moveDown);
            string[] names = { "LSPDFR", "Policing Redefined", "MDT Pro (CAD)", "UnitedCallouts", "ELS lighting", "Police cars", "Extra callouts", "Street-name map", "Location display", "Forest map", "Real Traffic AI", "AI dispatch",
                "Risky stops", "Spotlight", "Trainer", "Deadly Weapons", "Ambient events", "EUP uniforms", "Graphics mod", "Traffic cars", "Realistic driving", "Gas", "Seatbelt", "Blinkers", "Speedometer",
                "Smart Pursuit", "MTFO", "Legacy Radar", "Keep Door Open", "Better Euphoria", "Radio chatter", "Weapon sounds", "Siren sounds" };
            TableLayoutPanel grid = new TableLayoutPanel { Location = new Point(14, 84), Size = new Size(top.Width - 30, 236), Anchor = pathLabel.Anchor, ColumnCount = 5, RowCount = 7, BackColor = Card, Padding = new Padding(8, 6, 8, 6) };
            for (int i = 0; i < 5; i++) grid.ColumnStyles.Add(new ColumnStyle(SizeType.Percent, 20f));
            for (int i = 0; i < 7; i++) grid.RowStyles.Add(new RowStyle(SizeType.Percent, 100f / 7));
            for (int i = 0; i < names.Length; i++)
            {
                Label l = new Label { Dock = DockStyle.Fill, TextAlign = ContentAlignment.MiddleLeft, ForeColor = Dim, Text = "\u25CB  " + names[i], AutoEllipsis = true };
                status[names[i]] = l; grid.Controls.Add(l, i % 5, i / 5);
            }
            top.Controls.Add(grid);

            // Question panel, shown only when the setup needs an answer
            askPanel.Dock = DockStyle.Bottom; askPanel.Height = 116; askPanel.BackColor = Color.FromArgb(38, 52, 82); askPanel.Visible = false;
            askLabel.Dock = DockStyle.Fill; askLabel.Padding = new Padding(16, 10, 16, 4); askLabel.Font = new Font("Segoe UI", 10.5f, FontStyle.Bold);
            askButtons.Dock = DockStyle.Bottom; askButtons.Height = 52; askButtons.Padding = new Padding(12, 6, 8, 6); askButtons.AutoScroll = true;
            askPanel.Controls.Add(askLabel); askPanel.Controls.Add(askButtons);

            Panel logHolder = new Panel { Dock = DockStyle.Fill, Padding = new Padding(14, 0, 16, 8), BackColor = Bg };
            log.Dock = DockStyle.Fill; log.ReadOnly = true; log.BorderStyle = BorderStyle.None; log.BackColor = Color.FromArgb(17, 20, 26); log.ForeColor = Fg; log.Font = new Font("Consolas", 9.5f); log.DetectUrls = false;
            logHolder.Controls.Add(log);

            Panel right = new Panel { Dock = DockStyle.Fill, BackColor = Bg };
            right.Controls.Add(logHolder); right.Controls.Add(askPanel); right.Controls.Add(bottom); right.Controls.Add(top);
            Controls.Add(right); Controls.Add(left);
        }

        void Intro()
        {
            Write("Before you start: back up your GTA V folder, close the game, and turn BattlEye off in your launcher.", Yellow);
            Write("Then click Set up everything.", Fg);
        }

        int Heading(Panel p, string text, int y)
        {
            y += 8;
            p.Controls.Add(new Label { Text = text, ForeColor = Dim, Font = new Font("Segoe UI", 8f, FontStyle.Bold), Location = new Point(17, y), Size = new Size(240, 18) });
            return y + 22;
        }

        Button MakeButton(string text, Color back)
        {
            Button b = new Button { Text = text, FlatStyle = FlatStyle.Flat, BackColor = back, ForeColor = Fg, UseVisualStyleBackColor = false };
            b.FlatAppearance.BorderColor = back == Card ? Line : back;
            return b;
        }

        void Place(Panel p, Button b, ref int y)
        {
            b.Location = new Point(16, y); b.Size = new Size(254, 30); b.TextAlign = ContentAlignment.MiddleLeft; b.Padding = new Padding(8, 0, 0, 0);
            p.Controls.Add(b); y += 33;
        }

        void AddAction(Panel p, string text, string stage, string voice, ref int y, bool main)
        {
            Button b = MakeButton(text, main ? Blue : Card);
            Place(p, b, ref y);
            if (main) { b.Height = 42; b.Font = new Font("Segoe UI", 11f, FontStyle.Bold); y += 10; }
            b.Click += delegate { Start(stage, voice, text); };
            actions.Add(b);
        }

        // ----- game folder -----
        string GamePathFile { get { return Path.Combine(kit, "gamepath.txt"); } }

        void FindGame()
        {
            string found = "";
            try { if (File.Exists(GamePathFile)) found = File.ReadAllText(GamePathFile).Trim(); } catch { }
            if (!IsGame(found))
            {
                try
                {
                    ProcessStartInfo i = Shell("Install-LSPDFR.ps1", "-FindOnly");
                    using (Process p = Process.Start(i))
                    {
                        p.StandardInput.Close();
                        found = p.StandardOutput.ReadToEnd().Trim(); p.WaitForExit();
                    }
                }
                catch (Exception e) { Write("Could not search for GTA V: " + e.Message, Yellow); }
            }
            SetGame(IsGame(found) ? found : "");
        }

        static bool IsGame(string p)
        {
            try { return !string.IsNullOrEmpty(p) && File.Exists(Path.Combine(p, "GTA5.exe")); } catch { return false; }
        }

        void SetGame(string p)
        {
            game = p;
            pathLabel.Text = p == "" ? "Not found. Click Change and pick the folder with GTA5.exe." : p;
            pathLabel.ForeColor = p == "" ? Yellow : Fg;
            RefreshStatus(); Busy(false);
        }

        void PickGame()
        {
            using (FolderBrowserDialog d = new FolderBrowserDialog { Description = "Pick your GTA V Legacy folder (the one with GTA5.exe)", ShowNewFolderButton = false })
            {
                if (d.ShowDialog(this) != DialogResult.OK) return;
                if (!IsGame(d.SelectedPath)) { MessageBox.Show(this, "GTA5.exe is not in that folder. This kit is for GTA V Legacy, not Enhanced.", Text); return; }
                try { File.WriteAllText(GamePathFile, d.SelectedPath); } catch { }
                SetGame(d.SelectedPath);
            }
        }

        // ----- downloads folder -----
        string DownloadsFolder { get { try { return File.ReadAllText(Path.Combine(kit, "downloads.txt")).Trim(); } catch { return ""; } } }

        void PickDownloads()
        {
            using (FolderBrowserDialog d = new FolderBrowserDialog { Description = "Pick a folder on a drive with room, like D:\\LSPDFR Downloads. Downloads you already have move there too.", ShowNewFolderButton = true })
            {
                if (d.ShowDialog(this) != DialogResult.OK) return;
                Start("21", "", "Move downloads", d.SelectedPath.TrimEnd('\\'));
            }
        }

        bool Has(params string[] parts) { return game != "" && File.Exists(Path.Combine(game, Path.Combine(parts))); }

        bool Any(string folder, string pattern)
        {
            try { return game != "" && Directory.Exists(Path.Combine(game, folder)) && Directory.GetFiles(Path.Combine(game, folder), pattern).Length > 0; } catch { return false; }
        }

        void RefreshStatus()
        {
            string down = DownloadsFolder; downLabel.Text = down == "" ? "Normal: your Windows Downloads folder and the kit's own folder" : down;
            string dir = game == "" ? "" : Path.Combine(game, Path.Combine("plugins", "LSPDFR"));
            string voice = "";
            if (dir != "" && Directory.Exists(dir))
                foreach (string f in Directory.GetFiles(dir, "*.dll"))
                {
                    string n = Path.GetFileNameWithoutExtension(f).ToLowerInvariant();
                    if (n.Replace(" ", "").Contains("aidispatch")) voice = "AIDispatch";
                    else if (n.StartsWith("blr") || n.Replace(" ", "").Contains("blueline")) voice = "BlueLine Realism";
                }
            bool cars = false;
            try
            {
                string packs = game == "" ? "" : Path.Combine(game, Path.Combine("mods", Path.Combine("update", Path.Combine("x64", "dlcpacks"))));
                string prog = Path.Combine(kit, "progress.txt");
                if (packs != "" && Directory.Exists(packs) && File.Exists(prog))
                    foreach (string l in File.ReadAllLines(prog))
                        if (l.StartsWith("pack:") && File.Exists(Path.Combine(packs, Path.Combine(l.Substring(5), "dlc.rpf")))) cars = true;
            }
            catch { }
            Mark("LSPDFR", Has("plugins", "LSPD First Response.dll"), null);
            Mark("Policing Redefined", Has("plugins", "LSPDFR", "PolicingRedefined.dll"), null);
            Mark("MDT Pro (CAD)", Has("plugins", "LSPDFR", "MDTPro.dll"), null);
            Mark("UnitedCallouts", Has("plugins", "LSPDFR", "UnitedCallouts.dll"), null);
            Mark("ELS lighting", Has("ELS.asi"), null);
            Mark("Police cars", cars, null);
            string done = "";
            try { string prog = Path.Combine(kit, "progress.txt"); if (File.Exists(prog)) done = "\n" + File.ReadAllText(prog).Replace("\r", ""); } catch { }
            Mark("Extra callouts", Has("plugins", "LSPDFR", "SuperCallouts.dll") || Has("plugins", "LSPDFR", "MCCallouts.dll") || Has("plugins", "LSPDFR", "TACSIMS Casual Callouts.dll") || Any(Path.Combine("plugins", "LSPDFR"), "Chill*LS*.dll") || Any(Path.Combine("plugins", "LSPDFR"), "Kuchera*.dll"), null);
            Mark("Street-name map", game != "" && done.Contains("\nStreet-name map\n"), null);
            Mark("Location display", Has("SimpleHUD.asi"), null);
            Mark("Forest map", game != "" && done.Contains("\nForest map\n"), null);
            Mark("Real Traffic AI", Any("scripts", "real*traffic*") || (Any("scripts", "*.dll") && done.Contains("\nTraffic AI\n")), null);
            Mark("Risky stops", Has("plugins", "LSPDFR", "RiskierTrafficStops.dll"), null);
            Mark("Spotlight", Has("plugins", "Spotlight.dll"), null);
            Mark("Trainer", Has("Menyoo.asi"), null);
            Mark("Deadly Weapons", Any(Path.Combine("plugins", "LSPDFR"), "DeadlyWeapons*.dll"), null);
            Mark("Ambient events", Has("plugins", "LSPDFR", "ImmersiveAmbientEvents.dll"), null);
            Mark("EUP uniforms", Has("plugins", "EUPMenu.dll") && done.Contains("\nUniforms\n"), null);
            string look = done.Contains("\nNaturalVision\n") ? "NaturalVision" : done.Contains("\nVisualV\n") ? "VisualV" : "";
            Mark("Graphics mod", game != "" && look != "", look);
            string cars2 = done.Contains("\nLos Angeles Traffic\n") ? "LA Traffic" : done.Contains("\nTraffic Variety\n") ? "Traffic Variety" : "";
            Mark("Traffic cars", game != "" && cars2 != "", cars2);
            Mark("Realistic driving", game != "" && done.Contains("\nRealistic driving\n"), null);
            Mark("Gas", Any(Path.Combine("plugins", "LSPDFR"), "*Fuel*.dll") || Any("plugins", "*Fuel*.dll"), null);
            Mark("Seatbelt", Has("plugins", "Seatbelt.dll"), null);
            Mark("Blinkers", Has("plugins", "TurnSignalV.dll"), null);
            Mark("Speedometer", Any("plugins", "*Speedometer*.dll"), null);
            string lsp = Path.Combine("plugins", "LSPDFR");
            Mark("Smart Pursuit", Any(lsp, "*SmartPursuit*.dll"), null);
            Mark("MTFO", Any(lsp, "MTFO*.dll"), null);
            Mark("Radio chatter", Any(lsp, "BackgroundRadioChatter.dll"), null);
            foreach (string[] m in new string[][] { new string[] { "Legacy Radar", "Legacy Radar" }, new string[] { "Keep Door Open", "Keep The Door Open" }, new string[] { "Better Euphoria", "Better Euphoria" }, new string[] { "Weapon sounds", "Weapon sounds" }, new string[] { "Siren sounds", "Siren sounds" } })
                Mark(m[0], game != "" && done.Contains("\n" + m[1] + "\n"), null);
            Mark("AI dispatch", voice != "", voice);
        }

        void Mark(string name, bool on, string shown)
        {
            Label l = status[name];
            l.Text = (on ? "\u2714  " : "\u25CB  ") + (on && !string.IsNullOrEmpty(shown) ? shown : name);
            l.ForeColor = on ? Green : Dim;
        }

        // ----- running a step -----
        ProcessStartInfo Shell(string script, string args)
        {
            ProcessStartInfo i = new ProcessStartInfo(shell, "-NoProfile -ExecutionPolicy Bypass -File \"" + Path.Combine(Path.Combine(kit, "files"), script) + "\" " + args);
            i.UseShellExecute = false; i.CreateNoWindow = true;
            i.RedirectStandardInput = true; i.RedirectStandardOutput = true; i.RedirectStandardError = true;
            i.StandardOutputEncoding = Encoding.UTF8;
            i.EnvironmentVariables["LSPDFR_KIT_WINDOW"] = "1";
            return i;
        }

        void Start(string stage, string voice, string title) { Start(stage, voice, title, ""); }

        void Start(string stage, string voice, string title, string downloads)
        {
            if (proc != null || (game == "" && stage != "11" && stage != "15" && stage != "21")) return;
            log.Clear(); Write(title, Fg);
            stopping = false;
            string args = "-Stage " + stage + (game == "" ? "" : " -GamePath \"" + game.TrimEnd('\\') + "\"") + (voice == "" ? "" : " -VoiceMod " + voice) + (downloads == "" ? "" : " -DownloadsTo \"" + downloads + "\"")
                + " " + Environment.GetEnvironmentVariable("LSPDFR_KIT_TEST_ARGS");
            try
            {
                Process p = new Process(); p.StartInfo = Shell("Setup.ps1", args); p.EnableRaisingEvents = true;
                p.OutputDataReceived += delegate(object o, DataReceivedEventArgs e) { if (e.Data != null) Post(delegate { OnLine(e.Data); }); };
                p.ErrorDataReceived += delegate(object o, DataReceivedEventArgs e) { if (!string.IsNullOrEmpty(e.Data)) Post(delegate { Write(e.Data, Red); try { File.AppendAllText(Path.Combine(kit, "setup.log"), "ERROR  " + e.Data + "\r\n"); } catch { } }); };
                p.Start(); proc = p;
                p.BeginOutputReadLine(); p.BeginErrorReadLine();
                Busy(true); SetState(title + "...", Fg);
                System.Threading.ThreadPool.QueueUserWorkItem(delegate { p.WaitForExit(); int code = p.ExitCode; Post(delegate { Finished(code); }); });
            }
            catch (Exception e) { proc = null; Busy(false); SetState("Could not start", Red); Write(e.Message, Red); }
        }

        void Post(MethodInvoker m) { try { if (IsHandleCreated && !IsDisposed) BeginInvoke(m); } catch (InvalidOperationException) { } }

        void OnLine(string line)
        {
            if (!line.StartsWith("@@")) { Write(line, Dim); return; }
            string[] a = line.Substring(2).Split('\t');
            for (int k = 0; k < a.Length; k++) a[k] = a[k].Replace("\\n", "\n");
            if (a[0] == "SAY" && a.Length > 2) { Write(a[2], ColorFor(a[1])); }
            else if (a[0] == "WAIT" && a.Length > 1) { skip.Visible = true; SetState("Waiting for " + a[1], Yellow); }
            else if (a[0] == "ENDWAIT") { skip.Visible = false; SetState("Working...", Fg); }
            else if (a[0] == "RESTART") restart = true;
            else if (a[0] == "ASK" && a.Length > 2) Ask(a);
        }

        static Color ColorFor(string c)
        {
            switch (c) { case "Green": return Green; case "Yellow": return Yellow; case "Red": return Red; case "Cyan": return Color.FromArgb(120, 170, 250); default: return Fg; }
        }

        void Ask(string[] a)
        {
            askButtons.Controls.Clear();
            string q = a[2].Trim();
            if (a[1] == "yesno") { AskButton("Yes", "y", true); AskButton("No", "n", false); }
            else if (a[1] == "ok") { q = "In OpenIV, click Install and choose the MODS FOLDER. Click below once it says it is finished."; AskButton("It's finished", "ok", true); }
            else if (a[1] == "multi")
            {
                List<CheckBox> boxes = new List<CheckBox>();
                for (int k = 3; k < a.Length; k++)
                {
                    CheckBox c = new CheckBox { Text = a[k], AutoSize = true, ForeColor = Fg, Margin = new Padding(6, 6, 14, 6) };
                    boxes.Add(c); askButtons.Controls.Add(c); askButtons.SetFlowBreak(c, true);
                }
                AskButton(q.StartsWith("Other vehicles") ? "Continue" : "Install", delegate
                {
                    List<string> on = new List<string>();
                    for (int k = 0; k < boxes.Count; k++) if (boxes[k].Checked) on.Add(k.ToString());
                    return on.Count == 0 ? "none" : string.Join(",", on.ToArray());
                }, true);
                AskButton("Cancel", "none", false);
            }
            else if (a[1] == "update")
            {
                // One button per mod: click to pick it, click again to drop it
                List<CheckBox> tiles = new List<CheckBox>();
                for (int k = 3; k < a.Length; k++)
                {
                    CheckBox c = new CheckBox { Text = a[k], Appearance = Appearance.Button, FlatStyle = FlatStyle.Flat, BackColor = Card, ForeColor = Fg, TextAlign = ContentAlignment.MiddleLeft, Size = new Size(352, 34), Padding = new Padding(8, 0, 8, 0), Margin = new Padding(4), AutoEllipsis = true };
                    c.FlatAppearance.BorderColor = Line; c.FlatAppearance.CheckedBackColor = Blue;
                    tiles.Add(c); askButtons.Controls.Add(c);
                }
                if (tiles.Count > 0) askButtons.SetFlowBreak(tiles[tiles.Count - 1], true);
                Button some = AskButton("Update selected", delegate
                {
                    List<string> on = new List<string>();
                    for (int k = 0; k < tiles.Count; k++) if (tiles[k].Checked) on.Add(k.ToString());
                    return string.Join(",", on.ToArray());
                }, false);
                some.Enabled = false;
                foreach (CheckBox c in tiles) c.CheckedChanged += delegate(object o, EventArgs e) { CheckBox me = (CheckBox)o; me.BackColor = me.Checked ? Blue : Card; some.Enabled = tiles.Exists(delegate(CheckBox t) { return t.Checked; }); };
                AskButton("Update all", "all", true); AskButton("Not now", "none", false);
            }
            else for (int k = 3; k < a.Length; k++) AskButton(a[k], (k - 3).ToString(), false);
            askButtons.Height = a[1] == "multi" ? Math.Min(62 + 33 * (a.Length - 3), Math.Max(326, ClientSize.Height - 480)) : a[1] == "update" ? Math.Min(62 + 42 * ((a.Length - 2) / 2), 272) : 52;
            askPanel.Height = askButtons.Height + (a[1] == "update" ? 44 : 64);
            askLabel.Text = q; askPanel.Visible = true; SetState("Needs your answer", Yellow); log.ScrollToCaret();
            if (WindowState == FormWindowState.Minimized) WindowState = FormWindowState.Normal;
            Activate();
        }

        Button AskButton(string text, string answer, bool main) { return AskButton(text, delegate { return answer; }, main); }

        Button AskButton(string text, Func<string> answer, bool main)
        {
            Button b = MakeButton(text, main ? Blue : Card);
            b.AutoSize = true; b.MinimumSize = new Size(90, 34); b.Padding = new Padding(8, 0, 8, 0);
            b.Click += delegate
            {
                askPanel.Visible = false; SetState("Working...", Fg);
                try { byte[] d = Encoding.ASCII.GetBytes(answer() + "\n"); proc.StandardInput.BaseStream.Write(d, 0, d.Length); proc.StandardInput.BaseStream.Flush(); }
                catch (Exception e) { Write(e.Message, Red); }
            };
            askButtons.Controls.Add(b);
            return b;
        }

        void Finished(int code)
        {
            proc = null; askPanel.Visible = false; skip.Visible = false;
            Busy(false); RefreshStatus();
            if (stopping) { SetState("Stopped", Yellow); Write("Stopped. Run the same step again to continue.", Yellow); }
            else if (code == 0 && restart)
            {
                restart = false;
                try { Process.Start(new ProcessStartInfo(Path.Combine(kit, "LSPDFR Setup Kit.exe")) { UseShellExecute = true, WorkingDirectory = kit }); Close(); }
                catch (Exception e) { SetState("Updated", Green); Write("Close this window and open the kit again. " + e.Message, Yellow); }
            }
            else if (code == 0) SetState("Done", Green);
            else { SetState("Did not finish. See the last message.", Red); Write("Need help? Click Make a log file, then share that file.", Dim); };
        }

        void StopWork()
        {
            if (proc == null) return;
            if (MessageBox.Show(this, "Stop now? You can run the same step again to continue.", Text, MessageBoxButtons.YesNo) != DialogResult.Yes) return;
            Kill();
        }

        void Kill() { stopping = true; try { if (proc != null) proc.Kill(); } catch { } }

        void Busy(bool on)
        {
            foreach (Button b in actions) b.Enabled = !on && (game != "" || b == admin || b.Text == "Update kit");
            logButton.Enabled = !on; change.Enabled = !on; moveDown.Enabled = !on; stop.Visible = on; bar.Visible = on;
            play.Enabled = !on && Has("RAGEPluginHook.exe");
            play.BackColor = play.Enabled ? Green : Card; play.ForeColor = play.Enabled ? Color.FromArgb(16, 30, 20) : Dim;
            play.FlatAppearance.BorderColor = play.Enabled ? Green : Line;
        }

        void SetState(string t, Color c) { stateLabel.Text = t; stateLabel.ForeColor = c; }

        void Write(string t, Color c)
        {
            log.SelectionStart = log.TextLength; log.SelectionLength = 0; log.SelectionColor = c;
            log.AppendText(t + "\n"); log.SelectionStart = log.TextLength; log.ScrollToCaret();
        }

        // Copies what is selected, or everything if nothing is
        void CopyText()
        {
            string t = log.SelectionLength > 0 ? log.SelectedText : log.Text;
            if (t.Trim() == "") return;
            try { Clipboard.SetDataObject(t.Replace("\r", "").Replace("\n", "\r\n"), true, 5, 100); copy.Text = "Copied"; }
            catch (Exception) { copy.Text = "Try again"; }
            Timer back = new Timer { Interval = 1500 };
            back.Tick += delegate { back.Dispose(); copy.Text = "Copy text"; };
            back.Start();
        }

        void Play()
        {
            try { Process.Start(new ProcessStartInfo(Path.Combine(game, "RAGEPluginHook.exe")) { WorkingDirectory = game, UseShellExecute = true }); }
            catch (Exception e) { Write(e.Message, Red); }
        }

        void Open(string p) { try { Directory.CreateDirectory(p); Process.Start(new ProcessStartInfo(p) { UseShellExecute = true }); } catch (Exception e) { Write(e.Message, Red); } }

        void ReopenAsAdmin()
        {
            try
            {
                string me = Path.Combine(kit, "LSPDFR Setup Kit.exe");
                if (string.Equals(Application.ExecutablePath, me, StringComparison.OrdinalIgnoreCase)) Process.Start(new ProcessStartInfo(me) { UseShellExecute = true, Verb = "runas" });
                else Process.Start(new ProcessStartInfo("powershell.exe", "-NoProfile -STA -WindowStyle Hidden -ExecutionPolicy Bypass -File \"" + Path.Combine(Path.Combine(kit, "files"), "Window.ps1") + "\"") { UseShellExecute = true, Verb = "runas" });
                Close();
            }
            catch (Exception) { Write("Not reopened as administrator.", Yellow); }
        }

        void OnClosingForm(object s, FormClosingEventArgs e)
        {
            if (proc == null) return;
            if (MessageBox.Show(this, "Setup is still running. Stop it and close?", Text, MessageBoxButtons.YesNo) != DialogResult.Yes) { e.Cancel = true; return; }
            Kill();
        }
    }
}

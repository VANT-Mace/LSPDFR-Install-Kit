// Edit controls: finds the key settings of every installed mod and puts them on one screen.
using System;
using System.Collections.Generic;
using System.Drawing;
using System.IO;
using System.Text;
using System.Text.RegularExpressions;
using System.Windows.Forms;

namespace LspdfrKit
{
    // One line in a settings file. Only the value part is ever changed.
    class IniLine
    {
        public IniFile File; public int Index; public string Section, Name, Before, Value, After, Help;
        public void Set(string v) { Value = v; File.Lines[Index] = Before + v + After; File.Changed = true; }
    }

    class IniFile
    {
        static readonly Regex Pair = new Regex(@"^(\s*([^=;/#\[\]\s][^=]*?)\s*=\s*""?)([^"";/#\r]*?)(""?\s*(?:(?://|;|#).*)?\r?)$");
        public string FullPath, Rel, Mod;
        public string[] Lines; public bool Changed;
        public List<IniLine> Items = new List<IniLine>();
        Encoding enc; bool bom;

        public IniFile(string full, string rel, string mod)
        {
            FullPath = full; Rel = rel; Mod = mod;
            byte[] b = File.ReadAllBytes(full);
            bom = b.Length > 2 && b[0] == 0xEF && b[1] == 0xBB && b[2] == 0xBF;
            string text;
            try { enc = new UTF8Encoding(false, true); text = enc.GetString(b, bom ? 3 : 0, b.Length - (bom ? 3 : 0)); }
            catch (DecoderFallbackException) { enc = Encoding.GetEncoding(28591); text = enc.GetString(b); }
            Lines = text.Split('\n');
            string section = "", help = "";
            for (int i = 0; i < Lines.Length; i++)
            {
                string t = Lines[i].Trim();
                if (t.StartsWith("[")) { section = t.Trim('[', ']', ' '); help = ""; continue; }
                if (t.StartsWith("//") || t.StartsWith(";") || t.StartsWith("#")) { help = t.TrimStart('/', ';', '#', ' '); continue; }
                Match m = Pair.Match(Lines[i]);
                if (!m.Success) { if (t == "") help = ""; continue; }
                Items.Add(new IniLine { File = this, Index = i, Section = section, Name = m.Groups[2].Value.Trim(), Before = m.Groups[1].Value, Value = m.Groups[3].Value.Trim(), After = m.Groups[4].Value, Help = help });
                help = "";
            }
        }

        public void Save()
        {
            byte[] body = enc.GetBytes(string.Join("\n", Lines));
            using (MemoryStream s = new MemoryStream())
            {
                if (bom) s.Write(new byte[] { 0xEF, 0xBB, 0xBF }, 0, 3);
                s.Write(body, 0, body.Length); File.WriteAllBytes(FullPath, s.ToArray());
            }
            Changed = false;
        }
    }

    // One row on the screen: an action, its key, and its modifier if the mod supports one
    class Binding
    {
        public IniLine Key, Modifier; public bool Codes, Pad; public string Mod, Action, Fixed = "";
        public string KeyName { get { return Codes ? KeyBook.FromCode(Key.Value) : KeyBook.Canon(Key.Value); } }
        public string ModName { get { return Modifier == null ? "None" : (Pad ? Modifier.Value : KeyBook.Canon(Modifier.Value)); } }
        public bool Empty { get { string k = Pad ? Key.Value : KeyName; return k == "" || k == "None"; } }
        public string Shown
        {
            get
            {
                if (Empty) return "not set";
                string k = Pad ? KeyBook.Words(Key.Value) : KeyBook.Friendly(KeyName);
                string m = ModName == "None" || ModName == "" ? "" : (Pad ? KeyBook.Words(ModName) : KeyBook.Friendly(ModName)) + " + ";
                return Fixed + m + k;
            }
        }
        // Left and right modifiers count as the same for spotting overlaps
        public string Combo { get { return Pad ? "pad:" + Key.Value + "+" + ModName : Fixed + KeyBook.Plain(ModName) + "+" + KeyBook.Plain(KeyName); } }
    }

    static class KeyBook
    {
        static readonly Dictionary<string, Keys> names = Build();
        public static readonly string[] PadButtons = { "None", "DPadUp", "DPadDown", "DPadLeft", "DPadRight", "A", "B", "X", "Y", "LeftShoulder", "RightShoulder", "LeftThumb", "RightThumb", "Back", "Start" };
        static readonly Dictionary<string, string> nice = new Dictionary<string, string> {
            {"LShiftKey","Left Shift"},{"RShiftKey","Right Shift"},{"ShiftKey","Shift"},{"LControlKey","Left Ctrl"},{"RControlKey","Right Ctrl"},{"ControlKey","Ctrl"},{"Control","Ctrl"},
            {"LMenu","Left Alt"},{"RMenu","Right Alt"},{"Menu","Alt"},{"Return","Enter"},{"Capital","Caps Lock"},{"Next","Page Down"},{"PageUp","Page Up"},{"Prior","Page Up"},{"Back","Backspace"},{"Scroll","Scroll Lock"},
            {"Oemtilde","` ~"},{"OemMinus","-"},{"Oemplus","="},{"OemOpenBrackets","["},{"OemCloseBrackets","]"},{"Oem6","]"},{"OemPipe","\\"},{"Oem5","\\"},{"Oem1",";"},{"OemSemicolon",";"},{"Oem7","'"},{"OemQuotes","'"},
            {"Oem4","["},{"Oem3","` ~"},{"Oem2","/"},{"Oemcomma",","},{"OemPeriod","."},{"OemQuestion","/"},{"Multiply","Numpad *"},{"Add","Numpad +"},{"Subtract","Numpad -"},{"Divide","Numpad /"},{"Decimal","Numpad ."},
            {"Up","Up arrow"},{"Down","Down arrow"},{"Left","Left arrow"},{"Right","Right arrow"} };
        // Story mode defaults, only used to point out sharing
        public static readonly Dictionary<string, string> Game = new Dictionary<string, string> {
            {"W","move"},{"A","move"},{"S","move"},{"D","move"},{"E","horn / talk"},{"F","get in and out"},{"R","reload"},{"Q","cover / radio"},{"H","headlights"},{"C","look behind"},{"V","camera"},{"P","pause"},{"Z","radar"},
            {"Space","jump / handbrake"},{"ShiftKey","sprint"},{"ControlKey","stealth / duck"},{"Tab","weapon wheel"},{"Capital","special ability"},{"Up","phone"},{"F1","recording"},{"F2","recording"},{"F3","recording"},{"F4","mod console"},{"Escape","pause"} };

        static Dictionary<string, Keys> Build()
        {
            Dictionary<string, Keys> d = new Dictionary<string, Keys>(StringComparer.OrdinalIgnoreCase);
            foreach (string n in Enum.GetNames(typeof(Keys))) d[n] = (Keys)Enum.Parse(typeof(Keys), n);
            foreach (string n in new[] { "KeyCode", "Modifiers" }) d.Remove(n);
            return d;
        }
        public static bool IsKey(string v) { return v != "" && names.ContainsKey(v); }
        public static string Canon(string v) { Keys k; return names.TryGetValue(v, out k) ? k.ToString() : v; }
        public static string FromCode(string v) { int n; return int.TryParse(v, out n) && n > 0 && n < 256 ? ((Keys)n).ToString() : "None"; }
        public static int Code(string name) { Keys k; return names.TryGetValue(name, out k) ? (int)k : 0; }
        public static string Plain(string n)
        {
            switch (n) { case "LShiftKey": case "RShiftKey": case "Shift": return "ShiftKey"; case "LControlKey": case "RControlKey": case "Control": return "ControlKey"; case "LMenu": case "RMenu": case "Alt": return "Menu"; case "": return "None"; default: return n; }
        }
        public static string Friendly(string n)
        {
            string s; if (nice.TryGetValue(n, out s)) return s;
            if (n.Length == 2 && n[0] == 'D' && char.IsDigit(n[1])) return n.Substring(1);
            if (n.StartsWith("NumPad")) return "Numpad " + n.Substring(6);
            return n;
        }
        public static string Words(string n)
        {
            n = n.Replace('_', ' ');
            if (n.ToUpperInvariant() == n) n = n.ToLowerInvariant();
            else n = Regex.Replace(Regex.Replace(n, "([a-z0-9])([A-Z])", "$1 $2"), "([A-Z])([A-Z][a-z])", "$1 $2");
            n = Regex.Replace(n, @"\s+", " ").Trim();
            return n == "" ? n : char.ToUpperInvariant(n[0]) + n.Substring(1);
        }
    }

    static class ControlScan
    {
        static readonly Dictionary<string, string> els = new Dictionary<string, string> {
            {"Toggle_LSTG","Main lights"},{"Toggle_SECL","Secondary lights"},{"Toggle_WRNL","Warning lights"},{"Toggle_CRSL","Cruise lights"},{"Toggle_TKDL","Takedown lights"},{"Toggle_SIRN","Main siren"},
            {"ChgPat_PRML","Change main light pattern"},{"ChgPat_SECL","Change secondary light pattern"},{"ChgPat_WRNL","Change warning light pattern"},{"Sound_Ahorn","Air horn"},{"Sound_Manul","Manual siren"},
            {"Snd_SrnTon1","Siren tone 1"},{"Snd_SrnTon2","Siren tone 2"},{"Snd_SrnTon3","Siren tone 3"},{"Snd_SrnTon4","Siren tone 4"},{"Snd_SrnScan","Siren scan mode"},{"Snd_SrnPnic","Panic mode"},{"TogInfoPanl","ELS info panel"},{"TogKeysLock","Lock ELS keys"} };

        static readonly Dictionary<string, string> menyoo = new Dictionary<string, string> { {"open_key","Open menu (time of day)"},{"FreeCamButton","Free camera"},{"SpoonerModeHotkey","Object editor"} };

        static bool IsMod(string n) { return Regex.IsMatch(n, "modif", RegexOptions.IgnoreCase) || n.EndsWith("Mod"); }
        static bool IsPad(string n) { return Regex.IsMatch(n, "controller|gamepad", RegexOptions.IgnoreCase); }
        static string Base(string n) { return Regex.Replace(Regex.Replace(n, "Mod$", ""), "modifier|modif|key|_", "", RegexOptions.IgnoreCase).ToLowerInvariant(); }

        public static List<IniFile> Files(string game)
        {
            List<IniFile> all = new List<IniFile>();
            Add(all, game, Path.Combine(game, "lspdfr"), false, "keys.ini");
            Add(all, game, Path.Combine(game, "plugins"), true, "*.ini");
            Add(all, game, Path.Combine(game, "scripts"), true, "*.ini");
            Add(all, game, game, false, "*.ini");
            // Newer versions of Menyoo keep their keys in their own file and change them in the game
            string my = Path.Combine(game, "menyooStuff");
            if (!File.Exists(Path.Combine(my, "Keybinds.xml"))) Add(all, game, my, false, "menyooConfig.ini");
            return all;
        }

        static void Add(List<IniFile> all, string game, string dir, bool deep, string what)
        {
            if (!Directory.Exists(dir)) return;
            foreach (string f in Directory.GetFiles(dir, what, deep ? SearchOption.AllDirectories : SearchOption.TopDirectoryOnly))
            {
                try { if (new FileInfo(f).Length < 1000000) all.Add(new IniFile(f, f.Substring(game.Length).TrimStart('\\', '/'), ModName(game, f))); }
                catch (IOException) { } catch (UnauthorizedAccessException) { }
            }
        }

        static string ModName(string game, string f)
        {
            string name = Path.GetFileNameWithoutExtension(f);
            if (name.ToLowerInvariant() == "keys") return "LSPDFR";
            if (name == "ELS") return "ELS lighting";
            if (name == "menyooConfig") return "Menyoo";
            string rel = f.Substring(game.Length).TrimStart('\\', '/').Replace('\\', '/');
            Match m = Regex.Match(rel, "^plugins/(?:lspdfr/)?([^/]+)/", RegexOptions.IgnoreCase);
            if (!m.Success || m.Groups[1].Value.ToLowerInvariant() == "lspdfr") return KeyBook.Words(name);
            string sub = Regex.Replace(name, "settings?|config", "", RegexOptions.IgnoreCase);
            string own = KeyBook.Words(m.Groups[1].Value), extra = KeyBook.Words(sub);
            return extra == "" || extra == own ? own : own + ": " + extra;
        }

        public static List<Binding> Find(List<IniFile> files)
        {
            List<Binding> found = new List<Binding>();
            foreach (IniFile f in files)
            {
                bool keysFile = Path.GetFileName(f.FullPath).ToLowerInvariant() == "keys.ini";
                bool elsFile = Path.GetFileName(f.FullPath).ToLowerInvariant() == "els.ini";
                foreach (IniLine i in f.Items)
                {
                    int n;
                    if (elsFile)
                    {
                        if (i.Section.ToUpperInvariant() != "CONTROL" || !int.TryParse(i.Value, out n)) continue;
                        string t; found.Add(new Binding { Key = i, Codes = true, Mod = f.Mod, Action = els.TryGetValue(i.Name, out t) ? t : KeyBook.Words(i.Name), Fixed = i.Name == "TogInfoPanl" ? "Ctrl + " : "" });
                        continue;
                    }
                    if (f.Mod == "Menyoo")
                    {
                        string t; if (menyoo.TryGetValue(i.Name, out t) && int.TryParse(i.Value, out n)) found.Add(new Binding { Key = i, Codes = true, Mod = f.Mod, Action = t });
                        continue;
                    }
                    if (IsMod(i.Name) || int.TryParse(i.Value, out n)) continue;
                    bool pad = IsPad(i.Name);
                    if (pad ? Array.IndexOf(KeyBook.PadButtons, i.Value) < 0 : !KeyBook.IsKey(i.Value)) continue;
                    bool named = keysFile || Regex.IsMatch(i.Name, "key|bind|button", RegexOptions.IgnoreCase);
                    bool obvious = Regex.IsMatch(i.Value, @"^(F\d{1,2}|NumPad\d|[A-Z]|D\d|L?R?(Shift|Control)Key|L?R?Menu)$");
                    IniLine mod = null;
                    foreach (IniLine j in f.Items) if (j != i && j.Section == i.Section && IsMod(j.Name) && Base(j.Name) == Base(i.Name)) { mod = j; break; }
                    if (!named && !obvious && mod == null) continue;
                    string action = KeyBook.Words(Regex.Replace(Regex.Replace(i.Name, "^key_?bind_?|_?(controller|gamepad)", "", RegexOptions.IgnoreCase), "_?(key|button|bind|keybind)$", "", RegexOptions.IgnoreCase));
                    found.Add(new Binding { Key = i, Modifier = mod, Pad = pad, Mod = f.Mod, Action = Plain(action == "" ? KeyBook.Words(i.Name) : action) });
                }
            }
            return found;
        }

        // "Open Backup Menu" -> "Open backup menu", keeping short names like CAD
        static string Plain(string a)
        {
            a = Regex.Replace(a, "(?<= )[A-Z](?=[a-z])", delegate(Match m) { return m.Value.ToLowerInvariant(); });
            return Regex.Replace(Regex.Replace(a, "^Trafficstop", "Traffic stop"), "trafficstop", "traffic stop");
        }

        // Which other mods use the same key. Sharing inside one mod is normal, so it is not listed.
        public static string Sharing(Binding b, List<Binding> all)
        {
            if (b.Empty) return "";
            List<string> who = new List<string>();
            foreach (Binding o in all)
                if (o != b && !o.Empty && o.Combo == b.Combo && o.Mod.Split(':')[0] != b.Mod.Split(':')[0]) { string s = o.Mod.Split(':')[0] + " (" + o.Action + ")"; if (!who.Contains(s)) who.Add(s); }
            return string.Join(", ", who.ToArray());
        }
        public static string GameUse(Binding b)
        {
            string g; if (b.Pad || b.Empty || b.Fixed != "" || KeyBook.Plain(b.ModName) != "None") return "";
            return KeyBook.Game.TryGetValue(KeyBook.Plain(b.KeyName), out g) ? g : "";
        }
    }

    class ControlsForm : CaptureForm
    {
        static readonly Color Bg = Color.FromArgb(24, 28, 36), Card = Color.FromArgb(34, 40, 51), Line = Color.FromArgb(52, 60, 75), Dark = Color.FromArgb(17, 20, 26),
            Fg = Color.FromArgb(230, 234, 240), Dim = Color.FromArgb(152, 162, 178), Blue = Color.FromArgb(47, 111, 224), Green = Color.FromArgb(88, 196, 128), Yellow = Color.FromArgb(236, 190, 84), Red = Color.FromArgb(240, 110, 104);

        readonly string game;
        List<IniFile> files; List<Binding> all;
        readonly DataGridView grid = new DataGridView();
        readonly TextBox search = new TextBox();
        readonly CheckBox onlyShared = new CheckBox(), showPad = new CheckBox();
        readonly Label detail = new Label(), info = new Label();
        readonly Button change, clear, save, restore, list;
        readonly ComboBox padPick = new ComboBox();
        Binding waiting; bool loading;

        string Originals { get { return Path.Combine(game, "_LSPDFR_Kit_Keys"); } }

        public ControlsForm(string gameFolder)
        {
            game = gameFolder;
            Text = "Edit controls"; BackColor = Bg; ForeColor = Fg; Font = new Font("Segoe UI", 9.5f);
            ClientSize = new Size(940, 620); MinimumSize = new Size(820, 520); StartPosition = FormStartPosition.CenterParent; KeyPreview = true;

            Panel top = new Panel { Dock = DockStyle.Top, Size = new Size(940, 84) };
            top.Controls.Add(new Label { Text = "Edit controls", Font = new Font("Segoe UI", 15f, FontStyle.Bold), Location = new Point(16, 10), Size = new Size(170, 32) });
            Button wizard = Make("Key setup wizard", Blue, 160); wizard.Location = new Point(190, 8); wizard.Height = 32; wizard.Click += delegate { RunWizard(); }; top.Controls.Add(wizard);
            info.Location = new Point(370, 14); info.Size = new Size(554, 22); info.ForeColor = Dim; info.Anchor = AnchorStyles.Top | AnchorStyles.Left | AnchorStyles.Right; info.TextAlign = ContentAlignment.MiddleRight;
            top.Controls.Add(info);
            top.Controls.Add(new Label { Text = "Find", ForeColor = Dim, Location = new Point(18, 53), Size = new Size(36, 20) });
            search.Location = new Point(56, 50); search.Size = new Size(230, 26); search.BackColor = Card; search.ForeColor = Fg; search.BorderStyle = BorderStyle.FixedSingle;
            search.TextChanged += delegate { Fill(null); }; top.Controls.Add(search);
            onlyShared.Text = "Only keys used by more than one mod"; onlyShared.Location = new Point(304, 51); onlyShared.AutoSize = true; onlyShared.CheckedChanged += delegate { Fill(null); }; top.Controls.Add(onlyShared);
            showPad.Text = "Controller buttons"; showPad.Location = new Point(604, 51); showPad.AutoSize = true; showPad.CheckedChanged += delegate { Fill(null); }; top.Controls.Add(showPad);

            Panel bottom = new Panel { Dock = DockStyle.Bottom, Size = new Size(940, 130) };
            detail.Location = new Point(18, 8); detail.Size = new Size(904, 58); detail.Anchor = AnchorStyles.Top | AnchorStyles.Left | AnchorStyles.Right; bottom.Controls.Add(detail);
            FlowLayoutPanel row = new FlowLayoutPanel { Dock = DockStyle.Bottom, Height = 56, Padding = new Padding(12, 8, 12, 8) };
            change = Make("Change key", Blue, 124); change.Click += delegate { BeginChange(); };
            padPick.DropDownStyle = ComboBoxStyle.DropDownList; padPick.Items.AddRange(KeyBook.PadButtons); padPick.Width = 140; padPick.Visible = false; padPick.Margin = new Padding(6, 9, 6, 3);
            padPick.SelectedIndexChanged += delegate { Binding b = Current(); if (!loading && b != null && b.Pad && padPick.SelectedItem != null) { b.Key.Set((string)padPick.SelectedItem); Fill(b); } };
            clear = Make("Turn off", Card, 92); clear.Click += delegate { Binding b = Current(); if (b == null) return; KeyAdvice.Apply(b, "None", "None"); Fill(b); };
            save = Make("Save", Green, 92); save.ForeColor = Color.FromArgb(16, 30, 20); save.Click += delegate { SaveAll(); };
            restore = Make("Restore original keys", Card, 168); restore.Click += delegate { RestoreAll(); };
            list = Make("Save a key list to desktop", Card, 192); list.Click += delegate { SaveList(); };
            row.Controls.AddRange(new Control[] { change, padPick, clear, save, restore, list });
            bottom.Controls.Add(row);

            grid.Dock = DockStyle.Fill; grid.ReadOnly = true; grid.AllowUserToAddRows = false; grid.AllowUserToDeleteRows = false; grid.AllowUserToResizeRows = false; grid.RowHeadersVisible = false; grid.MultiSelect = false;
            grid.SelectionMode = DataGridViewSelectionMode.FullRowSelect; grid.BackgroundColor = Dark; grid.GridColor = Line; grid.BorderStyle = BorderStyle.None; grid.EnableHeadersVisualStyles = false; grid.ColumnHeadersHeight = 30;
            grid.ColumnHeadersHeightSizeMode = DataGridViewColumnHeadersHeightSizeMode.DisableResizing;
            grid.ColumnHeadersDefaultCellStyle.BackColor = Card; grid.ColumnHeadersDefaultCellStyle.ForeColor = Dim; grid.ColumnHeadersDefaultCellStyle.SelectionBackColor = Card;
            grid.DefaultCellStyle.BackColor = Dark; grid.DefaultCellStyle.ForeColor = Fg; grid.DefaultCellStyle.SelectionBackColor = Color.FromArgb(38, 62, 110); grid.DefaultCellStyle.SelectionForeColor = Color.White;
            grid.RowTemplate.Height = 26; grid.AutoSizeColumnsMode = DataGridViewAutoSizeColumnsMode.Fill;
            string[] heads = { "Mod", "Action", "Key", "Also used by" }; float[] w = { 24, 30, 16, 30 };
            for (int i = 0; i < 4; i++) grid.Columns.Add(new DataGridViewTextBoxColumn { HeaderText = heads[i], FillWeight = w[i], SortMode = DataGridViewColumnSortMode.NotSortable });
            grid.SelectionChanged += delegate { if (!loading) ShowDetail(); };
            grid.CellDoubleClick += delegate(object s, DataGridViewCellEventArgs e) { if (e.RowIndex >= 0) BeginChange(); };
            Panel holder = new Panel { Dock = DockStyle.Fill, Padding = new Padding(16, 4, 16, 0) }; holder.Controls.Add(grid);
            Controls.Add(holder); Controls.Add(bottom); Controls.Add(top);
            Load += delegate { Reload(); };
            FormClosing += delegate(object s, FormClosingEventArgs e)
            {
                if (!Dirty()) return;
                DialogResult r = MessageBox.Show(this, "Save your key changes?", Text, MessageBoxButtons.YesNoCancel);
                if (r == DialogResult.Cancel || (r == DialogResult.Yes && !SaveAll())) e.Cancel = true;
            };
        }

        Button Make(string t, Color back, int w)
        {
            Button b = new Button { Text = t, FlatStyle = FlatStyle.Flat, BackColor = back, ForeColor = Fg, UseVisualStyleBackColor = false, Size = new Size(w, 36), Margin = new Padding(6, 2, 6, 2) };
            b.FlatAppearance.BorderColor = back == Card ? Line : back; return b;
        }

        bool Dirty() { if (files != null) foreach (IniFile f in files) if (f.Changed) return true; return false; }

        void Reload()
        {
            files = ControlScan.Files(game); all = ControlScan.Find(files);
            all.Sort(delegate(Binding a, Binding b)
            {
                int c = Rank(a).CompareTo(Rank(b)); if (c == 0) c = string.Compare(a.Mod, b.Mod, StringComparison.OrdinalIgnoreCase);
                if (c == 0) c = string.Compare(a.Key.File.Rel, b.Key.File.Rel, StringComparison.OrdinalIgnoreCase);
                return c != 0 ? c : a.Key.Index.CompareTo(b.Key.Index);
            });
            Fill(null);
        }
        static int Rank(Binding b) { return b.Mod == "LSPDFR" ? 0 : b.Mod.StartsWith("Policing") ? 1 : b.Mod.StartsWith("ELS") ? 2 : 3; }

        void Fill(Binding keep)
        {
            if (all == null) return;
            if (keep == null) keep = Current();
            loading = true; grid.Rows.Clear(); int shared = 0, total = 0; string q = search.Text.Trim().ToLowerInvariant();
            foreach (Binding b in all)
            {
                if (b.Pad != showPad.Checked) continue;
                string also = ControlScan.Sharing(b, all); total++; if (also != "") shared++;
                if (onlyShared.Checked && also == "") continue;
                if (q != "" && !(b.Mod + " " + b.Action + " " + b.Shown + " " + b.Key.Name).ToLowerInvariant().Contains(q)) continue;
                string g = ControlScan.GameUse(b);
                int r = grid.Rows.Add(b.Mod, b.Action, b.Shown, also != "" ? also : g != "" ? "GTA: " + g : "");
                grid.Rows[r].Tag = b;
                grid.Rows[r].Cells[2].Style.ForeColor = b.Empty ? Dim : also != "" ? Yellow : Fg;
                grid.Rows[r].Cells[3].Style.ForeColor = also != "" ? Yellow : Dim;
            }
            grid.ClearSelection();
            foreach (DataGridViewRow r in grid.Rows) if (r.Tag == keep || (keep == null && r.Index == 0)) { r.Selected = true; grid.CurrentCell = r.Cells[0]; break; }
            if (grid.SelectedRows.Count == 0 && grid.Rows.Count > 0) { grid.Rows[0].Selected = true; grid.CurrentCell = grid.Rows[0].Cells[0]; }
            loading = false;
            info.Text = total == 0 ? "" : total + (showPad.Checked ? " buttons, " : " keys, ") + shared + " shared between mods" + (Dirty() ? "   (not saved yet)" : "");
            info.ForeColor = Dirty() ? Yellow : Dim;
            ShowDetail();
        }

        Binding Current() { return grid.SelectedRows.Count > 0 ? grid.SelectedRows[0].Tag as Binding : null; }

        void ShowDetail()
        {
            waiting = null; Listening = false; Binding b = Current();
            change.Enabled = clear.Enabled = b != null; change.Text = "Change key";
            change.Visible = b == null || !b.Pad; padPick.Visible = b != null && b.Pad;
            if (b == null)
            {
                detail.ForeColor = Dim;
                detail.Text = all.Count == 0 ? "No key settings found yet. Install the mods, go on duty once so they create their settings files, then open this again." : "Nothing matches.";
                return;
            }
            if (b.Pad) { loading = true; padPick.SelectedItem = b.Key.Value; loading = false; }
            string also = ControlScan.Sharing(b, all), g = ControlScan.GameUse(b);
            detail.ForeColor = also != "" ? Yellow : Fg;
            detail.Text = b.Mod + ": " + b.Action + " = " + b.Shown
                + (also != "" ? "\nAlso used by " + also + ". That's only a problem if both can happen at the same moment." : g != "" ? "\nGTA also uses this key: " + g + ". Often fine, but change it if they clash." : "")
                + (b.Key.Help != "" && also == "" ? "\n" + b.Key.Help : "");
        }

        void BeginChange()
        {
            Binding b = Current(); if (b == null || b.Pad) return;
            waiting = b; Listen(); change.Text = "Press a key..."; detail.ForeColor = Color.FromArgb(120, 170, 250);
            detail.Text = "Press the new key for " + b.Action + (b.Modifier != null ? ". Hold Ctrl, Shift or Alt too if you want a combo." : ".") + "  Esc cancels.\nFree keys: " + FreeKeys();
            grid.Focus();
        }

        string FreeKeys()
        {
            List<string> free = new List<string>();
            foreach (string k in "F5 F6 F7 F8 F9 F10 F11 J K L U I O N M B G T X Y NumPad0 NumPad1 NumPad2 NumPad3 NumPad4 NumPad5 NumPad6 NumPad7 NumPad8 NumPad9 Insert Home End Delete".Split(' '))
            {
                bool used = KeyBook.Game.ContainsKey(k);
                foreach (Binding b in all) if (!b.Pad && !b.Empty && KeyBook.Plain(b.KeyName) == k) { used = true; break; }
                if (!used) free.Add(KeyBook.Friendly(k));
                if (free.Count == 14) break;
            }
            return free.Count == 0 ? "none, so use a combo" : string.Join(", ", free.ToArray());
        }

        protected override void CaptureCancelled() { ShowDetail(); }
        protected override void Captured(Keys k, string mod)
        {
            Binding b = waiting; waiting = null;
            bool dropped = mod != "None" && b.Modifier == null;
            KeyAdvice.Apply(b, k.ToString(), mod); Fill(b);
            if (dropped) { detail.ForeColor = Yellow; detail.Text = b.Action + " = " + b.Shown + "\nThis mod doesn't support Ctrl, Shift or Alt combos for this one, so only the key was set."; }
        }

        void RunWizard()
        {
            bool save; using (WizardForm w = new WizardForm(all)) save = w.ShowDialog(this) == DialogResult.OK;
            if (save) SaveAll(); else Fill(null);
        }

        bool SaveAll()
        {
            int n = 0;
            try
            {
                foreach (IniFile f in files)
                {
                    if (!f.Changed) continue;
                    string keep = Path.Combine(Originals, f.Rel);
                    if (!File.Exists(keep)) { Directory.CreateDirectory(Path.GetDirectoryName(keep)); File.Copy(f.FullPath, keep); }
                    f.Save(); n++;
                }
            }
            catch (UnauthorizedAccessException) { MessageBox.Show(this, "Windows blocked saving there. Close this, click Reopen as administrator, and try again.", Text); return false; }
            catch (IOException e) { MessageBox.Show(this, "Could not save: " + e.Message, Text); return false; }
            Fill(null); detail.ForeColor = Green; detail.Text = n == 0 ? "Nothing to save." : "Saved. If the game is open, restart it to use the new keys."; return true;
        }

        void RestoreAll()
        {
            string[] kept = Directory.Exists(Originals) ? Directory.GetFiles(Originals, "*", SearchOption.AllDirectories) : new string[0];
            if (kept.Length == 0) { foreach (IniFile f in files) f.Changed = false; Reload(); detail.Text = "Nothing saved yet, so the keys are already the originals."; return; }
            if (MessageBox.Show(this, "Put back the settings files from before your first key change? Other changes made to those files since then are lost.", Text, MessageBoxButtons.YesNo) != DialogResult.Yes) return;
            try
            {
                foreach (string k in kept)
                {
                    string to = Path.Combine(game, k.Substring(Originals.Length).TrimStart('\\', '/'));
                    if (File.Exists(to)) File.Copy(k, to, true);
                    File.Delete(k);
                }
            }
            catch (Exception e) { MessageBox.Show(this, "Could not restore: " + e.Message, Text); return; }
            Reload(); detail.ForeColor = Green; detail.Text = "Original keys restored.";
        }

        void SaveList()
        {
            StringBuilder s = new StringBuilder("MY LSPDFR KEYS\r\n"); string last = "";
            foreach (Binding b in all)
            {
                if (b.Empty || b.Pad != showPad.Checked) continue;
                if (b.Mod != last) { s.Append("\r\n" + b.Mod.ToUpperInvariant() + "\r\n"); last = b.Mod; }
                s.Append("  " + b.Shown.PadRight(24) + b.Action + "\r\n");
            }
            string dir = Environment.GetFolderPath(Environment.SpecialFolder.DesktopDirectory); if (dir == "" || !Directory.Exists(dir)) dir = game;
            string to = Path.Combine(dir, "LSPDFR-keys.txt");
            try { File.WriteAllText(to, s.ToString()); detail.ForeColor = Green; detail.Text = "Saved " + to; } catch (Exception e) { detail.ForeColor = Red; detail.Text = e.Message; }
        }
    }
}

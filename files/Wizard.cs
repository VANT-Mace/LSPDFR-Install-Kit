// Key setup: walks through only the important keys and suggests free ones.
using System;
using System.Collections.Generic;
using System.Drawing;
using System.Runtime.InteropServices;
using System.Text.RegularExpressions;
using System.Windows.Forms;

namespace LspdfrKit
{
    // Listens for one key press, including Ctrl, Shift and Alt combos
    class CaptureForm : Form
    {
        [DllImport("user32.dll")] static extern short GetAsyncKeyState(int key);
        protected bool Listening; Keys heldAlone = Keys.None;
        protected virtual void Captured(Keys k, string mod) { }
        protected virtual void CaptureCancelled() { }
        protected void Listen() { Listening = true; heldAlone = Keys.None; }
        static bool Down(int vk) { try { return (GetAsyncKeyState(vk) & 0x8000) != 0; } catch { return false; } }
        void Done(Keys k, string mod) { Listening = false; heldAlone = Keys.None; Captured(k, mod); }

        protected override bool ProcessCmdKey(ref Message msg, Keys data)
        {
            if (!Listening) return base.ProcessCmdKey(ref msg, data);
            Keys k = data & Keys.KeyCode;
            if (k == Keys.Escape) { Listening = false; CaptureCancelled(); return true; }
            if (k == Keys.ShiftKey || k == Keys.ControlKey || k == Keys.Menu || (k >= Keys.LShiftKey && k <= Keys.RMenu))
            {
                // Could be the start of a combo. Used by itself only if it is released alone.
                if (k == Keys.ShiftKey) k = Down(0xA1) ? Keys.RShiftKey : Keys.LShiftKey;
                else if (k == Keys.ControlKey) k = Down(0xA3) ? Keys.RControlKey : Keys.LControlKey;
                else if (k == Keys.Menu) k = Down(0xA5) ? Keys.RMenu : Keys.LMenu;
                heldAlone = k; return true;
            }
            Done(k, (data & Keys.Control) != 0 ? "LControlKey" : (data & Keys.Shift) != 0 ? "LShiftKey" : (data & Keys.Alt) != 0 ? "LMenu" : "None");
            return true;
        }
        protected override void OnKeyUp(KeyEventArgs e)
        {
            if (Listening && heldAlone != Keys.None) { Done(heldAlone, "None"); e.Handled = true; }
            base.OnKeyUp(e);
        }
    }

    class Ask { public Binding B; public string Title, Why, Tip = ""; public string[] Like; public string OldKey, OldMod, OldShown; }

    static class KeyAdvice
    {
        class Rule { public string Mod, Name, Title, Why, Like; public int Max = 1; }
        static Rule R(string mod, string name, string title, string why, string like, int max) { return new Rule { Mod = mod, Name = name, Title = title, Why = why, Like = like, Max = max }; }
        // In the order they are asked. An empty title uses the mod's own name for the action.
        static readonly Rule[] rules = {
            R("^LSPDFR", "accept_?callout", "Accept a callout", "Takes the call dispatch just offered you.", "Y U", 1),
            R("^LSPDFR", "traffic_?stop_?start", "Start a traffic stop", "Pulls over the car in front of you.", "LShiftKey G", 1),
            R("^LSPDFR", "traffic_?stop_?interact", "Talk during a traffic stop", "Opens the options at the driver's window.", "E G T", 1),
            R("^LSPDFR", "perform_?arrest", "Arrest someone", "Used up close, once they give up.", "E G", 1),
            R("^LSPDFR", "pursuit_?menu", "Pursuit menu", "Options while you're chasing someone.", "N X K", 1),
            R("^LSPDFR", "backup", "LSPDFR backup menu", "Calls other units with LSPDFR's own menu.", "B", 1),
            R("^Policing", "backup", "", "Policing Redefined's backup controls.", "B N", 2),
            R("^Policing", "interact|menu|context|stop", "", "Policing Redefined's main controls, for stops, searches and arrests.", "T G X", 3),
            R("^ELS", "^Toggle_LSTG$", "Emergency lights", "Steps through your light stages.", "J", 1),
            R("^ELS", "^Toggle_SIRN$", "Siren", "Turns the main siren on and off.", "G K", 1),
            R("^ELS", "^Sound_Ahorn$", "Air horn", "Hold it to sound the horn.", "Y U", 1),
            R("^ELS", "^Sound_Manul$", "Manual siren", "Hold it to run the siren by hand.", "T U I", 1),
            R("AI ?Dispatch|^BLR|Blue ?line|Grammar", "talk|radio|push|ptt|mic|speak|transmit", "Talk to dispatch", "Hold it while you speak on the radio.", "RMenu CapsLock Oemtilde X", 1),
            R("MDT", "menu|open|toggle|mdt", "Open the CAD", "Opens MDT Pro in the game.", "F10 F9 F6", 1),
            R("Callout ?Interface", "menu|toggle|open|display", "Callout Interface", "Shows the details of your current call.", "F9 F6 F7", 1),
            R("^Spotlight", "^Toggle$", "Spotlight", "Turns your car's spotlight on and off.", "I O U", 1),
            R("Callouts", "dialog|dialogue|talk|speak|interact", "", "Talks to people on this pack's calls.", "Y U I", 1),
            R("Callouts", "end|finish|clear", "", "Ends this pack's call by hand.", "End Delete", 1) };

        public static List<Ask> Important(List<Binding> all)
        {
            List<Ask> asks = new List<Ask>(); List<Binding> used = new List<Binding>();
            bool policing = false; foreach (Binding b in all) if (b.Mod.StartsWith("Policing") && Regex.IsMatch(b.Key.Name, "backup", RegexOptions.IgnoreCase)) policing = true;
            foreach (Rule r in rules)
            {
                Dictionary<string, int> perMod = new Dictionary<string, int>();
                foreach (Binding b in all)
                {
                    if (b.Pad || used.Contains(b) || !Regex.IsMatch(b.Mod, r.Mod, RegexOptions.IgnoreCase) || !Regex.IsMatch(b.Key.Name, r.Name, RegexOptions.IgnoreCase)) continue;
                    string m = b.Mod.Split(':')[0]; int n; perMod.TryGetValue(m, out n); if (n >= r.Max) continue; perMod[m] = n + 1;
                    used.Add(b);
                    Ask a = new Ask { B = b, Title = r.Title == "" ? b.Action : r.Title, Why = r.Why, Like = r.Like.Split(' '), OldKey = b.Key.Value, OldMod = b.Modifier == null ? null : b.Modifier.Value, OldShown = b.Shown };
                    if (a.Title == "LSPDFR backup menu" && policing) a.Tip = "Policing Redefined has its own backup menu. Turning this one off stops both from opening.";
                    asks.Add(a);
                }
            }
            return asks;
        }

        static readonly string[] general = "G X T B N Y U J K L I O M F6 F7 F8 F9 F5 F11 Oemtilde NumPad0 NumPad1 NumPad2 NumPad3 NumPad4 NumPad5 NumPad6 NumPad7 NumPad8 NumPad9 Insert Home Delete".Split(' ');

        // Free means no installed mod uses it, alone or in a combo, and GTA doesn't either
        public static List<string> Suggest(Ask a, List<Binding> all, int count)
        {
            List<string> best = new List<string>(), order = new List<string>(a.Like); order.AddRange(general);
            foreach (string raw in order)
            {
                string k = KeyBook.Canon(raw == "CapsLock" ? "Capital" : raw), p = KeyBook.Plain(k);
                if (best.Contains(k) || KeyBook.Game.ContainsKey(p) || k == a.B.KeyName) continue;
                bool taken = false;
                foreach (Binding b in all) if (b != a.B && !b.Pad && !b.Empty && (KeyBook.Plain(b.KeyName) == p || (KeyBook.Plain(b.ModName) == p))) { taken = true; break; }
                if (!taken) best.Add(k);
                if (best.Count == count) break;
            }
            return best;
        }

        // Many mods ignore Ctrl, Shift and Alt, so a combo can still set off a mod that uses the plain key
        public static string PlainUser(Binding b, List<Binding> all)
        {
            if (b.Empty || KeyBook.Plain(b.ModName) == "None") return "";
            foreach (Binding o in all) if (o != b && !o.Pad && !o.Empty && KeyBook.Plain(o.KeyName) == KeyBook.Plain(b.KeyName) && KeyBook.Plain(o.ModName) == "None") return KeyBook.Friendly(o.KeyName) + " alone is " + o.Mod.Split(':')[0] + " (" + o.Action + ")";
            return "";
        }

        public static void Apply(Binding b, string key, string mod)
        {
            b.Key.Set(b.Codes ? KeyBook.Code(key).ToString() : key);
            if (b.Modifier != null) b.Modifier.Set(mod);
        }

        // Leaves good keys alone. When two clash, the one asked about first keeps its key.
        public static void FixAll(List<Ask> asks, List<Binding> all, int from)
        {
            for (int i = from; i < asks.Count; i++)
            {
                Ask a = asks[i]; if (a.B.Empty) continue;
                bool clash = false;
                foreach (Binding o in all)
                {
                    if (o == a.B || o.Empty || o.Combo != a.B.Combo || o.Mod.Split(':')[0] == a.B.Mod.Split(':')[0]) continue;
                    int at = asks.FindIndex(delegate(Ask x) { return x.B == o; });
                    if (at < i) clash = true;   // -1 means not on the list, so it won't be moved later
                }
                if (a.Tip != "" && ControlScan.Sharing(a.B, all) != "") { Apply(a.B, "None", "None"); continue; }
                if (!clash) continue;
                List<string> s = Suggest(a, all, 1); if (s.Count > 0) Apply(a.B, s[0], "None");
            }
        }
    }

    class WizardForm : CaptureForm
    {
        static readonly Color Bg = Color.FromArgb(24, 28, 36), Card = Color.FromArgb(34, 40, 51), Fg = Color.FromArgb(230, 234, 240), Dim = Color.FromArgb(152, 162, 178),
            Blue = Color.FromArgb(47, 111, 224), Green = Color.FromArgb(88, 196, 128), Yellow = Color.FromArgb(236, 190, 84), Sky = Color.FromArgb(120, 170, 250);
        readonly List<Binding> all; readonly List<Ask> every; List<Ask> asks; int at = -1; bool finished;
        readonly Dictionary<IniFile, bool> wasChanged = new Dictionary<IniFile, bool>();
        readonly Panel page = new Panel(); readonly FlowLayoutPanel row = new FlowLayoutPanel();

        public WizardForm(List<Binding> bindings)
        {
            all = bindings; every = KeyAdvice.Important(all); asks = every;
            foreach (Binding b in all) wasChanged[b.Key.File] = b.Key.File.Changed;
            Text = "Key setup"; BackColor = Bg; ForeColor = Fg; Font = new Font("Segoe UI", 10f);
            ClientSize = new Size(660, 480); FormBorderStyle = FormBorderStyle.FixedDialog; MaximizeBox = MinimizeBox = false; StartPosition = FormStartPosition.CenterParent; KeyPreview = true;
            page.Dock = DockStyle.Fill; row.Dock = DockStyle.Bottom; row.Height = 60; row.Padding = new Padding(20, 8, 12, 8); row.BackColor = Card;
            Controls.Add(page); Controls.Add(row);
            Load += delegate { Intro(); };
            FormClosing += delegate { if (!finished) PutBack(); };
        }

        void PutBack()
        {
            foreach (Ask a in every) { a.B.Key.Set(a.OldKey); if (a.B.Modifier != null) a.B.Modifier.Set(a.OldMod); }
            foreach (KeyValuePair<IniFile, bool> f in wasChanged) f.Key.Changed = f.Value;
        }

        Label Say(string t, int y, int h, float size, bool bold, Color c)
        {
            Label l = new Label { Text = t, Location = new Point(24, y), Size = new Size(612, h), ForeColor = c, Font = new Font("Segoe UI", size, bold ? FontStyle.Bold : FontStyle.Regular) };
            page.Controls.Add(l); return l;
        }
        Button Make(string t, Color back, int w, int h, MethodInvoker act)
        {
            Button b = new Button { Text = t, FlatStyle = FlatStyle.Flat, BackColor = back, ForeColor = back == Green ? Color.FromArgb(16, 30, 20) : Fg, UseVisualStyleBackColor = false, Size = new Size(w, h), Margin = new Padding(4, 2, 6, 2) };
            b.FlatAppearance.BorderColor = back == Card ? Color.FromArgb(76, 88, 110) : back; b.Click += delegate { act(); }; return b;
        }
        void Clear() { Listening = false; page.Controls.Clear(); row.Controls.Clear(); }
        int Clashes(List<Ask> list) { int n = 0; foreach (Ask a in list) if (ControlScan.Sharing(a.B, all) != "") n++; return n; }

        void Intro()
        {
            Clear(); Say("Key setup", 24, 38, 18f, true, Fg);
            if (every.Count == 0)
            {
                Say("No important keys found yet. Install the mods and go on duty once so they create their settings, then come back.", 74, 60, 11f, false, Dim);
                row.Controls.Add(Make("Close", Card, 100, 40, delegate { Close(); })); return;
            }
            int c = Clashes(every);
            Say("There are " + every.Count + " keys you'll use all the time. " + (c == 0 ? "None of them clash with another mod right now." : (c == 1 ? "1 of them uses" : c + " of them use") + " the same key as another mod."), 74, 50, 11f, false, c == 0 ? Green : Yellow);
            int y = 140;
            if (c > 0)
            {
                Choice("Fix the clashes for me", "Moves the clashing keys to free ones and shows you the result.", Blue, ref y, delegate { KeyAdvice.FixAll(every, all, 0); Summary(); });
                Choice("Ask me about the clashing ones", c == 1 ? "Just that one." : "Just those " + c + ", one at a time.", Card, ref y, delegate { asks = every.FindAll(delegate(Ask a) { return ControlScan.Sharing(a.B, all) != ""; }); Show(0); });
            }
            Choice("Go through all " + every.Count, "One at a time, with suggestions.", c > 0 ? Card : Blue, ref y, delegate { asks = every; Show(0); });
            row.Controls.Add(Make("Cancel", Card, 100, 40, delegate { Close(); }));
        }
        void Choice(string t, string why, Color back, ref int y, MethodInvoker act)
        {
            Button b = Make(t, back, 280, 48, act); b.Location = new Point(24, y); b.Font = new Font("Segoe UI", 10.5f, FontStyle.Bold); page.Controls.Add(b);
            page.Controls.Add(new Label { Text = why, ForeColor = Dim, Location = new Point(320, y + 4), Size = new Size(316, 44), TextAlign = ContentAlignment.MiddleLeft }); y += 64;
        }

        void Show(int i) { Show(i, ""); }
        void Show(int i, string note)
        {
            at = i; Clear(); Ask a = asks[i]; string also = ControlScan.Sharing(a.B, all), g = ControlScan.GameUse(a.B);
            Say((i + 1) + " of " + asks.Count + "   " + a.B.Mod.Split(':')[0], 18, 22, 9.5f, false, Dim);
            Say(a.Title, 42, 38, 17f, true, Fg); Say(a.Why, 82, 24, 10.5f, false, Dim);
            Panel now = new Panel { Location = new Point(24, 116), Size = new Size(612, 92), BackColor = Card }; page.Controls.Add(now);
            string near = KeyAdvice.PlainUser(a.B, all);
            now.Controls.Add(new Label { Text = a.B.Shown, Font = new Font("Segoe UI", 16f, FontStyle.Bold), ForeColor = a.B.Empty ? Dim : also != "" || near != "" ? Yellow : Green, Location = new Point(14, 12), Size = new Size(190, 68), TextAlign = ContentAlignment.MiddleLeft });
            string state = note != "" ? note : a.B.Empty ? "This is turned off." : also != "" ? "Clashes with " + also + "." : g != "" ? "No mod clash. GTA uses it too (" + g + "), which is usually fine." : near != "" ? near + ", which might also go off when you press this combo." : "Good. Nothing else uses this key.";
            if (a.Tip != "" && !a.B.Empty) state += "\n" + a.Tip;
            now.Controls.Add(new Label { Text = state, ForeColor = also != "" || near != "" ? Yellow : Fg, Location = new Point(210, 8), Size = new Size(392, 76), TextAlign = ContentAlignment.MiddleLeft });
            Say("Free keys", 226, 22, 10f, true, Fg);
            FlowLayoutPanel keys = new FlowLayoutPanel { Location = new Point(18, 250), Size = new Size(624, 56) }; page.Controls.Add(keys);
            foreach (string k in KeyAdvice.Suggest(a, all, 6)) { string key = k; Button b = Make(KeyBook.Friendly(k), Card, 94, 44, delegate { KeyAdvice.Apply(asks[at].B, key, "None"); Show(at); }); b.Font = new Font("Segoe UI", 11f, FontStyle.Bold); keys.Controls.Add(b); }
            FlowLayoutPanel own = new FlowLayoutPanel { Location = new Point(18, 312), Size = new Size(624, 50) }; page.Controls.Add(own);
            Button press = null;
            press = Make("Press my own key", Card, 194, 40, delegate { press.Text = a.B.Modifier != null ? "Press a key or combo..." : "Press a key..."; press.ForeColor = Sky; page.Focus(); Listen(); });
            own.Controls.Add(press); own.Controls.Add(Make("Turn it off", Card, 110, 40, delegate { KeyAdvice.Apply(asks[at].B, "None", "None"); Show(at); }));
            if (a.B.Shown != a.OldShown) own.Controls.Add(Make("Put back " + a.OldShown, Card, 190, 40, delegate { a.B.Key.Set(a.OldKey); if (a.B.Modifier != null) a.B.Modifier.Set(a.OldMod); Show(at); }));
            row.Controls.Add(Make(i + 1 == asks.Count ? "Finish" : a.B.Shown == a.OldShown ? "Keep it" : "Next", Blue, 120, 40, delegate { if (at + 1 < asks.Count) Show(at + 1); else Summary(); }));
            row.Controls.Add(Make("Back", Card, 84, 40, delegate { if (at > 0) Show(at - 1); else Intro(); }));
            if (i + 1 < asks.Count) row.Controls.Add(Make("Do the rest for me", Card, 170, 40, delegate { KeyAdvice.FixAll(asks, all, asks[at].B.Shown == asks[at].OldShown ? at : at + 1); Summary(); }));
            row.Controls.Add(Make("Cancel", Card, 90, 40, delegate { Close(); }));
        }

        protected override void Captured(Keys k, string mod)
        {
            Binding b = asks[at].B; KeyAdvice.Apply(b, k.ToString(), mod);
            Show(at, mod != "None" && b.Modifier == null ? "This mod can't use combos here, so only " + b.Shown + " was set." + (ControlScan.Sharing(b, all) != "" ? " It clashes with " + ControlScan.Sharing(b, all) + "." : "") : "");
        }
        protected override void CaptureCancelled() { Show(at); }

        void Summary()
        {
            Clear(); List<string> lines = new List<string>(); int left = Clashes(every);
            foreach (Ask a in every) if (a.B.Shown != a.OldShown) lines.Add(a.Title + (a.B.Mod.Contains("Policing") || a.B.Mod.Contains("allout") ? " (" + a.B.Mod.Split(':')[0] + ")" : "") + ":   " + a.OldShown + "  \u2192  " + a.B.Shown);
            Say(lines.Count == 0 ? "No changes" : lines.Count == 1 ? "1 key changed" : lines.Count + " keys changed", 24, 38, 18f, true, Fg);
            Say(left == 0 ? "None of your important keys clash now." : left + " important key" + (left == 1 ? " still shares its" : "s still share their") + " key with another mod.", 68, 26, 11f, false, left == 0 ? Green : Yellow);
            TextBox t = new TextBox { Multiline = true, ReadOnly = true, ScrollBars = ScrollBars.Vertical, BorderStyle = BorderStyle.None, BackColor = Card, ForeColor = Fg, Location = new Point(24, 106), Size = new Size(612, 292), Text = lines.Count == 0 ? "Your keys are the same as before." : string.Join("\r\n", lines.ToArray()), Font = new Font("Segoe UI", 10.5f), TabStop = false };
            page.Controls.Add(t);
            if (lines.Count > 0) row.Controls.Add(Make("Save these keys", Green, 160, 40, delegate { finished = true; DialogResult = DialogResult.OK; Close(); }));
            row.Controls.Add(Make("Go through them", Card, 150, 40, delegate { asks = every; Show(0); }));
            row.Controls.Add(Make(lines.Count > 0 ? "Cancel changes" : "Close", Card, 140, 40, delegate { Close(); }));
            row.Controls[0].Focus();
        }
    }
}

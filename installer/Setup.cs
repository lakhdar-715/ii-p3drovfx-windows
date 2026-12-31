using System;
using System.Diagnostics;
using System.Drawing;
using System.Drawing.Drawing2D;
using System.IO;
using System.IO.Compression;
using System.Reflection;
using System.Runtime.InteropServices;
using System.Threading.Tasks;
using System.Windows.Forms;
using Microsoft.Win32;

namespace IiWindowsSetup
{
    internal static class M3
    {
        public static readonly Color Surface = Color.FromArgb(20, 18, 24);             // #141218
        public static readonly Color SurfaceCard = Color.FromArgb(29, 27, 32);         // #1D1B20
        public static readonly Color SurfaceHigh = Color.FromArgb(43, 41, 48);         // #2B2930
        public static readonly Color Outline = Color.FromArgb(73, 69, 79);             // #49454F
        public static readonly Color Primary = Color.FromArgb(208, 188, 255);          // #D0BCFF
        public static readonly Color PrimaryHover = Color.FromArgb(222, 206, 255);
        public static readonly Color OnPrimary = Color.FromArgb(56, 30, 114);          // #381E72
        public static readonly Color PrimaryContainer = Color.FromArgb(79, 55, 139);   // #4F378B
        public static readonly Color OnPrimaryContainer = Color.FromArgb(234, 221, 255);
        public static readonly Color OnSurface = Color.FromArgb(230, 224, 233);        // #E6E0E9
        public static readonly Color OnSurfaceVariant = Color.FromArgb(202, 196, 208); // #CAC4D0
        public static readonly Color Success = Color.FromArgb(129, 201, 149);

        public static GraphicsPath RoundedRect(RectangleF r, float radius)
        {
            var path = new GraphicsPath();
            float d = radius * 2f;
            if (d > r.Width) d = r.Width;
            if (d > r.Height) d = r.Height;
            path.AddArc(r.X, r.Y, d, d, 180, 90);
            path.AddArc(r.Right - d, r.Y, d, d, 270, 90);
            path.AddArc(r.Right - d, r.Bottom - d, d, d, 0, 90);
            path.AddArc(r.X, r.Bottom - d, d, d, 90, 90);
            path.CloseFigure();
            return path;
        }
    }

    internal class M3ToggleRow : Control
    {
        public bool Checked { get; set; }
        public string Title { get; set; }
        public string Subtitle { get; set; }
        private bool _hover;

        public M3ToggleRow(string title, string subtitle, bool initial)
        {
            Title = title;
            Subtitle = subtitle;
            Checked = initial;
            DoubleBuffered = true;
            Cursor = Cursors.Hand;
            Size = new Size(456, 52);
        }

        protected override void OnMouseEnter(EventArgs e) { _hover = true; Invalidate(); base.OnMouseEnter(e); }
        protected override void OnMouseLeave(EventArgs e) { _hover = false; Invalidate(); base.OnMouseLeave(e); }
        protected override void OnClick(EventArgs e)
        {
            if (!Enabled) return;
            Checked = !Checked;
            Invalidate();
            base.OnClick(e);
        }

        protected override void OnPaint(PaintEventArgs e)
        {
            var g = e.Graphics;
            g.SmoothingMode = SmoothingMode.AntiAlias;
            g.TextRenderingHint = System.Drawing.Text.TextRenderingHint.ClearTypeGridFit;

            if (_hover && Enabled)
            {
                using (var p = M3.RoundedRect(new RectangleF(0, 0, Width - 1, Height - 1), 14))
                using (var b = new SolidBrush(Color.FromArgb(20, 255, 255, 255)))
                    g.FillPath(b, p);
            }

            using (var tf = new Font("Segoe UI", 9.75f, FontStyle.Bold))
            using (var sf = new Font("Segoe UI", 8.25f))
            using (var tb = new SolidBrush(Enabled ? M3.OnSurface : M3.Outline))
            using (var sb = new SolidBrush(Enabled ? M3.OnSurfaceVariant : M3.Outline))
            {
                g.DrawString(Title, tf, tb, new PointF(12, 8));
                g.DrawString(Subtitle, sf, sb, new PointF(12, 28));
            }

            // M3 Switch track
            var track = new RectangleF(Width - 58, (Height - 26) / 2f, 44, 26);
            using (var tp = M3.RoundedRect(track, 13))
            {
                if (Checked)
                {
                    using (var b = new SolidBrush(Enabled ? M3.Primary : M3.Outline))
                        g.FillPath(b, tp);
                }
                else
                {
                    using (var b = new SolidBrush(M3.SurfaceHigh))
                    using (var pen = new Pen(M3.Outline, 1.5f))
                    {
                        g.FillPath(b, tp);
                        g.DrawPath(pen, tp);
                    }
                }
            }

            float thumbSize = Checked ? 18f : 14f;
            float thumbX = Checked ? (track.Right - thumbSize - 4f) : (track.X + 5f);
            float thumbY = track.Y + (track.Height - thumbSize) / 2f;
            using (var b = new SolidBrush(Checked ? M3.OnPrimary : M3.OnSurfaceVariant))
                g.FillEllipse(b, thumbX, thumbY, thumbSize, thumbSize);
        }
    }

    internal class M3Button : Control
    {
        public bool PrimaryStyle { get; set; }
        private bool _hover;
        private bool _down;

        public M3Button(string text, bool primary)
        {
            Text = text;
            PrimaryStyle = primary;
            DoubleBuffered = true;
            Cursor = Cursors.Hand;
            Size = new Size(116, 40);
            Font = new Font("Segoe UI", 9.5f, FontStyle.Bold);
        }

        protected override void OnMouseEnter(EventArgs e) { _hover = true; Invalidate(); base.OnMouseEnter(e); }
        protected override void OnMouseLeave(EventArgs e) { _hover = false; _down = false; Invalidate(); base.OnMouseLeave(e); }
        protected override void OnMouseDown(MouseEventArgs e) { _down = true; Invalidate(); base.OnMouseDown(e); }
        protected override void OnMouseUp(MouseEventArgs e) { _down = false; Invalidate(); base.OnMouseUp(e); }

        protected override void OnPaint(PaintEventArgs e)
        {
            var g = e.Graphics;
            g.SmoothingMode = SmoothingMode.AntiAlias;
            g.TextRenderingHint = System.Drawing.Text.TextRenderingHint.ClearTypeGridFit;

            Color bg, fg;
            if (!Enabled)
            {
                bg = M3.SurfaceHigh;
                fg = M3.Outline;
            }
            else if (PrimaryStyle)
            {
                bg = _down ? M3.PrimaryContainer : (_hover ? M3.PrimaryHover : M3.Primary);
                fg = _down ? M3.OnPrimaryContainer : M3.OnPrimary;
            }
            else
            {
                bg = _down ? M3.Outline : (_hover ? M3.SurfaceHigh : Color.Transparent);
                fg = M3.Primary;
            }

            using (var path = M3.RoundedRect(new RectangleF(1, 1, Width - 2, Height - 2), Height / 2f - 1))
            {
                using (var b = new SolidBrush(bg))
                    g.FillPath(b, path);
                if (!PrimaryStyle && Enabled)
                {
                    using (var pen = new Pen(M3.Outline, 1f))
                        g.DrawPath(pen, path);
                }
            }

            using (var sf = new StringFormat { Alignment = StringAlignment.Center, LineAlignment = StringAlignment.Center })
            using (var tb = new SolidBrush(fg))
                g.DrawString(Text, Font, tb, new RectangleF(0, 0, Width, Height), sf);
        }
    }

    internal class M3ProgressBar : Control
    {
        private int _value;
        public int Value
        {
            get { return _value; }
            set { _value = Math.Max(0, Math.Min(100, value)); Invalidate(); }
        }

        public M3ProgressBar()
        {
            DoubleBuffered = true;
            Size = new Size(456, 8);
        }

        protected override void OnPaint(PaintEventArgs e)
        {
            var g = e.Graphics;
            g.SmoothingMode = SmoothingMode.AntiAlias;
            float r = Height / 2f;

            using (var track = M3.RoundedRect(new RectangleF(0, 0, Width, Height), r))
            using (var b = new SolidBrush(M3.SurfaceHigh))
                g.FillPath(b, track);

            if (_value > 0)
            {
                float w = Math.Max(Height, Width * (_value / 100f));
                using (var fill = M3.RoundedRect(new RectangleF(0, 0, w, Height), r))
                using (var b = new SolidBrush(_value >= 100 ? M3.Success : M3.Primary))
                    g.FillPath(b, fill);
            }
        }
    }

    public class SetupForm : Form
    {
        [DllImport("user32.dll")]
        private static extern bool ReleaseCapture();
        [DllImport("user32.dll")]
        private static extern int SendMessage(IntPtr hWnd, int Msg, int wParam, int lParam);

        private M3ToggleRow _togFonts;
        private M3ToggleRow _togStartup;
        private M3ToggleRow _togDesktop;
        private M3ToggleRow _togLaunch;
        private M3ProgressBar _progress;
        private Label _statusLabel;
        private Label _percentLabel;
        private M3Button _btnInstall;
        private M3Button _btnCancel;

        public SetupForm()
        {
            Text = "ii-p3drovfx for Windows — Setup";
            Size = new Size(520, 468);
            FormBorderStyle = FormBorderStyle.None;
            StartPosition = FormStartPosition.CenterScreen;
            BackColor = M3.Surface;
            ForeColor = M3.OnSurface;
            DoubleBuffered = true;

            using (var path = M3.RoundedRect(new RectangleF(0, 0, Width, Height), 28))
                Region = new Region(path);

            MouseDown += DragWindow;

            // Minimal top-right close icon
            var btnX = new Label
            {
                Text = "×",
                Font = new Font("Segoe UI", 16f),
                ForeColor = M3.OnSurfaceVariant,
                BackColor = Color.Transparent,
                TextAlign = ContentAlignment.MiddleCenter,
                Size = new Size(34, 34),
                Location = new Point(Width - 46, 12),
                Cursor = Cursors.Hand
            };
            btnX.MouseEnter += (s, e) => btnX.ForeColor = M3.OnSurface;
            btnX.MouseLeave += (s, e) => btnX.ForeColor = M3.OnSurfaceVariant;
            btnX.Click += (s, e) => Close();
            Controls.Add(btnX);

            // Options card
            var optionsPanel = new Panel
            {
                Location = new Point(24, 134),
                Size = new Size(472, 224),
                BackColor = M3.SurfaceCard
            };
            using (var cp = M3.RoundedRect(new RectangleF(0, 0, optionsPanel.Width, optionsPanel.Height), 20))
                optionsPanel.Region = new Region(cp);

            _togFonts = new M3ToggleRow("Install bundled fonts", "Registers per-user fonts with no admin prompt", true) { Location = new Point(8, 8) };
            _togStartup = new M3ToggleRow("Launch on Windows startup", "Starts automatically after signing in", true) { Location = new Point(8, 60) };
            _togDesktop = new M3ToggleRow("Create Desktop shortcut", "Quick access from your desktop", true) { Location = new Point(8, 112) };
            _togLaunch = new M3ToggleRow("Launch after installation", "Opens ii-windows right when setup finishes", true) { Location = new Point(8, 164) };
            optionsPanel.Controls.AddRange(new Control[] { _togFonts, _togStartup, _togDesktop, _togLaunch });
            Controls.Add(optionsPanel);

            // Status & Progress
            _statusLabel = new Label
            {
                Text = "Ready to install to %LOCALAPPDATA%",
                Font = new Font("Segoe UI", 8.75f),
                ForeColor = M3.OnSurfaceVariant,
                Location = new Point(30, 372),
                Size = new Size(390, 20)
            };
            _percentLabel = new Label
            {
                Text = "0%",
                Font = new Font("Segoe UI", 8.75f, FontStyle.Bold),
                ForeColor = M3.Primary,
                TextAlign = ContentAlignment.MiddleRight,
                Location = new Point(428, 372),
                Size = new Size(60, 20)
            };
            _progress = new M3ProgressBar { Location = new Point(30, 396), Size = new Size(460, 8) };
            Controls.AddRange(new Control[] { _statusLabel, _percentLabel, _progress });

            // Action buttons
            _btnCancel = new M3Button("Cancel", false) { Location = new Point(252, 416), Size = new Size(108, 38) };
            _btnCancel.Click += (s, e) => Close();

            _btnInstall = new M3Button("Install", true) { Location = new Point(368, 416), Size = new Size(122, 38) };
            _btnInstall.Click += OnInstallClick;

            Controls.AddRange(new Control[] { _btnCancel, _btnInstall });
        }

        private void DragWindow(object sender, MouseEventArgs e)
        {
            if (e.Button == MouseButtons.Left)
            {
                ReleaseCapture();
                SendMessage(Handle, 0xA1, 0x2, 0);
            }
        }

        protected override void OnPaint(PaintEventArgs e)
        {
            var g = e.Graphics;
            g.SmoothingMode = SmoothingMode.AntiAlias;
            g.TextRenderingHint = System.Drawing.Text.TextRenderingHint.ClearTypeGridFit;

            // Subtle outer M3 border
            using (var borderPath = M3.RoundedRect(new RectangleF(0.5f, 0.5f, Width - 1, Height - 1), 28))
            using (var pen = new Pen(M3.Outline, 1f))
                g.DrawPath(pen, borderPath);

            // Header icon squircle badge
            var badge = new RectangleF(26, 26, 62, 62);
            using (var bp = M3.RoundedRect(badge, 18))
            using (var brush = new LinearGradientBrush(badge, M3.PrimaryContainer, Color.FromArgb(103, 80, 164), 45f))
                g.FillPath(brush, bp);

            using (var gf = new Font("Segoe UI", 20f, FontStyle.Bold))
            using (var sf = new StringFormat { Alignment = StringAlignment.Center, LineAlignment = StringAlignment.Center })
            using (var gb = new SolidBrush(M3.OnPrimaryContainer))
                g.DrawString("ii", gf, gb, badge, sf);

            // Title & subtitle
            using (var tf = new Font("Segoe UI", 17f, FontStyle.Bold))
            using (var tb = new SolidBrush(M3.OnSurface))
                g.DrawString("ii-p3drovfx for Windows", tf, tb, new PointF(104, 28));

            using (var subf = new Font("Segoe UI", 9.25f))
            using (var subb = new SolidBrush(M3.OnSurfaceVariant))
                g.DrawString("Material 3 Expressive Shell · Full Portable Setup\nPer-user install · Zero admin rights required", subf, subb, new PointF(105, 62));

            // Pill tag
            var chip = new RectangleF(26, 100, 128, 22);
            using (var cp = M3.RoundedRect(chip, 11))
            using (var cb = new SolidBrush(M3.SurfaceHigh))
                g.FillPath(cb, cp);
            using (var cf = new Font("Segoe UI", 8f, FontStyle.Bold))
            using (var csf = new StringFormat { Alignment = StringAlignment.Center, LineAlignment = StringAlignment.Center })
            using (var ctb = new SolidBrush(M3.Primary))
                g.DrawString("WINDOWS 10 / 11", cf, ctb, chip, csf);
        }

        private void SetStatus(string text, int percent)
        {
            if (InvokeRequired)
            {
                Invoke(new Action(() => SetStatus(text, percent)));
                return;
            }
            _statusLabel.Text = text;
            _percentLabel.Text = percent + "%";
            _percentLabel.ForeColor = percent >= 100 ? M3.Success : M3.Primary;
            _progress.Value = percent;
        }

        private async void OnInstallClick(object sender, EventArgs e)
        {
            _btnInstall.Enabled = false;
            _btnCancel.Enabled = false;
            _togFonts.Enabled = false;
            _togStartup.Enabled = false;
            _togDesktop.Enabled = false;
            _togLaunch.Enabled = false;

            bool installFonts = _togFonts.Checked;
            bool addStartup = _togStartup.Checked;
            bool addDesktop = _togDesktop.Checked;
            bool launchNow = _togLaunch.Checked;

            try
            {
                await Task.Run(() => RunInstall(installFonts, addStartup, addDesktop));
                SetStatus("Installation complete!", 100);
                _btnCancel.Text = "Finish";
                _btnCancel.PrimaryStyle = true;
                _btnCancel.Enabled = true;
                _btnCancel.Invalidate();

                if (launchNow)
                {
                    string localApp = Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData);
                    string qsw = Path.Combine(localApp, "ii-windows", "qsw.exe");
                    string shellQml = Path.Combine(localApp, "quickshell", "ii", "shell.qml");
                    if (File.Exists(qsw) && File.Exists(shellQml))
                    {
                        Process.Start(new ProcessStartInfo
                        {
                            FileName = qsw,
                            Arguments = "-p \"" + shellQml + "\"",
                            UseShellExecute = true
                        });
                    }
                }
            }
            catch (Exception ex)
            {
                SetStatus("Error: " + ex.Message, 0);
                MessageBox.Show(ex.ToString(), "Installation Failed", MessageBoxButtons.OK, MessageBoxIcon.Error);
                _btnInstall.Enabled = true;
                _btnCancel.Enabled = true;
            }
        }

        private void RunInstall(bool installFonts, bool addStartup, bool addDesktop)
        {
            string localApp = Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData);
            string appData = Environment.GetFolderPath(Environment.SpecialFolder.ApplicationData);

            SetStatus("Stopping running Quickshell instances...", 5);
            foreach (string procName in new[] { "qs", "qsw" })
            {
                foreach (var p in Process.GetProcessesByName(procName))
                {
                    try { p.Kill(); p.WaitForExit(3000); } catch { }
                }
            }

            SetStatus("Preparing embedded payload...", 10);
            var asm = Assembly.GetExecutingAssembly();
            using (var stream = asm.GetManifestResourceStream("payload.zip"))
            {
                if (stream == null)
                    throw new Exception("Embedded payload.zip not found.");

                using (var archive = new ZipArchive(stream, ZipArchiveMode.Read))
                {
                    int total = archive.Entries.Count;
                    int done = 0;
                    foreach (var entry in archive.Entries)
                    {
                        if (string.IsNullOrEmpty(entry.Name))
                        {
                            done++;
                            continue;
                        }
                        string destPath = Path.Combine(localApp, entry.FullName.Replace('/', Path.DirectorySeparatorChar));
                        string destDir = Path.GetDirectoryName(destPath);
                        if (!string.IsNullOrEmpty(destDir) && !Directory.Exists(destDir))
                            Directory.CreateDirectory(destDir);

                        entry.ExtractToFile(destPath, true);
                        done++;
                        if (done % 120 == 0 || done == total)
                        {
                            int pct = 10 + (int)(74.0 * done / Math.Max(1, total));
                            SetStatus("Extracting files (" + done + " / " + total + ")...", pct);
                        }
                    }
                }
            }

            if (installFonts)
            {
                SetStatus("Installing bundled fonts...", 88);
                string fontsSrc = Path.Combine(localApp, "quickshell", "ii", "assets", "fonts");
                if (Directory.Exists(fontsSrc))
                {
                    string userFontsDir = Path.Combine(localApp, "Microsoft", "Windows", "Fonts");
                    Directory.CreateDirectory(userFontsDir);
                    using (var key = Registry.CurrentUser.CreateSubKey(@"Software\Microsoft\Windows NT\CurrentVersion\Fonts"))
                    {
                        foreach (string file in Directory.GetFiles(fontsSrc, "*.*", SearchOption.AllDirectories))
                        {
                            string ext = Path.GetExtension(file).ToLowerInvariant();
                            if (ext != ".ttf" && ext != ".otf") continue;
                            try
                            {
                                string dest = Path.Combine(userFontsDir, Path.GetFileName(file));
                                File.Copy(file, dest, true);
                                string regName = Path.GetFileNameWithoutExtension(file) + (ext == ".otf" ? " (OpenType)" : " (TrueType)");
                                key.SetValue(regName, dest, RegistryValueKind.String);
                            }
                            catch { }
                        }
                    }
                }
            }

            string qswPath = Path.Combine(localApp, "ii-windows", "qsw.exe");
            string shellQml = Path.Combine(localApp, "quickshell", "ii", "shell.qml");
            string args = "-p \"" + shellQml + "\"";

            SetStatus("Creating shortcuts...", 94);
            CreateShortcut(Path.Combine(appData, @"Microsoft\Windows\Start Menu\Programs\ii-windows.lnk"), qswPath, args, "ii-p3drovfx for Windows");
            if (addStartup)
                CreateShortcut(Path.Combine(appData, @"Microsoft\Windows\Start Menu\Programs\Startup\ii-windows.lnk"), qswPath, args, "ii-p3drovfx for Windows (Autostart)");
            if (addDesktop)
                CreateShortcut(Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.DesktopDirectory), "ii-windows.lnk"), qswPath, args, "ii-p3drovfx for Windows");
        }

        private void CreateShortcut(string shortcutPath, string targetPath, string arguments, string description)
        {
            Type shellType = Type.GetTypeFromProgID("WScript.Shell");
            if (shellType == null) return;
            object shell = Activator.CreateInstance(shellType);
            object shortcut = shellType.InvokeMember("CreateShortcut", BindingFlags.InvokeMethod, null, shell, new object[] { shortcutPath });
            Type scType = shortcut.GetType();
            scType.InvokeMember("TargetPath", BindingFlags.SetProperty, null, shortcut, new object[] { targetPath });
            scType.InvokeMember("Arguments", BindingFlags.SetProperty, null, shortcut, new object[] { arguments });
            scType.InvokeMember("Description", BindingFlags.SetProperty, null, shortcut, new object[] { description });
            scType.InvokeMember("WorkingDirectory", BindingFlags.SetProperty, null, shortcut, new object[] { Path.GetDirectoryName(targetPath) });
            scType.InvokeMember("Save", BindingFlags.InvokeMethod, null, shortcut, null);
        }

        [STAThread]
        public static void Main()
        {
            Application.EnableVisualStyles();
            Application.SetCompatibleTextRenderingDefault(false);
            Application.Run(new SetupForm());
        }
    }
}

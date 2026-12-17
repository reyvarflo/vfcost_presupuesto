using System;
using System.Diagnostics;
using System.Drawing;
using System.IO;
using System.IO.Compression;
using System.Reflection;
using System.Threading.Tasks;
using System.Windows.Forms;
using Microsoft.Win32;

[assembly: AssemblyTitle("VF COST Pro - Instalador para Windows")]
[assembly: AssemblyDescription("Instalador oficial de VF COST Pro (Sistema de Presupuesto y Control de Obras)")]
[assembly: AssemblyCompany("VARFLO Engineering")]
[assembly: AssemblyProduct("VF COST Pro")]
[assembly: AssemblyCopyright("Copyright © 2026 VARFLO Engineering")]
[assembly: AssemblyVersion("1.0.0.0")]
[assembly: AssemblyFileVersion("1.0.0.0")]

namespace VFCostInstaller
{
    internal static class Program
    {
        [STAThread]
        private static int Main(string[] args)
        {
            string defaultDir = Path.Combine(
                Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData),
                "Programs",
                "VFCOST_Pro"
            );

            bool silent = false;
            foreach (string arg in args)
            {
                if (string.Equals(arg, "/S", StringComparison.OrdinalIgnoreCase) ||
                    string.Equals(arg, "/SILENT", StringComparison.OrdinalIgnoreCase) ||
                    string.Equals(arg, "--silent", StringComparison.OrdinalIgnoreCase))
                {
                    silent = true;
                }
            }

            if (silent)
            {
                try
                {
                    InstallerEngine.Install(defaultDir, true, true, true, null);
                    return 0;
                }
                catch (Exception ex)
                {
                    Console.Error.WriteLine("Error en instalacion silenciosa: " + ex.Message);
                    return 1;
                }
            }

            Application.EnableVisualStyles();
            Application.SetCompatibleTextRenderingDefault(false);
            Application.Run(new InstallerForm(defaultDir));
            return 0;
        }
    }

    internal static class InstallerEngine
    {
        public const string ExeName = "VF_COST_Pro.exe";
        public const string FriendlyExeName = "VF_COST_Pro.exe";
        public const string AppTitle = "VF COST Pro";
        public const string AppVersion = "1.0.0";
        public const string Publisher = "VARFLO Engineering";

        public static void Install(
            string targetDir,
            bool createDesktopShortcut,
            bool createStartMenuShortcut,
            bool registerApp,
            Action<int, string> onProgress)
        {
            Report(onProgress, 5, "Preparando carpeta de destino...");
            if (!Directory.Exists(targetDir))
            {
                Directory.CreateDirectory(targetDir);
            }

            // Cerrar instancia previa si estuviera abierta
            foreach (var proc in Process.GetProcessesByName("vfcost_presupuesto"))
            {
                try { proc.Kill(); proc.WaitForExit(2000); } catch { }
            }
            foreach (var proc in Process.GetProcessesByName("VF_COST_Pro"))
            {
                try { proc.Kill(); proc.WaitForExit(2000); } catch { }
            }

            Assembly asm = Assembly.GetExecutingAssembly();
            string resName = null;
            foreach (string name in asm.GetManifestResourceNames())
            {
                if (name.EndsWith("payload.zip", StringComparison.OrdinalIgnoreCase))
                {
                    resName = name;
                    break;
                }
            }

            if (resName == null)
            {
                throw new InvalidOperationException("No se encontró el paquete embebido (payload.zip) dentro del instalador.");
            }

            using (Stream stream = asm.GetManifestResourceStream(resName))
            using (ZipArchive archive = new ZipArchive(stream, ZipArchiveMode.Read))
            {
                int total = Math.Max(1, archive.Entries.Count);
                int index = 0;

                foreach (ZipArchiveEntry entry in archive.Entries)
                {
                    index++;
                    string relativePath = entry.FullName.Replace('/', Path.DirectorySeparatorChar);
                    string fullPath = Path.Combine(targetDir, relativePath);

                    if (string.IsNullOrEmpty(entry.Name))
                    {
                        Directory.CreateDirectory(fullPath);
                        continue;
                    }

                    string parentDir = Path.GetDirectoryName(fullPath);
                    if (!string.IsNullOrEmpty(parentDir) && !Directory.Exists(parentDir))
                    {
                        Directory.CreateDirectory(parentDir);
                    }

                    int pct = 10 + (int)((index * 70.0) / total);
                    Report(onProgress, pct, "Extrayendo: " + entry.FullName);

                    entry.ExtractToFile(fullPath, true);
                }
            }

            string mainExePath = Path.Combine(targetDir, ExeName);
            string friendlyExePath = Path.Combine(targetDir, FriendlyExeName);
            if (File.Exists(mainExePath))
            {
                try
                {
                    File.Copy(mainExePath, friendlyExePath, true);
                }
                catch { }
            }

            string launchPath = File.Exists(friendlyExePath) ? friendlyExePath : mainExePath;

            // Crear desinstalador por lotes
            string uninstallerPath = Path.Combine(targetDir, "Desinstalar_VFCOST_Pro.cmd");
            File.WriteAllText(uninstallerPath,
                "@echo off\r\n" +
                "title Desinstalar VF COST Pro\r\n" +
                "echo Cerrando VF COST Pro...\r\n" +
                "taskkill /F /IM vfcost_presupuesto.exe >nul 2>&1\r\n" +
                "taskkill /F /IM VF_COST_Pro.exe >nul 2>&1\r\n" +
                "del /F /Q \"%USERPROFILE%\\Desktop\\VF COST Pro.lnk\" >nul 2>&1\r\n" +
                "del /F /Q \"%APPDATA%\\Microsoft\\Windows\\Start Menu\\Programs\\VF COST Pro.lnk\" >nul 2>&1\r\n" +
                "reg delete \"HKCU\\Software\\Microsoft\\Windows\\CurrentVersion\\Uninstall\\VFCOST_Pro\" /f >nul 2>&1\r\n" +
                "echo VF COST Pro ha sido desinstalado.\r\n");

            if (createDesktopShortcut)
            {
                Report(onProgress, 85, "Creando acceso directo en el Escritorio...");
                string desktopDir = Environment.GetFolderPath(Environment.SpecialFolder.DesktopDirectory);
                CreateShortcut(
                    Path.Combine(desktopDir, "VF COST Pro.lnk"),
                    launchPath,
                    targetDir,
                    "VF COST Pro - Sistema de Presupuesto y Control de Obras"
                );
            }

            if (createStartMenuShortcut)
            {
                Report(onProgress, 90, "Creando acceso directo en el Menú Inicio...");
                string startMenuDir = Environment.GetFolderPath(Environment.SpecialFolder.Programs);
                CreateShortcut(
                    Path.Combine(startMenuDir, "VF COST Pro.lnk"),
                    launchPath,
                    targetDir,
                    "VF COST Pro - Sistema de Presupuesto y Control de Obras"
                );
            }

            if (registerApp)
            {
                Report(onProgress, 95, "Registrando aplicación en Windows...");
                try
                {
                    using (RegistryKey key = Registry.CurrentUser.CreateSubKey(
                        @"Software\Microsoft\Windows\CurrentVersion\Uninstall\VFCOST_Pro"))
                    {
                        if (key != null)
                        {
                            key.SetValue("DisplayName", AppTitle + " - Presupuesto y Control de Obras");
                            key.SetValue("DisplayVersion", AppVersion);
                            key.SetValue("Publisher", Publisher);
                            key.SetValue("InstallLocation", targetDir);
                            key.SetValue("DisplayIcon", launchPath);
                            key.SetValue("UninstallString", "\"" + uninstallerPath + "\"");
                            key.SetValue("NoModify", 1, RegistryValueKind.DWord);
                            key.SetValue("NoRepair", 1, RegistryValueKind.DWord);
                        }
                    }
                }
                catch { }
            }

            Report(onProgress, 100, "¡Instalación completada con éxito!");
        }

        private static void Report(Action<int, string> cb, int pct, string msg)
        {
            if (cb != null) cb(pct, msg);
        }

        private static void CreateShortcut(string shortcutPath, string targetPath, string workingDir, string description)
        {
            try
            {
                Type shellType = Type.GetTypeFromProgID("WScript.Shell");
                if (shellType == null) return;
                object shell = Activator.CreateInstance(shellType);
                object shortcut = shellType.InvokeMember("CreateShortcut", BindingFlags.InvokeMethod, null, shell, new object[] { shortcutPath });
                Type scType = shortcut.GetType();
                scType.InvokeMember("TargetPath", BindingFlags.SetProperty, null, shortcut, new object[] { targetPath });
                scType.InvokeMember("WorkingDirectory", BindingFlags.SetProperty, null, shortcut, new object[] { workingDir });
                scType.InvokeMember("Description", BindingFlags.SetProperty, null, shortcut, new object[] { description });
                scType.InvokeMember("IconLocation", BindingFlags.SetProperty, null, shortcut, new object[] { targetPath + ",0" });
                scType.InvokeMember("Save", BindingFlags.InvokeMethod, null, shortcut, null);
            }
            catch { }
        }
    }

    internal sealed class InstallerForm : Form
    {
        private readonly TextBox txtPath;
        private readonly Button btnBrowse;
        private readonly CheckBox chkDesktop;
        private readonly CheckBox chkStartMenu;
        private readonly CheckBox chkRegister;
        private readonly CheckBox chkLaunch;
        private readonly ProgressBar progressBar;
        private readonly Label lblStatus;
        private readonly Button btnInstall;
        private readonly Button btnCancel;
        private bool installedSuccessfully = false;

        public InstallerForm(string defaultPath)
        {
            Text = "Instalador de VF COST Pro v1.0.0 (Windows 64-bit)";
            Size = new Size(600, 460);
            FormBorderStyle = FormBorderStyle.FixedDialog;
            MaximizeBox = false;
            StartPosition = FormStartPosition.CenterScreen;
            BackColor = Color.FromArgb(245, 247, 250);
            Font = new Font("Segoe UI", 9.5F, FontStyle.Regular);

            try
            {
                Icon = Icon.ExtractAssociatedIcon(Application.ExecutablePath);
            }
            catch { }

            // Header Panel
            Panel header = new Panel
            {
                Dock = DockStyle.Top,
                Height = 92,
                BackColor = Color.FromArgb(13, 33, 55)
            };

            Label lblTitle = new Label
            {
                Text = "VF COST Pro — Edición PC Windows",
                ForeColor = Color.FromArgb(212, 175, 55),
                Font = new Font("Segoe UI", 15F, FontStyle.Bold),
                AutoSize = true,
                Location = new Point(22, 18)
            };

            Label lblSub = new Label
            {
                Text = "Sistema Profesional de Presupuestos, APUs, Metrados, Fórmula Polinómica y Valorizaciones",
                ForeColor = Color.White,
                Font = new Font("Segoe UI", 9.2F, FontStyle.Regular),
                AutoSize = true,
                Location = new Point(24, 52)
            };

            header.Controls.Add(lblTitle);
            header.Controls.Add(lblSub);
            Controls.Add(header);

            // Carpeta de instalación
            Label lblDir = new Label
            {
                Text = "Carpeta de instalación en su PC:",
                Font = new Font("Segoe UI", 9.5F, FontStyle.Bold),
                ForeColor = Color.FromArgb(25, 42, 62),
                AutoSize = true,
                Location = new Point(24, 110)
            };
            Controls.Add(lblDir);

            txtPath = new TextBox
            {
                Text = defaultPath,
                Location = new Point(24, 136),
                Size = new Size(430, 27)
            };
            Controls.Add(txtPath);

            btnBrowse = new Button
            {
                Text = "Examinar...",
                Location = new Point(462, 134),
                Size = new Size(98, 28),
                BackColor = Color.White
            };
            btnBrowse.Click += (s, e) =>
            {
                using (FolderBrowserDialog fbd = new FolderBrowserDialog())
                {
                    fbd.SelectedPath = txtPath.Text;
                    fbd.Description = "Seleccione la carpeta donde se instalará VF COST Pro";
                    if (fbd.ShowDialog(this) == DialogResult.OK)
                    {
                        txtPath.Text = Path.Combine(fbd.SelectedPath, "VFCOST_Pro");
                    }
                }
            };
            Controls.Add(btnBrowse);

            // Opciones
            GroupBox grpOpts = new GroupBox
            {
                Text = "Opciones de instalación",
                Font = new Font("Segoe UI", 9.5F, FontStyle.Bold),
                ForeColor = Color.FromArgb(25, 42, 62),
                Location = new Point(24, 178),
                Size = new Size(536, 136)
            };

            chkDesktop = new CheckBox
            {
                Text = "Crear icono de acceso directo en el Escritorio (VF COST Pro)",
                Font = new Font("Segoe UI", 9.2F, FontStyle.Regular),
                Checked = true,
                AutoSize = true,
                Location = new Point(16, 26)
            };
            chkStartMenu = new CheckBox
            {
                Text = "Agregar acceso directo al Menú Inicio de Windows",
                Font = new Font("Segoe UI", 9.2F, FontStyle.Regular),
                Checked = true,
                AutoSize = true,
                Location = new Point(16, 52)
            };
            chkRegister = new CheckBox
            {
                Text = "Registrar en Aplicaciones instaladas de Windows",
                Font = new Font("Segoe UI", 9.2F, FontStyle.Regular),
                Checked = true,
                AutoSize = true,
                Location = new Point(16, 78)
            };
            chkLaunch = new CheckBox
            {
                Text = "Iniciar VF COST Pro inmediatamente al terminar",
                Font = new Font("Segoe UI", 9.2F, FontStyle.Bold),
                Checked = true,
                AutoSize = true,
                Location = new Point(16, 104)
            };

            grpOpts.Controls.Add(chkDesktop);
            grpOpts.Controls.Add(chkStartMenu);
            grpOpts.Controls.Add(chkRegister);
            grpOpts.Controls.Add(chkLaunch);
            Controls.Add(grpOpts);

            // Estado y barra de progreso
            lblStatus = new Label
            {
                Text = "Listo para instalar VF COST Pro en este equipo.",
                AutoSize = false,
                Size = new Size(536, 22),
                Location = new Point(24, 324),
                ForeColor = Color.FromArgb(50, 65, 85)
            };
            Controls.Add(lblStatus);

            progressBar = new ProgressBar
            {
                Location = new Point(24, 348),
                Size = new Size(536, 20),
                Minimum = 0,
                Maximum = 100,
                Value = 0
            };
            Controls.Add(progressBar);

            // Botones inferiores
            btnInstall = new Button
            {
                Text = "Instalar Ahora",
                Font = new Font("Segoe UI", 10F, FontStyle.Bold),
                BackColor = Color.FromArgb(13, 33, 55),
                ForeColor = Color.White,
                FlatStyle = FlatStyle.Flat,
                Location = new Point(312, 380),
                Size = new Size(140, 34)
            };
            btnInstall.Click += OnInstallClick;
            Controls.Add(btnInstall);

            btnCancel = new Button
            {
                Text = "Cancelar",
                Location = new Point(460, 380),
                Size = new Size(100, 34),
                BackColor = Color.White
            };
            btnCancel.Click += (s, e) => Close();
            Controls.Add(btnCancel);
        }

        private async void OnInstallClick(object sender, EventArgs e)
        {
            if (installedSuccessfully)
            {
                LaunchIfChecked(txtPath.Text.Trim());
                Close();
                return;
            }

            string targetDir = txtPath.Text.Trim();
            if (string.IsNullOrEmpty(targetDir))
            {
                MessageBox.Show(this, "Por favor indique una carpeta válida.", "VF COST Pro", MessageBoxButtons.OK, MessageBoxIcon.Warning);
                return;
            }

            btnInstall.Enabled = false;
            btnBrowse.Enabled = false;
            txtPath.Enabled = false;
            chkDesktop.Enabled = false;
            chkStartMenu.Enabled = false;
            chkRegister.Enabled = false;

            bool desktop = chkDesktop.Checked;
            bool startMenu = chkStartMenu.Checked;
            bool register = chkRegister.Checked;

            try
            {
                await Task.Run(() =>
                {
                    InstallerEngine.Install(targetDir, desktop, startMenu, register, (pct, msg) =>
                    {
                        if (IsHandleCreated)
                        {
                            BeginInvoke((Action)(() =>
                            {
                                progressBar.Value = Math.Min(100, Math.Max(0, pct));
                                lblStatus.Text = msg;
                            }));
                        }
                    });
                });

                installedSuccessfully = true;
                btnInstall.Text = "Finalizar";
                btnInstall.BackColor = Color.FromArgb(22, 125, 62);
                btnInstall.Enabled = true;
                btnCancel.Visible = false;

                if (chkLaunch.Checked)
                {
                    LaunchIfChecked(targetDir);
                    Close();
                }
                else
                {
                    MessageBox.Show(
                        this,
                        "VF COST Pro se ha instalado correctamente en:\n" + targetDir,
                        "Instalación Completada",
                        MessageBoxButtons.OK,
                        MessageBoxIcon.Information
                    );
                }
            }
            catch (Exception ex)
            {
                btnInstall.Enabled = true;
                btnBrowse.Enabled = true;
                txtPath.Enabled = true;
                MessageBox.Show(
                    this,
                    "Ocurrió un error durante la instalación:\n" + ex.Message,
                    "Error de instalación",
                    MessageBoxButtons.OK,
                    MessageBoxIcon.Error
                );
            }
        }

        private void LaunchIfChecked(string targetDir)
        {
            if (!chkLaunch.Checked) return;
            try
            {
                string friendly = Path.Combine(targetDir, InstallerEngine.FriendlyExeName);
                string raw = Path.Combine(targetDir, InstallerEngine.ExeName);
                string exeToRun = File.Exists(friendly) ? friendly : raw;
                if (File.Exists(exeToRun))
                {
                    Process.Start(new ProcessStartInfo
                    {
                        FileName = exeToRun,
                        WorkingDirectory = targetDir,
                        UseShellExecute = true
                    });
                }
            }
            catch { }
        }
    }
}

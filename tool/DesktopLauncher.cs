using System;
using System.Diagnostics;
using System.Drawing;
using System.IO;
using System.Net;
using System.Net.Sockets;
using System.Reflection;
using System.Text;
using System.Threading;
using System.Threading.Tasks;
using System.Windows.Forms;

namespace VFCostDesktop
{
    internal static class Program
    {
        private const int DefaultPort = 52480;
        private static HttpListener _listener;
        private static string _appDir;
        private static string _appUrl;
        private static NotifyIcon _trayIcon;
        private static string _logFile;

        [STAThread]
        private static void Main(string[] args)
        {
            Application.EnableVisualStyles();
            Application.SetCompatibleTextRenderingDefault(false);

            string logDir = Path.Combine(
                Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData),
                "VFCOST_Pro"
            );
            if (!Directory.Exists(logDir))
            {
                Directory.CreateDirectory(logDir);
            }
            _logFile = Path.Combine(logDir, "launcher.log");
            Log("=== Iniciando VF COST Pro Launcher ===");

            string baseDir = AppDomain.CurrentDomain.BaseDirectory;
            _appDir = Path.Combine(baseDir, "app");
            if (!Directory.Exists(_appDir) || !File.Exists(Path.Combine(_appDir, "index.html")))
            {
                _appDir = baseDir;
            }

            if (!File.Exists(Path.Combine(_appDir, "index.html")))
            {
                string msg = "No se encontraron los archivos de VF COST Pro (index.html).\n" +
                             "Ubicación buscada: " + _appDir;
                Log("ERROR: " + msg);
                MessageBox.Show(msg, "VF COST Pro - Error", MessageBoxButtons.OK, MessageBoxIcon.Error);
                return;
            }

            // Comprobar si ya hay una instancia activa respondiendo en el puerto
            int activePort = FindRunningOrAvailablePort(DefaultPort);
            _appUrl = "http://localhost:" + activePort + "/";

            if (IsPortResponding(activePort))
            {
                Log("Instancia previa ya detectada en " + _appUrl + ". Abriendo ventana.");
                LaunchEdgeApp(_appUrl);
                return;
            }

            // Iniciar servidor local
            try
            {
                StartHttpServer(activePort);
                Log("Servidor HTTP iniciado en " + _appUrl);
            }
            catch (Exception ex)
            {
                Log("ERROR iniciando servidor HTTP: " + ex);
                MessageBox.Show(
                    "Error al iniciar el servidor local de VF COST Pro:\n" + ex.Message,
                    "VF COST Pro - Error",
                    MessageBoxButtons.OK,
                    MessageBoxIcon.Error
                );
                return;
            }

            // Crear icono en la barra de tareas (Bandeja del sistema)
            SetupTrayIcon();

            // Abrir la ventana de la aplicación
            LaunchEdgeApp(_appUrl);

            // Bucle principal de la aplicación Windows
            Application.Run();
        }

        private static int FindRunningOrAvailablePort(int startPort)
        {
            for (int p = startPort; p < startPort + 20; p++)
            {
                if (IsPortResponding(p)) return p; // Ya está corriendo nuestro servidor
                if (IsPortFree(p)) return p;
            }
            return startPort;
        }

        private static bool IsPortResponding(int port)
        {
            try
            {
                HttpWebRequest req = (HttpWebRequest)WebRequest.Create("http://localhost:" + port + "/__ping");
                req.Timeout = 800;
                using (HttpWebResponse res = (HttpWebResponse)req.GetResponse())
                {
                    return res.StatusCode == HttpStatusCode.OK;
                }
            }
            catch
            {
                return false;
            }
        }

        private static bool IsPortFree(int port)
        {
            try
            {
                TcpListener l = new TcpListener(IPAddress.Loopback, port);
                l.Start();
                l.Stop();
                return true;
            }
            catch
            {
                return false;
            }
        }

        private static void StartHttpServer(int port)
        {
            _listener = new HttpListener();
            _listener.Prefixes.Add("http://localhost:" + port + "/");
            _listener.Prefixes.Add("http://127.0.0.1:" + port + "/");
            _listener.Start();

            Task.Run(() =>
            {
                while (_listener != null && _listener.IsListening)
                {
                    try
                    {
                        HttpListenerContext context = _listener.GetContext();
                        Task.Run(() => HandleRequest(context));
                    }
                    catch
                    {
                        if (_listener == null || !_listener.IsListening) break;
                    }
                }
            });
        }

        private static void HandleRequest(HttpListenerContext ctx)
        {
            try
            {
                string rawUrl = ctx.Request.Url.AbsolutePath.TrimStart('/');
                if (rawUrl == "__ping")
                {
                    byte[] pong = Encoding.UTF8.GetBytes("pong");
                    ctx.Response.ContentType = "text/plain";
                    ctx.Response.StatusCode = 200;
                    ctx.Response.OutputStream.Write(pong, 0, pong.Length);
                    ctx.Response.Close();
                    return;
                }

                if (string.IsNullOrEmpty(rawUrl)) rawUrl = "index.html";

                string filePath = Path.Combine(_appDir, rawUrl.Replace('/', Path.DirectorySeparatorChar));

                if (!File.Exists(filePath))
                {
                    // Soporte para single-page-application (SPA)
                    filePath = Path.Combine(_appDir, "index.html");
                }

                if (!File.Exists(filePath))
                {
                    ctx.Response.StatusCode = 404;
                    ctx.Response.Close();
                    return;
                }

                string ext = Path.GetExtension(filePath).ToLowerInvariant();
                ctx.Response.ContentType = GetMimeType(ext);

                // Evitar cache para HTML y JSON dinámico
                if (ext == ".html" || ext == ".json")
                {
                    ctx.Response.Headers["Cache-Control"] = "no-cache, no-store, must-revalidate";
                }
                else
                {
                    ctx.Response.Headers["Cache-Control"] = "public, max-age=86400";
                }

                ctx.Response.Headers["Access-Control-Allow-Origin"] = "*";

                byte[] buffer = File.ReadAllBytes(filePath);
                ctx.Response.ContentLength64 = buffer.Length;
                ctx.Response.OutputStream.Write(buffer, 0, buffer.Length);
                ctx.Response.OutputStream.Flush();
                ctx.Response.Close();
            }
            catch (Exception ex)
            {
                Log("Error sirviendo recurso: " + ex.Message);
                try { ctx.Response.Abort(); } catch { }
            }
        }

        private static string GetMimeType(string ext)
        {
            switch (ext)
            {
                case ".html": return "text/html; charset=utf-8";
                case ".js":
                case ".mjs": return "application/javascript; charset=utf-8";
                case ".wasm": return "application/wasm";
                case ".css": return "text/css; charset=utf-8";
                case ".json": return "application/json; charset=utf-8";
                case ".png": return "image/png";
                case ".jpg":
                case ".jpeg": return "image/jpeg";
                case ".gif": return "image/gif";
                case ".svg": return "image/svg+xml";
                case ".ico": return "image/x-icon";
                case ".otf": return "font/otf";
                case ".ttf": return "font/ttf";
                case ".woff": return "font/woff";
                case ".woff2": return "font/woff2";
                case ".xml": return "application/xml";
                case ".pdf": return "application/pdf";
                default: return "application/octet-stream";
            }
        }

        private static void LaunchEdgeApp(string url)
        {
            string edge = FindEdgePath();
            string profile = Path.Combine(
                Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData),
                "VFCOST_Pro",
                "EdgeProfile"
            );

            if (!Directory.Exists(profile))
            {
                Directory.CreateDirectory(profile);
            }

            if (!string.IsNullOrEmpty(edge) && File.Exists(edge))
            {
                try
                {
                    ProcessStartInfo psi = new ProcessStartInfo
                    {
                        FileName = edge,
                        Arguments = "--app=" + url + " --window-size=1360,820 --user-data-dir=\"" + profile + "\" --no-first-run",
                        UseShellExecute = false
                    };
                    Process.Start(psi);
                    Log("Ventana de Edge iniciada con URL: " + url);
                    return;
                }
                catch (Exception ex)
                {
                    Log("Fallo al iniciar Edge app: " + ex.Message);
                }
            }

            // Fallback a navegador predeterminado
            try
            {
                Process.Start(url);
                Log("URL abierta en navegador predeterminado: " + url);
            }
            catch (Exception ex)
            {
                Log("Fallo al abrir navegador predeterminado: " + ex.Message);
            }
        }

        private static string FindEdgePath()
        {
            string[] candidates = new string[]
            {
                Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.ProgramFilesX86), @"Microsoft\Edge\Application\msedge.exe"),
                Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.ProgramFiles), @"Microsoft\Edge\Application\msedge.exe"),
                Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData), @"Microsoft\Edge\Application\msedge.exe")
            };

            foreach (string p in candidates)
            {
                if (File.Exists(p)) return p;
            }

            return "msedge.exe";
        }

        private static void SetupTrayIcon()
        {
            _trayIcon = new NotifyIcon
            {
                Text = "VF COST Pro (En ejecución)"
            };

            try
            {
                _trayIcon.Icon = Icon.ExtractAssociatedIcon(Application.ExecutablePath);
            }
            catch
            {
                _trayIcon.Icon = SystemIcons.Application;
            }

            ContextMenu menu = new ContextMenu();
            menu.MenuItems.Add("Abrir VF COST Pro", (s, e) => LaunchEdgeApp(_appUrl));
            menu.MenuItems.Add("-");
            menu.MenuItems.Add("Salir de VF COST Pro", (s, e) =>
            {
                Log("Cerrando aplicacion desde bandeja del sistema.");
                _trayIcon.Visible = false;
                try
                {
                    if (_listener != null && _listener.IsListening)
                    {
                        _listener.Stop();
                        _listener.Close();
                    }
                }
                catch { }
                Application.Exit();
            });

            _trayIcon.ContextMenu = menu;
            _trayIcon.DoubleClick += (s, e) => LaunchEdgeApp(_appUrl);
            _trayIcon.Visible = true;
        }

        private static void Log(string msg)
        {
            try
            {
                string line = "[" + DateTime.Now.ToString("yyyy-MM-dd HH:mm:ss") + "] " + msg + "\r\n";
                if (!string.IsNullOrEmpty(_logFile))
                {
                    File.AppendAllText(_logFile, line);
                }
            }
            catch { }
        }
    }
}

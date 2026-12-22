// Build as a Windows application (/target:winexe) next to sumatra-inverse.lua.
using System;
using System.Diagnostics;
using System.Globalization;
using System.IO;
using System.Runtime.InteropServices;
using System.Text;
using System.Threading;

internal static class SumatraInverse
{
    [DllImport("user32.dll")]
    private static extern IntPtr GetForegroundWindow();

    [DllImport("user32.dll")]
    private static extern bool SetForegroundWindow(IntPtr window);

    [DllImport("user32.dll")]
    private static extern bool IsIconic(IntPtr window);

    [DllImport("user32.dll")]
    private static extern bool ShowWindowAsync(IntPtr window, int command);

    [DllImport("user32.dll", CharSet = CharSet.Unicode)]
    private static extern int GetClassName(IntPtr window, StringBuilder text, int size);

    [DllImport("kernel32.dll")]
    private static extern uint GetCurrentThreadId();

    [DllImport("user32.dll")]
    private static extern uint GetWindowThreadProcessId(IntPtr window, IntPtr processId);

    [DllImport("user32.dll")]
    private static extern bool AttachThreadInput(uint from, uint to, bool attach);

    [DllImport("user32.dll")]
    private static extern bool BringWindowToTop(IntPtr window);

    private static void ActivateFromViewer(IntPtr viewer, IntPtr window)
    {
        // Only borrow the input queue of the PDF window that initiated this
        // jump. Never wait for the helper or sleep while the queues are linked.
        uint self = GetCurrentThreadId();
        uint source = GetWindowThreadProcessId(viewer, IntPtr.Zero);
        if (source == 0 || !AttachThreadInput(self, source, true))
            return;
        try
        {
            if (GetForegroundWindow() == viewer)
                BringWindowToTop(window);
        }
        finally
        {
            AttachThreadInput(self, source, false);
        }
    }

    private static bool FocusEditor(IntPtr viewer, int pid)
    {
        // Sumatra launches this process directly. Request focus here so a mouse
        // release during the jump cannot revoke a grant to a second process.
        using (var terminal = Process.GetProcessById(pid))
        {
            if (!string.Equals(terminal.ProcessName, "wezterm-gui", StringComparison.OrdinalIgnoreCase))
                return false;
            var window = terminal.MainWindowHandle;
            if (window == IntPtr.Zero)
                return false;

            var name = new StringBuilder(64);
            GetClassName(viewer, name, name.Capacity);
            if (name.ToString() != "SUMATRA_PDF_FRAME")
                return GetForegroundWindow() == window;

            // Only retry while the same PDF viewer still has focus. Never
            // interrupt a user who has switched to a different application.
            for (int i = 0; i < 4; i++)
            {
                var current = GetForegroundWindow();
                if (current == window && !IsIconic(window))
                    return true;
                if (current != viewer && current != window)
                    return false;
                if (IsIconic(window))
                    ShowWindowAsync(window, 9); // SW_RESTORE
                else if (i == 1)
                    ActivateFromViewer(viewer, window);
                SetForegroundWindow(window);
                Thread.Sleep(40);
            }
            return GetForegroundWindow() == window && !IsIconic(window);
        }
    }

    private static int Main(string[] args)
    {
        int line;
        if (args.Length != 3 ||
            !int.TryParse(args[2], NumberStyles.None, CultureInfo.InvariantCulture, out line) ||
            line < 1 || !Path.IsPathRooted(args[0]) || !Path.IsPathRooted(args[1]) ||
            !string.Equals(Path.GetFileName(args[0]), "nvim.exe", StringComparison.OrdinalIgnoreCase))
            return 2;

        var script = Path.Combine(AppDomain.CurrentDomain.BaseDirectory, "sumatra-inverse.lua");
        if (!File.Exists(script) || !File.Exists(args[0]) || !File.Exists(args[1]))
            return 3;

        // Pass the two file paths directly to Neovim, without a command shell.
        var start = new ProcessStartInfo {
            FileName = args[0],
            Arguments = string.Format(CultureInfo.InvariantCulture,
                "--headless -n -i NONE -l \"{0}\" \"{1}\" {2}", script, args[1], line),
            UseShellExecute = false,
            RedirectStandardOutput = true,
            CreateNoWindow = true
        };

        try
        {
            var viewer = GetForegroundWindow();
            using (var child = Process.Start(start))
            {
                // The helper reports a terminal only after VimTeX accepts the source.
                var reply = child.StandardOutput.ReadToEnd().Trim();
                child.WaitForExit();
                if (child.ExitCode != 0 || reply.Length == 0)
                    return child.ExitCode;
                int pid;
                if (!int.TryParse(reply, NumberStyles.None, CultureInfo.InvariantCulture, out pid))
                    return 5;
                return FocusEditor(viewer, pid) ? 0 : 6;
            }
        }
        catch (ArgumentException) { return 5; } // Terminal closed during the jump.
        catch (InvalidOperationException) { return 5; }
        catch (System.ComponentModel.Win32Exception)
        {
            return 4;
        }
    }
}

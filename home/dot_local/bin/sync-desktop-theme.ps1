<#
.SYNOPSIS
  Give every virtual desktop the same wallpaper (and so the same accent colour).

.DESCRIPTION
  Windows 11 keeps a wallpaper per virtual desktop, and applying a theme only
  changes the current one. Accent colour is global, but with "automatic accent"
  it is re-picked from each desktop's wallpaper as you switch, so syncing the
  wallpaper fixes both.

  Uses the undocumented IVirtualDesktopManagerInternal COM interface (the same
  call Settings uses for "Set for all desktops"). Interface IDs are the Windows
  11 24H2+ ones; if a future build changes them, -Check fails instead of
  touching anything.

.EXAMPLE
  sync-desktop-theme.ps1                      # copy the current desktop's wallpaper to all desktops
  sync-desktop-theme.ps1 -Theme dark.theme    # apply a .theme file, then sync it to all desktops
  sync-desktop-theme.ps1 -Path D:\wall.png    # set this image on all desktops
  sync-desktop-theme.ps1 -Check               # list desktops and wallpapers, change nothing
  sync-desktop-theme.ps1 -InstallShortcut     # add "Sync Desktop Theme" to the Start menu
#>
[CmdletBinding(DefaultParameterSetName = 'Sync')]
param(
  [Parameter(ParameterSetName = 'Sync')][string]$Path,
  [Parameter(ParameterSetName = 'Sync')][string]$Theme,
  [Parameter(ParameterSetName = 'Check')][switch]$Check,
  [Parameter(ParameterSetName = 'Install')][switch]$InstallShortcut
)
$ErrorActionPreference = 'Stop'

if ($InstallShortcut) {
  $lnk = Join-Path ([Environment]::GetFolderPath('Programs')) 'Sync Desktop Theme.lnk'
  $exe = (Get-Command pwsh -ErrorAction SilentlyContinue).Source
  if (-not $exe) { $exe = (Get-Command powershell).Source }
  $s = (New-Object -ComObject WScript.Shell).CreateShortcut($lnk)
  $s.TargetPath = $exe
  $s.Arguments = "-NoProfile -WindowStyle Hidden -ExecutionPolicy Bypass -File `"$PSCommandPath`""
  $s.IconLocation = "$env:SystemRoot\System32\imageres.dll,-183"
  $s.Description = 'Copy the current wallpaper to every virtual desktop'
  $s.Save()
  "Shortcut created: $lnk"
  return
}

if (-not ('VDesk.Manager' -as [type])) {
  Add-Type -TypeDefinition @'
using System;
using System.Runtime.InteropServices;

namespace VDesk {
  [ComImport, InterfaceType(ComInterfaceType.InterfaceIsIUnknown), Guid("6D5140C1-7436-11CE-8034-00AA006009FA")]
  interface IServiceProvider10 {
    [return: MarshalAs(UnmanagedType.IUnknown)] object QueryService(ref Guid service, ref Guid riid);
  }

  [ComImport, InterfaceType(ComInterfaceType.InterfaceIsIUnknown), Guid("92CA9DCD-5622-4BBA-A805-5E9F541BD8C9")]
  interface IObjectArray {
    void GetCount(out int count);
    void GetAt(int index, ref Guid iid, [MarshalAs(UnmanagedType.Interface)] out object obj);
  }

  // HSTRINGs are passed as IntPtr: .NET (PowerShell 7) cannot marshal UnmanagedType.HString.
  [ComImport, InterfaceType(ComInterfaceType.InterfaceIsIUnknown), Guid("3F07F4BE-B107-441A-AF0F-39D82529072C")]
  interface IVirtualDesktop {
    bool IsViewVisible(IntPtr view);
    Guid GetId();
    IntPtr GetName();
    IntPtr GetWallpaperPath();
    bool IsRemote();
  }

  [ComImport, InterfaceType(ComInterfaceType.InterfaceIsIUnknown), Guid("53F5CA0B-158F-4124-900C-057158060B27")]
  interface IVirtualDesktopManagerInternal {
    int GetCount();
    void MoveViewToDesktop(IntPtr view, IVirtualDesktop desktop);
    bool CanViewMoveDesktops(IntPtr view);
    IVirtualDesktop GetCurrentDesktop();
    void GetDesktops(out IObjectArray desktops);
    [PreserveSig] int GetAdjacentDesktop(IVirtualDesktop from, int direction, out IVirtualDesktop desktop);
    void SwitchDesktop(IVirtualDesktop desktop);
    void SwitchDesktopAndMoveForegroundView(IVirtualDesktop desktop);
    IVirtualDesktop CreateDesktop();
    void MoveDesktop(IVirtualDesktop desktop, int nIndex);
    void RemoveDesktop(IVirtualDesktop desktop, IVirtualDesktop fallback);
    IVirtualDesktop FindDesktop(ref Guid desktopid);
    void GetDesktopSwitchIncludeExcludeViews(IVirtualDesktop desktop, out IObjectArray a, out IObjectArray b);
    void SetDesktopName(IVirtualDesktop desktop, IntPtr name);
    void SetDesktopWallpaper(IVirtualDesktop desktop, IntPtr path);
    void UpdateWallpaperPathForAllDesktops(IntPtr path);
  }

  public class DesktopInfo {
    public int Index; public Guid Id; public string Name; public string Wallpaper; public bool Current;
  }

  public static class Manager {
    [DllImport("combase.dll")] static extern int WindowsCreateString([MarshalAs(UnmanagedType.LPWStr)] string s, int len, out IntPtr h);
    [DllImport("combase.dll")] static extern int WindowsDeleteString(IntPtr h);
    [DllImport("combase.dll")] static extern IntPtr WindowsGetStringRawBuffer(IntPtr h, out uint len);

    static string Take(IntPtr h) {
      if (h == IntPtr.Zero) return "";
      uint len; IntPtr buf = WindowsGetStringRawBuffer(h, out len);
      string s = Marshal.PtrToStringUni(buf, (int)len);
      WindowsDeleteString(h);
      return s;
    }

    static IVirtualDesktopManagerInternal Get() {
      var shell = (IServiceProvider10)Activator.CreateInstance(Type.GetTypeFromCLSID(new Guid("C2F03A33-21F5-47FA-B4BB-156362A2F239")));
      Guid svc = new Guid("C5E0CDCA-7B6E-41B2-9FC4-D93975CC467B");
      Guid iid = typeof(IVirtualDesktopManagerInternal).GUID;
      return (IVirtualDesktopManagerInternal)shell.QueryService(ref svc, ref iid);
    }

    public static DesktopInfo[] List() {
      var m = Get();
      Guid current = m.GetCurrentDesktop().GetId();
      IObjectArray arr; m.GetDesktops(out arr);
      int n; arr.GetCount(out n);
      if (n != m.GetCount()) throw new InvalidOperationException("Desktop counts disagree: interface layout changed?");
      var result = new DesktopInfo[n];
      Guid iid = typeof(IVirtualDesktop).GUID;
      for (int i = 0; i < n; i++) {
        object o; arr.GetAt(i, ref iid, out o);
        var d = (IVirtualDesktop)o;
        Guid id = d.GetId();
        // FindDesktop round-trip checks that the vtable slots line up before anything is written.
        if (m.FindDesktop(ref id).GetId() != id) throw new InvalidOperationException("FindDesktop mismatch: interface layout changed?");
        result[i] = new DesktopInfo { Index = i + 1, Id = id, Name = Take(d.GetName()), Wallpaper = Take(d.GetWallpaperPath()), Current = id == current };
      }
      return result;
    }

    public static string CurrentWallpaper() { return Take(Get().GetCurrentDesktop().GetWallpaperPath()); }

    public static void SetAll(string path) {
      var m = Get();
      IntPtr h; Marshal.ThrowExceptionForHR(WindowsCreateString(path, path.Length, out h));
      try { m.UpdateWallpaperPathForAllDesktops(h); } finally { WindowsDeleteString(h); }
    }
  }
}
'@
}

function Show-Desktops {
  [VDesk.Manager]::List() | Format-Table Index, Current, Name, Wallpaper -AutoSize | Out-String -Width 300
}

if ($Check) { Show-Desktops; return }

# Check the interface before writing anything.
$null = [VDesk.Manager]::List()

if ($Theme) {
  $Theme = (Resolve-Path $Theme).Path
  $before = [VDesk.Manager]::CurrentWallpaper()
  Start-Process $Theme
  # Wait for the theme to land on the current desktop.
  $deadline = (Get-Date).AddSeconds(15)
  while ((Get-Date) -lt $deadline -and [VDesk.Manager]::CurrentWallpaper() -eq $before) { Start-Sleep -Milliseconds 300 }
  Start-Sleep -Milliseconds 500
  Get-Process SystemSettings -ErrorAction SilentlyContinue | Stop-Process -ErrorAction SilentlyContinue
}

if (-not $Path) { $Path = [VDesk.Manager]::CurrentWallpaper() }
if (-not $Path) { throw 'The current desktop has no wallpaper path (solid colour or slideshow?). Pass -Path.' }
$Path = (Resolve-Path -LiteralPath $Path).Path

[VDesk.Manager]::SetAll($Path)
"All desktops now use: $Path"

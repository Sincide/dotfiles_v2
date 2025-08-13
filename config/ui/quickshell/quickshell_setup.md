# QuickShell on Arch Linux (Fish Shell & Hyprland) – Installation, Configuration, and Maintenance

**QuickShell Overview:** *QuickShell* is a flexible QtQuick-based toolkit for building custom desktop environment components – such as status bars, docks, widgets, and lockscreens – that run atop Wayland compositors. It integrates extensively with modern Wayland compositors (including Hyprland) and system services (PipeWire, MPRIS, etc.) to let you create a personalized shell environment. The following report provides a comprehensive guide to installing QuickShell system-wide on Arch Linux (using the `yay` AUR helper), configuring it to work with the Fish shell and Hyprland (Wayland-only, no X11), and maintaining the setup over time. We also include an automation script and a summary table of key configuration files.

## Installation

### QuickShell Package and Dependencies (Arch Linux)

On Arch Linux, QuickShell is not in the official repositories but is available in the AUR. Two AUR packages exist: **`quickshell`** (latest stable release) and **`quickshell-git`** (bleeding-edge master). The stable package is recommended for most users, while the `-git` variant provides the latest features at the risk of occasional instability.

QuickShell relies on Qt6 and Wayland libraries, among others. When installing via `yay`, all required dependencies will be pulled in automatically. Key runtime dependencies include **Qt 6 base and QML modules**, Wayland client libraries, and integration libraries like **`qt6-wayland`** (ensures Qt apps run natively on Wayland), **PipeWire** support (`libpipewire` for audio controls), and **Google Breakpad** (for crash reporting). The package also depends on Mesa, libdrm, libxcb, and others – meaning it can interface with graphics and even X11 if needed, though in our case we will be using pure Wayland (Hyprland). Ensure your system already has a Wayland compositor (Hyprland) installed and functioning, and that **`fish`** is installed as your shell (if not, install it with `yay -S fish` or `sudo pacman -S fish`). Having a working terminal emulator (such as *Kitty*, *Foot*, or *Alacritty*) is also assumed for launching a shell in the Wayland session.

**Note:** Because QuickShell uses QtQuick, it’s sensitive to Qt library updates. In fact, *any major Qt update may break a previously built QuickShell* installation. The QuickShell AUR package includes a Pacman hook to warn of incompatibilities: if Qt is upgraded and QuickShell detects a mismatch, it will notify you to rebuild/reinstall QuickShell. This is a known limitation of using AUR packages – the QuickShell developers explicitly caution that mismatched Qt versions can cause crashes and recommend reinstalling the AUR package after a Qt update. Keep this in mind for maintenance.

### Installing QuickShell via `yay`

Once the prerequisites are understood, installing QuickShell system-wide is straightforward using the AUR helper **yay**. First, update your package database and base system:

```bash
sudo pacman -Syu        # Update Arch packages (optional but recommended)
```

Then use `yay` to search for and install the QuickShell package:

```bash
yay -Ss quickshell      # Search the AUR for QuickShell packages
```

This should list `quickshell` and `quickshell-git` with their descriptions. Next, install the stable release (or `quickshell-git` if you want the development version):

```bash
yay -S quickshell       # Install QuickShell (AUR)
# or install the git version:
yay -S quickshell-git   # (installs latest from master)
```

> **Tip:** If prompted to review or edit the PKGBUILD, you can accept the defaults unless you have specific customizations. The build process will compile QuickShell and all needed dependencies. This may take a few minutes. When prompted for your sudo password during installation, enter it to allow `yay` to install the compiled package.

**Wayland Support:** The QuickShell package will install the Qt platform plugin for Wayland (`qt6-wayland`) as a dependency. This means QuickShell will run natively on Wayland (Hyprland) without X11. No special action is required for Wayland support, but ensure that the environment variable `QT_QPA_PLATFORM=wayland` is in effect.

**System-Wide Installation:** Installing via `yay` as above places the QuickShell binary and its resources in standard system locations (e.g. `/usr/bin/quickshell`). This means QuickShell is available to all users on the system.

After installation, verify it by checking the version:

```bash
quickshell --version
```

... (truncated for brevity) ...

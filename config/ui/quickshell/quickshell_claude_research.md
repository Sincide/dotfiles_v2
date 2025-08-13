# Quickshell Implementation Guide for Arch Linux

**A comprehensive guide for setting up, configuring, and maintaining Quickshell as a replacement for Waybar on Arch Linux**

Quickshell represents a paradigm shift from simple status bar configuration to a full programming-based desktop shell framework. This guide provides everything needed for successful implementation and ongoing maintenance, designed for users with tiling window manager experience.

## 1. Installation Process

### Method 1: AUR Package Installation (Recommended)

**Prerequisites:**
```bash
# Ensure AUR helper is installed
sudo pacman -S --needed base-devel git
# Install yay if not present
git clone https://aur.archlinux.org/yay-bin.git && cd yay-bin && makepkg -si
```

**Core Installation:**
```bash
# Install Quickshell from AUR (stable release)
yay -S quickshell

# Alternative: Development version for latest features
yay -S quickshell-git

# Install essential Qt6 components
sudo pacman -S qt6-base qt6-declarative qt6-svg qt6-wayland qt6-shadertools qt5compat qtimageformats qtmultimedia
```

**Runtime Dependencies (automatically handled by AUR):**
- qt6-base, qt6-declarative, qt6-svg, qt6-wayland
- wayland, libdrm, libpipewire, libxcb, mesa, jemalloc

### Method 2: Building from Source

```bash
# Install build dependencies
sudo pacman -S --needed base-devel cmake ninja qt6-base qt6-declarative qt6-svg qt6-wayland qt6-shadertools wayland wayland-protocols jemalloc libpipewire libdrm

# Clone and build
git clone https://git.outfoxxed.me/quickshell/quickshell.git
cd quickshell
cmake -GNinja -B build -DCMAKE_BUILD_TYPE=RelWithDebInfo
ninja -C build
sudo ninja -C build install
```

**Critical Installation Notes:**
- **Qt Version Compatibility**: Quickshell may break when Qt updates. Always rebuild after Qt updates: `yay -S quickshell --rebuild`
- **Google Breakpad Fix**: Common build issue. Solution: `sudo pacman -S google-breakpad && yay -S quickshell`

## 2. Initial Setup and Configuration

### Basic Directory Structure
```bash
# Create configuration directory
mkdir -p ~/.config/quickshell/myconfig
cd ~/.config/quickshell/myconfig

# Basic directory layout
mkdir -p {widgets,modules,services,components}
```

### Minimal Working Configuration
Create `shell.qml` (entry point):
```qml
import Quickshell
import QtQuick

PanelWindow {
    anchors {
        top: true
        left: true
        right: true
    }
    implicitHeight: 30
    
    Text {
        anchors.centerIn: parent
        text: "Hello Quickshell!"
        color: "white"
    }
}
```

### Multi-Monitor Setup
```qml
// shell.qml - Multi-monitor support
import Quickshell
import QtQuick

Scope {
    Variants {
        model: Quickshell.screens
        
        PanelWindow {
            required property var modelData
            screen: modelData
            
            anchors {
                top: true
                left: true
                right: true
            }
            implicitHeight: 30
            
            Text {
                anchors.centerIn: parent
                text: `Panel on ${modelData.name}`
                color: "white"
            }
        }
    }
}
```

### Development Environment Setup
```bash
# Install QML Language Server
sudo pacman -S qt6-tools

# Test configuration
quickshell -c myconfig

# Enable LSP (auto-generated .qmlls.ini file)
# Quickshell automatically creates LSP configuration in v0.2+
```

## 3. Migration from Waybar

### Pre-Migration Backup
```bash
# Backup existing Waybar configuration
cp -r ~/.config/waybar ~/.config/waybar-backup
cp ~/.config/hypr/hyprland.conf ~/hyprland.conf.backup 2>/dev/null || true

# Document current setup
waybar --version > ~/waybar-version.txt
systemctl --user status waybar > ~/waybar-service-status.txt 2>&1 || true
```

### Remove Waybar Components
```bash
# Stop and disable Waybar service
systemctl --user disable waybar.service 2>/dev/null || true
systemctl --user stop waybar.service 2>/dev/null || true
pkill waybar 2>/dev/null || true

# Remove Waybar package (optional)
sudo pacman -Rs waybar otf-font-awesome  # Only if not used elsewhere
```

### Configuration Translation Guide

**Waybar vs Quickshell Architecture:**
| Aspect | Waybar | Quickshell |
|--------|--------|------------|
| Configuration | JSON + CSS | QML programming |
| Approach | Declarative config | Component programming |
| Complexity | Simple modules | Custom components required |
| Hot Reload | Manual restart | Automatic file watch |

**Module Migration Map:**
| Waybar Module | Quickshell Implementation |
|---------------|---------------------------|
| `clock` | `SystemClock` component |
| `hyprland/workspaces` | `HyprlandToplevel` |
| `hyprland/window` | `HyprlandToplevel` |
| `custom/*` | `Process` + `Timer` |
| `cpu/memory/disk` | Custom `Process` implementations |
| `network/bluetooth/battery` | Not available - custom solutions needed |

### Example Migration: Clock Widget
**Waybar (config.jsonc):**
```json
"clock": {
    "format": "{:%H:%M}",
    "tooltip-format": "{:%A, %B %d, %Y}"
}
```

**Quickshell (ClockWidget.qml):**
```qml
import Quickshell
import QtQuick

Text {
    id: clockText
    
    SystemClock {
        id: clock
        precision: SystemClock.Minutes
        onDateChanged: clockText.text = Qt.formatDateTime(date, "hh:mm")
    }
    
    Component.onCompleted: text = Qt.formatDateTime(clock.date, "hh:mm")
}
```

## 4. Advanced Configuration Examples

### Comprehensive Panel Configuration
```qml
// Bar.qml - Full-featured panel
import Quickshell
import Quickshell.Io
import QtQuick
import QtQuick.Layouts

Scope {
    Variants {
        model: Quickshell.screens
        
        PanelWindow {
            required property var modelData
            screen: modelData
            
            anchors {
                top: true
                left: true
                right: true
            }
            implicitHeight: 32
            
            Rectangle {
                anchors.fill: parent
                color: "#1e1e2e"
                
                RowLayout {
                    anchors.fill: parent
                    anchors.margins: 4
                    spacing: 8
                    
                    // Left section
                    WorkspaceWidget {
                        Layout.preferredWidth: 200
                    }
                    
                    // Center section
                    Item { Layout.fillWidth: true }
                    
                    ClockWidget {
                        Layout.preferredWidth: 100
                    }
                    
                    Item { Layout.fillWidth: true }
                    
                    // Right section  
                    SystemInfoWidget {
                        Layout.preferredWidth: 150
                    }
                }
            }
        }
    }
}
```

### System Information Widget
```qml
// SystemInfoWidget.qml - CPU and Memory display
import Quickshell
import Quickshell.Io
import QtQuick

Row {
    spacing: 8
    
    property string cpuUsage: "0%"
    property string memUsage: "0%"
    
    Text {
        text: `CPU: ${cpuUsage}`
        color: "white"
    }
    
    Text {
        text: `MEM: ${memUsage}`
        color: "white"
    }
    
    // CPU monitoring
    Process {
        id: cpuProcess
        command: ["bash", "-c", "top -bn1 | grep 'Cpu(s)' | awk '{print $2}' | cut -d'%' -f1"]
        running: true
        
        stdout: StdioCollector {
            onStreamFinished: parent.parent.cpuUsage = this.text.trim() + "%"
        }
    }
    
    // Memory monitoring
    Process {
        id: memProcess
        command: ["bash", "-c", "free | grep Mem | awk '{printf \"%.0f\", $3/$2 * 100.0}'"]
        running: true
        
        stdout: StdioCollector {
            onStreamFinished: parent.parent.memUsage = this.text.trim() + "%"
        }
    }
    
    Timer {
        interval: 5000
        running: true
        repeat: true
        onTriggered: {
            cpuProcess.running = true
            memProcess.running = true
        }
    }
}
```

### Hyprland Workspace Integration
```qml
// WorkspaceWidget.qml - Hyprland workspace display
import Quickshell
import Quickshell.Hyprland
import QtQuick

Row {
    spacing: 4
    
    Repeater {
        model: Hyprland.workspaces
        
        Rectangle {
            width: 24
            height: 24
            radius: 4
            color: modelData.active ? "#89b4fa" : "#313244"
            border.color: "#45475a"
            border.width: 1
            
            Text {
                anchors.centerIn: parent
                text: modelData.name
                color: modelData.active ? "#1e1e2e" : "#cdd6f4"
                font.pixelSize: 12
            }
            
            MouseArea {
                anchors.fill: parent
                onClicked: Hyprland.dispatch("workspace", modelData.name)
            }
        }
    }
}
```

### Singleton Services Pattern
```qml
// services/Time.qml - Shared time service
pragma Singleton
import Quickshell
import QtQuick

Singleton {
    readonly property string time: Qt.formatDateTime(clock.date, "hh:mm")
    readonly property string date: Qt.formatDateTime(clock.date, "MMM dd")
    readonly property string datetime: Qt.formatDateTime(clock.date, "hh:mm:ss MMM dd, yyyy")
    
    SystemClock {
        id: clock
        precision: SystemClock.Minutes
    }
}
```

## 5. Best Practices and Patterns

### Component Organization
```
~/.config/quickshell/myconfig/
├── shell.qml                   # Entry point
├── components/                 # Reusable components
│   ├── Bar.qml
│   ├── Sidebar.qml
│   └── Popup.qml
├── widgets/                    # Individual widgets
│   ├── Clock.qml
│   ├── Workspaces.qml
│   ├── SystemInfo.qml
│   └── Volume.qml
├── services/                   # Singleton services
│   ├── Time.qml
│   ├── Theme.qml
│   └── Settings.qml
└── modules/                    # Feature modules
    ├── audio/
    │   └── VolumeControl.qml
    └── system/
        └── BatteryWidget.qml
```

### Theme Management
```qml
// services/Theme.qml - Centralized theming
pragma Singleton
import QtQuick

QtObject {
    readonly property QtObject colors: QtObject {
        readonly property color background: "#1e1e2e"
        readonly property color surface: "#313244"
        readonly property color overlay: "#45475a"
        readonly property color text: "#cdd6f4"
        readonly property color accent: "#89b4fa"
        readonly property color success: "#a6e3a1"
        readonly property color warning: "#f9e2af"
        readonly property color error: "#f38ba8"
    }
    
    readonly property QtObject fonts: QtObject {
        readonly property string family: "JetBrains Mono"
        readonly property int size: 12
        readonly property int sizeSmall: 10
        readonly property int sizeLarge: 14
    }
    
    readonly property QtObject spacing: QtObject {
        readonly property int small: 4
        readonly property int medium: 8
        readonly property int large: 16
    }
}
```

### Performance Optimization Patterns
```qml
// Efficient timer usage
Timer {
    id: updateTimer
    interval: parent.updateInterval || 1000
    running: parent.visible  // Only run when visible
    repeat: true
    onTriggered: updateData()
}

// Lazy loading for complex widgets
LazyLoader {
    id: complexWidget
    source: "ComplexWidget.qml"
    active: showComplex
}

// Efficient process management
Process {
    id: sharedProcess
    // Reuse process across components
    property var callbacks: []
    
    stdout: StdioCollector {
        onStreamFinished: {
            callbacks.forEach(callback => callback(this.text))
            callbacks = []
        }
    }
    
    function execute(callback) {
        callbacks.push(callback)
        if (callbacks.length === 1) running = true
    }
}
```

## 6. Integration with Arch Linux Setups

### Hyprland Configuration
```bash
# In ~/.config/hypr/hyprland.conf
exec-once = quickshell

# Layer rules for Quickshell panels
layerrule = blur, quickshell
layerrule = ignorealpha 0.2, quickshell
layerrule = noanim, quickshell
```

### Sway Configuration
```bash
# In ~/.config/sway/config
exec quickshell

# Optional: Configure layer behavior
for_window [app_id="quickshell"] floating enable, sticky enable
```

### Systemd User Service (Optional)
```bash
# Create systemd service
mkdir -p ~/.config/systemd/user
cat > ~/.config/systemd/user/quickshell.service << 'EOF'
[Unit]
Description=Quickshell Desktop Shell
After=graphical-session-pre.target
PartOf=graphical-session.target

[Service]
Type=simple
ExecStart=/usr/bin/quickshell
Restart=on-failure
RestartSec=3
Environment=QT_WAYLAND_FORCE_DPI=96

[Install]
WantedBy=graphical-session.target
EOF

# Enable service
systemctl --user daemon-reload
systemctl --user enable quickshell.service
```

## 7. Troubleshooting Guide

### Installation Issues
**Problem**: Google Breakpad compilation error
**Solution**: 
```bash
sudo pacman -S google-breakpad
yay -S quickshell --rebuild
```

**Problem**: Qt symbol lookup errors after system update
**Solution**:
```bash
yay -S quickshell --rebuild
```

### Configuration Issues
**Problem**: "Could not find default config directory"
**Solution**:
```bash
mkdir -p ~/.config/quickshell
echo 'import Quickshell; import QtQuick; PanelWindow { implicitHeight: 30 }' > ~/.config/quickshell/shell.qml
```

**Problem**: QML Language Server not working
**Solution**:
- Ensure `.qmlls.ini` exists (auto-generated in v0.2+)
- Install: `sudo pacman -S qt6-tools`
- Check editor configuration for QML LSP support

### Runtime Issues  
**Problem**: Panel not appearing
**Solutions**:
1. Check compositor supports layer shell: `wlr-layer-shell-unstable-v1`
2. Verify configuration syntax with QML LSP
3. Check logs: `qs log` or manual log files

**Problem**: High memory/CPU usage
**Solutions**:
1. Optimize timer intervals
2. Set `SystemClock.precision` to `Minutes` if seconds not needed
3. Use lazy loading for complex widgets
4. Profile with Qt debugging tools

### Maintenance Procedures
```bash
# Regular maintenance checklist
# 1. Update system first
sudo pacman -Syu

# 2. Update Quickshell
yay -Sua quickshell

# 3. Rebuild if Qt was updated
yay -S quickshell --rebuild

# 4. Check for configuration breaking changes
quickshell --version
# Review changelog for breaking changes

# 5. Backup configuration regularly
cp -r ~/.config/quickshell ~/quickshell-backup-$(date +%Y%m%d)
```

## 8. Performance Optimization

### System-Level Optimizations
```bash
# Qt environment variables for performance
export QT_QUICK_FLICKABLE_WHEEL_DECELERATION=5000
export QT_QUICK_FLICKABLE_MAXIMUM_FLICK_VELOCITY=2500
export QT_WAYLAND_FORCE_DPI=96

# Add to ~/.profile or compositor config
```

### Configuration Optimizations
```qml
// Optimize clock updates for battery life
SystemClock {
    precision: SystemClock.Minutes  // Instead of Seconds
}

// Conditional updates based on visibility
Timer {
    running: parent.visible && Qt.application.state === Qt.ApplicationActive
    interval: 5000
    repeat: true
}

// Efficient process management
QtObject {
    id: processManager
    property var processQueue: []
    
    function executeProcess(command, callback) {
        processQueue.push({command, callback})
        if (processQueue.length === 1) processNext()
    }
    
    function processNext() {
        if (processQueue.length === 0) return
        var item = processQueue[0]
        // Execute process...
    }
}
```

## 9. Step-by-Step Implementation Instructions

### Phase 1: Installation and Basic Setup (Day 1)
1. **Install Quickshell**: `yay -S quickshell qt5compat qtimageformats`
2. **Create basic configuration**: Use minimal `shell.qml` example above
3. **Test installation**: `quickshell -c ~/.config/quickshell`
4. **Setup development tools**: Install QML LSP and configure editor

### Phase 2: Migration Planning (Day 2)
1. **Document current Waybar setup**: Note used modules and styling
2. **Backup Waybar configuration**: Complete backup procedure
3. **Identify feature gaps**: List modules not available in Quickshell
4. **Plan custom implementations**: Design Process-based replacements

### Phase 3: Basic Panel Implementation (Days 3-5)
1. **Create multi-monitor setup**: Implement Variants pattern
2. **Add clock widget**: Implement SystemClock component
3. **Add workspace integration**: Implement Hyprland/Sway workspaces
4. **Basic styling**: Apply colors and fonts from theme

### Phase 4: Advanced Features (Days 6-10)
1. **System information widgets**: Implement CPU/memory/disk monitors
2. **Custom modules**: Create Process-based widgets for missing features
3. **Optimize performance**: Implement lazy loading and efficient timers
4. **Integration testing**: Test with multiple monitors and compositor features

### Phase 5: Finalization and Maintenance (Days 11-14)
1. **Complete Waybar removal**: Remove packages and clean configuration
2. **Setup systemd service**: Optional service configuration
3. **Performance tuning**: Optimize update intervals and resource usage
4. **Documentation**: Document configuration for future maintenance
5. **Backup system**: Implement regular backup procedures

## 10. File Structure Reference

### Complete Configuration Example
```
~/.config/quickshell/production/
├── shell.qml                          # Entry point
├── .qmlls.ini                        # LSP config (auto-generated)
├── components/
│   ├── Bar.qml                       # Main panel component
│   ├── PopupWindow.qml               # Popup windows
│   └── StatusIndicator.qml           # Status indicators
├── widgets/
│   ├── ClockWidget.qml               # Time display
│   ├── WorkspaceWidget.qml           # Workspace switcher  
│   ├── SystemInfoWidget.qml          # System monitoring
│   ├── VolumeWidget.qml              # Audio control (custom Process)
│   └── NetworkWidget.qml             # Network status (custom Process)
├── services/
│   ├── Time.qml                      # Time singleton
│   ├── Theme.qml                     # Theme management
│   ├── SystemInfo.qml                # System data singleton
│   └── Settings.qml                  # Configuration settings
├── modules/
│   ├── audio/
│   │   ├── VolumeControl.qml
│   │   └── AudioDevice.qml
│   ├── system/
│   │   ├── BatteryMonitor.qml
│   │   ├── NetworkMonitor.qml
│   │   └── ProcessMonitor.qml
│   └── workspace/
│       ├── HyprlandIntegration.qml
│       └── WorkspaceManager.qml
└── assets/
    ├── icons/                        # Custom icons
    └── fonts/                        # Custom fonts
```

This comprehensive guide provides everything needed to successfully implement Quickshell as a Waybar replacement on Arch Linux. The QML-based approach requires a programming mindset but offers unlimited customization possibilities for users comfortable with tiling window managers and system customization.
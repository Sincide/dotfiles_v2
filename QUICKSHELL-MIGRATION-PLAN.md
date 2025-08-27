# Quickshell Migration Planning Document
*Evil Space Dotfiles - Comprehensive Desktop Shell Migration Strategy*

## Executive Summary

This document outlines a complete migration strategy from the current fragmented desktop shell setup (Waybar + Dunst + Rofi + various scripts) to a unified **Quickshell-based system**. Quickshell offers superior integration, modern Wayland-native architecture, and the ability to consolidate multiple desktop shell components into a cohesive, themeable, and highly customizable solution.

---

## Current System Analysis

### **Current Architecture Limitations**
```
Waybar (GTK) + Dunst (Independent) + Rofi (X11/Wayland) + Custom Scripts
├── Different theming systems (GTK vs custom)
├── Limited inter-component communication
├── Multiple configuration formats
├── Performance overhead from separate processes
├── Inconsistent behavior across components
└── Limited modern Wayland integration
```

### **Current Component Mapping**
| Component | Current Tool | Functionality | Limitations |
|-----------|-------------|---------------|-------------|
| Status Bars | Waybar | Top/Bottom bars, system info | Limited customization, GTK dependency |
| Notifications | Dunst | Notification daemon | Separate theming, basic UI |
| App Launcher | Rofi | Application launching, menus | Recently added Wayland support |
| Brightness Control | Custom Script + Rofi | Monitor brightness | Fragmented implementation |
| Audio Control | Custom Script + Rofi | Audio device switching | Limited UI flexibility |
| Power Menu | Custom Script + Rofi | System power options | Basic styling |
| System Tray | Waybar | System tray apps | Limited control |
| Control Center | None | System quick settings | Missing functionality |
| Lock Screen | Hyprlock | Screen locking | Separate component |

---

## Quickshell Architecture Overview

### **Technical Foundation**
- **Language**: QtQuick/QML for UI, C++ backend
- **Platform**: Native Wayland with X11 fallback
- **Architecture**: Modular component system
- **Configuration**: Single QML-based configuration
- **Performance**: Single process with hot-reload
- **Theming**: Unified Material Design 3 integration

### **Available Modules Analysis**

#### **Core Desktop Shell Modules**
| Module | Capability | Replaces |
|--------|------------|----------|
| `Quickshell.Services.SystemTray` | Complete system tray implementation | Waybar tray |
| `Quickshell.Services.Notifications` | Full notification daemon | Dunst |
| `Quickshell.Services.UPower` | Power/battery management | Waybar battery |
| `Quickshell.Services.Mpris` | Media player controls | Waybar MPRIS |
| `Quickshell.Hyprland` | Hyprland workspace/window management | Waybar Hyprland |
| `Quickshell.Wayland` | Native Wayland protocols | N/A (new capability) |
| `Quickshell.Widgets` | Custom UI components | Custom scripts |
| `Quickshell.DBusMenu` | Context menu system | Rofi menus |

#### **Audio & Media**
| Module | Capability | Enhancement |
|--------|------------|-------------|
| `Quickshell.Services.Pipewire` | Direct PipeWire integration | Native audio control vs scripts |
| `Quickshell.Services.Mpris` | Media player status/control | Rich media widgets vs basic text |

#### **System Integration**
| Module | Capability | New Functionality |
|--------|------------|-------------------|
| `Quickshell.Services.Greetd` | Login manager integration | Lock screen improvements |
| `Quickshell.Services.Pam` | Authentication services | Secure system actions |

---

## Migration Strategy

### **Phase 1: Foundation & Status Bars**
**Timeline: Week 1-2**

#### **1.1 Core Infrastructure**
- Install quickshell from AUR
- Create base QML configuration structure
- Implement hot-reload development environment
- Set up Material Design 3 theming integration

#### **1.2 Status Bar Migration**
**Current**: Dual Waybar setup (top control bar + bottom GPU monitoring)

**Target Architecture**:
```qml
import Quickshell
import Quickshell.Hyprland
import Quickshell.Services.SystemTray
import Quickshell.Services.Mpris
import QtQuick

// Top Bar Implementation
Scope {
  Variants {
    model: Quickshell.screens
    
    PanelWindow {
      id: topPanel
      required property var modelData
      screen: modelData
      
      anchors {
        top: true
        left: true
        right: true
      }
      
      implicitHeight: 32
      
      Row {
        anchors.fill: parent
        spacing: 4
        
        // Left section
        Item {
          width: parent.width * 0.3
          height: parent.height
          
          Row {
            anchors.left: parent.left
            anchors.verticalCenter: parent.verticalCenter
            spacing: 8
            
            // Evil Space Launcher
            Rectangle {
              width: 28; height: 28
              color: Material.primaryContainer
              border.color: Material.primary
              
              Text {
                anchors.centerIn: parent
                text: "💀"
                font.pointSize: 14
              }
              
              MouseArea {
                anchors.fill: parent
                onClicked: launcherPopup.toggle()
              }
            }
            
            // Hyprland Workspaces
            Row {
              spacing: 4
              Repeater {
                model: Hyprland.workspaces
                delegate: Rectangle {
                  width: 20; height: 20
                  color: modelData.active ? Material.primary : Material.surface
                  border.color: Material.outline
                  
                  Text {
                    anchors.centerIn: parent
                    text: modelData.id
                    color: modelData.active ? Material.onPrimary : Material.onSurface
                  }
                  
                  MouseArea {
                    anchors.fill: parent
                    onClicked: Hyprland.dispatch("workspace", modelData.id)
                  }
                }
              }
            }
          }
        }
        
        // Center section
        Item {
          width: parent.width * 0.4
          height: parent.height
          
          Text {
            anchors.centerIn: parent
            text: Hyprland.focusedWindow ? Hyprland.focusedWindow.title : "🌑 Dark Void"
            elide: Text.ElideRight
            color: Material.onSurface
          }
        }
        
        // Right section
        Item {
          width: parent.width * 0.3
          height: parent.height
          
          Row {
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            spacing: 4
            
            // System Tray
            SystemTrayItem {
              SystemTray.bind: true
            }
            
            // Brightness Control
            BrightnessWidget { }
            
            // Audio Controls  
            AudioWidget { }
            
            // Clock
            Text {
              text: new Date().toLocaleTimeString()
              color: Material.onSurface
            }
          }
        }
      }
    }
  }
}

// Bottom Bar Implementation
Scope {
  Variants {
    model: Quickshell.screens
    
    PanelWindow {
      id: bottomPanel
      required property var modelData
      screen: modelData
      
      anchors {
        bottom: true
        left: true
        right: true
      }
      
      implicitHeight: 32
      
      Row {
        anchors.fill: parent
        spacing: 4
        
        // Claude Monitor
        ClaudeStatusWidget { }
        
        // System Updates
        UpdatesWidget { }
        
        // AMDGPU Monitoring
        AMDGPUWidget { }
        
        // Quick Reference
        QuickReferenceWidget { }
        
        // System Resources
        SystemResourcesWidget { }
      }
    }
  }
}
```

#### **1.3 Advanced Features Not Possible in Waybar**
- **Live Window Previews**: Hover over workspace indicators
- **Rich Tooltips**: Multi-line formatted system information
- **Interactive Widgets**: Sliders, buttons, mini-applications
- **Dynamic Layouts**: Responsive bar components
- **Animation System**: Smooth transitions and visual feedback

### **Phase 2: Notification System**
**Timeline: Week 2-3**

#### **2.1 Notification Daemon Replacement**
**Current**: Dunst with basic theming
**Target**: Comprehensive notification center

```qml
import Quickshell
import Quickshell.Services.Notifications
import QtQuick

// Notification Daemon Implementation
NotificationServer {
  id: notificationServer
  
  // Handle incoming notifications
  onNotification: function(notification) {
    // Create notification popup
    notificationPopup.show(notification)
    
    // Add to history
    notificationHistory.add(notification)
  }
}

// Notification Popup Window
PopupWindow {
  id: notificationPopup
  visible: false
  
  function show(notification) {
    notificationText.text = notification.summary
    notificationBody.text = notification.body
    visible = true
    hideTimer.restart()
  }
  
  Rectangle {
    width: 300
    height: 80
    color: Material.surfaceContainer
    border.color: Material.outline
    
    Column {
      anchors.margins: 8
      anchors.fill: parent
      spacing: 4
      
      Text {
        id: notificationText
        font.bold: true
        color: Material.onSurface
        wrapMode: Text.WordWrap
      }
      
      Text {
        id: notificationBody
        color: Material.onSurfaceVariant
        wrapMode: Text.WordWrap
      }
    }
  }
  
  Timer {
    id: hideTimer
    interval: 5000
    onTriggered: notificationPopup.visible = false
  }
}

// Notification History Panel
PanelWindow {
  id: notificationHistory
  visible: false
  
  anchors {
    top: true
    right: true
  }
  
  width: 350
  implicitHeight: 400
  
  property var notifications: []
  
  function add(notification) {
    notifications.unshift(notification)
    historyModel.sync()
  }
  
  Rectangle {
    anchors.fill: parent
    color: Material.surface
    border.color: Material.outline
    
    Column {
      anchors.fill: parent
      anchors.margins: 8
      spacing: 8
      
      Text {
        text: "🔔 Notification History"
        font.bold: true
        color: Material.onSurface
      }
      
      ScrollView {
        width: parent.width
        height: parent.height - 40
        
        ListView {
          id: historyList
          model: notificationHistory.notifications
          spacing: 4
          
          delegate: Rectangle {
            width: parent.width
            height: 60
            color: Material.surfaceVariant
            border.color: Material.outline
            
            Column {
              anchors.margins: 8
              anchors.fill: parent
              
              Text {
                text: modelData.summary
                font.bold: true
                color: Material.onSurface
              }
              
              Text {
                text: modelData.body
                color: Material.onSurfaceVariant
                elide: Text.ElideRight
              }
            }
          }
        }
      }
    }
  }
}
```

#### **2.2 Notification Panel Integration**
- **Slide-out Panel**: Right-side notification history
- **Quick Actions**: Mark all read, clear history, DND toggle
- **Visual Indicators**: Unread count on status bar
- **Theming Integration**: Material Design 3 notifications

### **Phase 3: Application Launcher & Control Center**
**Timeline: Week 3-4**

#### **3.1 Application Launcher Replacement**
**Current**: Rofi with basic app launching
**Target**: Comprehensive application ecosystem

```qml
import Quickshell
import Quickshell.Io
import QtQuick

// Application Launcher Implementation
FloatingWindow {
  id: appLauncher
  visible: false
  
  width: 600
  height: 400
  
  function toggle() {
    visible = !visible
    if (visible) {
      searchField.focus = true
      searchField.text = ""
    }
  }
  
  Rectangle {
    anchors.fill: parent
    color: Material.surface
    border.color: Material.outline
    border.width: 1
    
    Column {
      anchors.fill: parent
      anchors.margins: 16
      spacing: 12
      
      // Search Field
      Rectangle {
        width: parent.width
        height: 40
        color: Material.surfaceVariant
        border.color: Material.outline
        
        TextInput {
          id: searchField
          anchors.fill: parent
          anchors.margins: 12
          color: Material.onSurface
          font.pointSize: 12
          placeholderText: "🔍 Search applications..."
          
          onTextChanged: appGrid.filterApps(text)
        }
      }
      
      // Application Grid
      GridView {
        id: appGrid
        width: parent.width
        height: parent.height - 60
        cellWidth: 120
        cellHeight: 100
        
        property var allApps: desktopEntries.applications
        property var filteredApps: allApps
        
        function filterApps(searchText) {
          if (searchText === "") {
            filteredApps = allApps
          } else {
            filteredApps = allApps.filter(app => 
              app.name.toLowerCase().includes(searchText.toLowerCase())
            )
          }
          model = filteredApps
        }
        
        model: filteredApps
        
        delegate: Rectangle {
          width: 100
          height: 80
          color: mouseArea.containsMouse ? Material.surfaceVariant : "transparent"
          border.color: Material.outline
          border.width: mouseArea.containsMouse ? 1 : 0
          
          Column {
            anchors.centerIn: parent
            spacing: 4
            
            Rectangle {
              width: 48
              height: 48
              anchors.horizontalCenter: parent.horizontalCenter
              color: Material.primaryContainer
              
              Image {
                anchors.centerIn: parent
                width: 32
                height: 32
                source: modelData.icon || ""
              }
            }
            
            Text {
              anchors.horizontalCenter: parent.horizontalCenter
              text: modelData.name
              color: Material.onSurface
              font.pointSize: 9
              elide: Text.ElideRight
              maximumLineCount: 2
              wrapMode: Text.WordWrap
            }
          }
          
          MouseArea {
            id: mouseArea
            anchors.fill: parent
            hoverEnabled: true
            
            onClicked: {
              modelData.launch()
              appLauncher.visible = false
            }
          }
        }
      }
    }
  }
}

// Desktop Entries Provider
DesktopEntries {
  id: desktopEntries
}
```

#### **3.2 Control Center Implementation**
**Current**: No unified control center
**Target**: macOS-style control panel

```qml
ControlCenter {
  panels: [
    QuickToggles {          // System toggles
      wifi: WifiPanel,      // WiFi networks with controls
      bluetooth: BTPanel,   // Bluetooth device management
      audio: AudioMixer,    // Volume controls + device switching
      brightness: BrightnessSlider,
      nightMode: BluelightFilter,
      dnd: DoNotDisturb
    },
    MediaControls {         // Rich media integration
      playerSelection: true,
      albumArt: true,
      progressBar: true,
      volumeControl: true
    },
    SystemMonitoring {      // Real-time system stats
      cpuUsage: CPUGraph,
      memoryUsage: RAMGraph,
      diskUsage: StorageRing,
      networkActivity: NetworkGraph,
      temperatures: ThermalDisplay
    },
    PowerProfiles {         // System power management
      cpuGovernor: true,
      gpuProfile: true,
      fanCurves: true,
      thermalLimits: true
    }
  ]
}
```

### **Phase 4: Advanced Integration Features**
**Timeline: Week 4-5**

#### **4.1 Lock Screen Enhancement**
**Current**: Basic Hyprlock
**Target**: Feature-rich lock interface

```qml
LockScreen {
  authentication: PAM,      // Secure PAM integration
  display: [
    ClockDisplay {          // Animated clock
      timeZones: true,      // Multiple time zones
      alarms: true,         // Active alarm display
      calendar: true        // Calendar events
    },
    SystemStatus {          // System info while locked
      weather: true,        // Current weather
      notifications: true,  // Notification previews
      mediaControls: true,  // Basic media controls
      batteryStatus: true
    },
    WallpaperIntegration {  // Dynamic wallpaper system
      timeBasedThemes: true,
      weatherThemes: true,
      systemThemes: true
    }
  ]
}
```

#### **4.2 Desktop Widgets System**
**Current**: No desktop widgets
**Target**: Modular widget ecosystem

```qml
DesktopWidgets {
  widgets: [
    SystemMonitor {         // Floating system stats
      cpu: true,
      memory: true,
      network: true,
      storage: true
    },
    WeatherWidget {         // Weather information
      forecast: true,
      radar: true,
      alerts: true
    },
    CalendarWidget {        // Calendar with events
      googleCalendar: true,
      tasks: true,
      reminders: true
    },
    MediaWidget {           // Standalone media controls
      visualizer: true,
      lyrics: true,
      playlist: true
    }
  ],
  positioning: "floating",  // Free positioning
  persistence: true,        // Save positions
  transparency: true        // Blend with wallpaper
}
```

### **Phase 5: Custom Evil Space Features**
**Timeline: Week 5-6**

#### **5.1 Evil Space Aesthetic Integration**
```qml
EvilSpaceTheme {
  colorScheme: MaterialDark3,
  customElements: [
    CosmicAnimations {      // Space-themed transitions
      starField: true,
      nebulaEffects: true,
      voidTransitions: true
    },
    EvilSpaceIcons {        // Custom icon set
      skulls: true,
      cosmic: true,
      animated: true
    },
    DarkModeOptimization {  // OLED-friendly
      trueBlack: true,
      minimalBrightness: true,
      batteryOptimized: true
    }
  ]
}
```

#### **5.2 AI Integration Enhancement**
```qml
ClaudeIntegration {
  monitors: [
    TokenUsageDisplay {     // Enhanced Claude monitoring
      realTimeUpdates: true,
      burnRateGraphs: true,
      costTracking: true,
      usageAlerts: true
    },
    AIAssistantPanel {      // Quick AI access
      contextualHelp: true,
      systemDebugging: true,
      codeGeneration: true
    }
  ]
}
```

---

## Implementation Roadmap

### **Development Environment Setup**
```bash
# Install quickshell
yay -S quickshell

# Create development structure
mkdir -p ~/.config/quickshell/{components,themes,scripts}

# Set up hot-reload development
quickshell --config ~/.config/quickshell/shell.qml --reload
```

### **Configuration Architecture**
```
~/.config/quickshell/
├── shell.qml                 # Main configuration entry point
├── components/               # Reusable QML components
│   ├── panels/
│   │   ├── TopPanel.qml
│   │   └── BottomPanel.qml
│   ├── widgets/
│   │   ├── BrightnessControl.qml
│   │   ├── AudioMixer.qml
│   │   └── GPUMonitor.qml
│   ├── launchers/
│   │   ├── AppLauncher.qml
│   │   └── CommandRunner.qml
│   └── notifications/
│       ├── NotificationDaemon.qml
│       └── NotificationHistory.qml
├── themes/                   # Theme definitions
│   ├── EvilSpace.qml
│   └── MaterialDark3.qml
└── scripts/                  # Backend integration scripts
    ├── gpu-monitor.py
    ├── brightness-control.py
    └── system-stats.py
```

---

## Benefits Analysis

### **Immediate Benefits**
1. **Unified Theming**: Single Material Design 3 system across all components
2. **Performance**: Single process vs multiple separate tools
3. **Hot Reload**: Live configuration updates without restarts
4. **Modern Wayland**: Native protocols and better integration
5. **Consistency**: Uniform behavior and appearance

### **Advanced Capabilities**
1. **Rich Interactions**: Complex UI elements not possible in Waybar
2. **Animation System**: Smooth transitions and visual feedback
3. **Live Previews**: Window thumbnails and content previews
4. **Context Awareness**: Intelligent behavior based on system state
5. **Extensibility**: QML allows unlimited customization

### **Evil Space Specific Enhancements**
1. **Cosmic Theme Integration**: Seamless Material Design 3 + Evil Space aesthetics
2. **AI Dashboard**: Advanced Claude monitoring and interaction
3. **GPU Management**: Comprehensive AMD RX 7900 XT controls
4. **System Aesthetics**: OLED-optimized dark themes
5. **Performance Monitoring**: Real-time system visualization

---

## Risk Assessment & Mitigation

### **Technical Risks**
| Risk | Impact | Mitigation |
|------|--------|------------|
| Quickshell Alpha Status | High | Maintain fallback configs, gradual migration |
| Qt Dependency Size | Medium | Accept trade-off for functionality gains |
| Learning Curve | Medium | Extensive documentation, examples available |
| Community Support | Low | Active development, growing community |

### **Migration Risks**
| Risk | Impact | Mitigation |
|------|--------|------------|
| Configuration Loss | High | Backup all current configs |
| Functionality Gap | Medium | Implement missing features in QML |
| Stability Issues | Medium | Phase migration, test thoroughly |
| Performance Regression | Low | Monitor resource usage |

### **Fallback Strategy**
- Maintain current Waybar/Dunst/Rofi configurations as backups
- Implement gradual migration with ability to revert
- Test all functionality in development environment first
- Document migration process for reproducibility

---

## Success Metrics

### **Functionality Parity**
- [ ] All current Waybar modules replicated
- [ ] Notification system fully functional
- [ ] Application launcher feature-complete
- [ ] System controls accessible
- [ ] GPU monitoring maintained

### **Enhanced Capabilities**
- [ ] Control center implemented
- [ ] Rich notifications with history
- [ ] Advanced launcher with categories
- [ ] Lock screen enhancements
- [ ] Desktop widgets functional

### **System Integration**
- [ ] Material Design 3 theming consistent
- [ ] Hot-reload working reliably
- [ ] Performance improvements measurable
- [ ] Wayland integration optimal
- [ ] Evil space aesthetics maintained

---

## Conclusion

Migrating to Quickshell represents a significant architectural upgrade that will:

1. **Consolidate** multiple tools into a unified, themeable system
2. **Enhance** functionality with features impossible in current setup
3. **Modernize** the desktop shell with native Wayland integration
4. **Improve** performance through single-process architecture
5. **Future-proof** the configuration with active development

The migration is technically feasible with manageable risks and offers substantial long-term benefits for the Evil Space dotfiles ecosystem. The modular approach allows for incremental implementation while maintaining system stability throughout the transition.

*This document provides the foundation for a comprehensive quickshell migration that will significantly enhance your desktop shell capabilities while maintaining the evil space aesthetic and functionality you've built.*
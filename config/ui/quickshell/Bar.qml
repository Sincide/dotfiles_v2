import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import QtQuick
import QtQuick.Layouts
import "./components"
import "./notifications"

/*
 * QuickShell Main Bar - Optimized Architecture
 * 
 * CURRENT FEATURES:
 * - Real-time Material Design 3 theming via ThemeColors.qml import
 * - Multi-monitor support with workspace management
 * - Static configuration preserved during theme changes
 * 
 * PLANNED FEATURES:
 * - System Configuration Management Sidebar:
 *   • Network settings panel
 *   • Audio/Bluetooth controls
 *   • Display configuration
 *   • Power management
 *   • System monitoring (CPU, RAM, GPU)
 * 
 * - Advanced Notification System:
 *   • Custom notification center widget
 *   • Notification history and management
 *   • Action buttons and quick replies
 *   • Do not disturb modes
 *   • App-specific notification settings
 * 
 * - Additional Modules:
 *   • Weather widget with forecasts
 *   • Calendar with event management
 *   • System tray replacement
 *   • Media controls with album art
 *   • Quick settings toggles
 */

Scope {
    // Import dynamic colors - updates in real-time without restart
    ThemeColors {
        id: themeColors
    }
    
    // Create bars for each screen
    Variants {
        model: Quickshell.screens
        
        PanelWindow {
            id: bar
            required property var modelData
            screen: modelData
            
            anchors {
                top: true
                left: true  
                right: true
            }
            
            margins {
                top: 8
                left: 8
                right: 8
            }
            
            implicitHeight: 32
            
            // Use colors from imported ThemeColors
            property var colors: {
                "background": themeColors.background,
                "surface": themeColors.surface,
                "primary": themeColors.primary,
                "on_surface": themeColors.on_surface,
                "outline": themeColors.outline,
                "surface_container": themeColors.surface_container,
                "on_primary": themeColors.on_primary
            }
            
            Rectangle {
                anchors.fill: parent
                color: bar.colors.background
                border.color: bar.colors.outline
                border.width: 1
                radius: 6
                
                RowLayout {
                    anchors.fill: parent
                    anchors.margins: 6
                    spacing: 4
                    
                    // LEFT MODULES (launcher + workspaces + window)
                    WorkspaceWidget {
                        Layout.preferredWidth: 180
                        colors: bar.colors
                    }
                    
                    WindowWidget {
                        Layout.preferredWidth: 250
                        Layout.fillWidth: false
                        colors: bar.colors
                    }
                    
                    // Center spacer
                    Item { Layout.fillWidth: true }
                    
                    // CENTER MODULES (weather + clock)
                    WeatherWidget {
                        Layout.preferredWidth: 80
                        colors: bar.colors
                    }
                    
                    ClockWidget {
                        Layout.preferredWidth: 320
                        colors: bar.colors
                    }
                    
                    // Center spacer  
                    Item { Layout.fillWidth: true }
                    
                    // RIGHT MODULES (system-stats + network + audio + tray + power)
                    SystemStatsWidget {
                        Layout.preferredWidth: 90
                        colors: bar.colors
                    }
                    
                    NetworkWidget {
                        Layout.preferredWidth: 120
                        colors: bar.colors
                    }
                    
                    AudioWidget {
                        Layout.preferredWidth: 80
                        colors: bar.colors
                    }
                    
                    // Notification button
                    Rectangle {
                        Layout.preferredWidth: 40
                        Layout.preferredHeight: 28
                        radius: 6
                        color: notificationButton.hovered ? 
                            themeColors.primary + "20" : themeColors.surface_container
                        border.color: themeColors.outline
                        border.width: notificationButton.hovered ? 1.5 : 0.5
                        
                        // Notification count badge
                        Rectangle {
                            visible: notificationCenter.notificationModel.unreadCount > 0
                            width: 12
                            height: 12
                            radius: 6
                            color: themeColors.primary
                            anchors.right: parent.right
                            anchors.top: parent.top
                            anchors.margins: 2
                            
                            Text {
                                anchors.centerIn: parent
                                text: notificationCenter.notificationModel.unreadCount > 9 ? 
                                    "9+" : notificationCenter.notificationModel.unreadCount.toString()
                                font.family: "JetBrainsMono Nerd Font"
                                font.pixelSize: 7
                                font.weight: Font.Bold
                                color: themeColors.on_primary
                            }
                        }
                        
                        Text {
                            anchors.centerIn: parent
                            text: "🔔"
                            font.pixelSize: 14
                        }
                        
                        MouseArea {
                            id: notificationButton
                            anchors.fill: parent
                            hoverEnabled: true
                            
                            onClicked: {
                                notificationCenter.toggle()
                            }
                        }
                    }
                    
                    SystemWidget {
                        Layout.preferredWidth: 32
                        colors: bar.colors
                    }
                    
                    PowerWidget {
                        Layout.preferredWidth: 32
                        colors: bar.colors
                    }
                }
            }
        }
    }
    
    // Notification Center - positioned above all bars
    NotificationCenter {
        id: notificationCenter
        
        // Position relative to screen
        parent: Quickshell.screens[0] // TODO: Handle multi-screen properly
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        anchors.right: parent.right
        
        // Initially hidden
        visible: false
        
        // Add some top margin to account for the bar
        anchors.topMargin: 40
    }
}
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import QtQuick
import QtQuick.Layouts
import "./components"
import "./notifications"
import "./services"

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
 * - IMPLEMENTED: Advanced Notification System:
 *   ✓ Custom notification center sidebar with Notifs singleton
 *   ✓ Real-time notification count badge with pulse animation  
 *   ✓ Top-center popup overlays with auto-dismiss timers
 *   ✓ Individual dismiss and bulk clear functionality
 *   • Future: History view, Do not disturb, app-specific settings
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
                    anchors.margins: 4
                    spacing: 4
                    
                    // LEFT MODULES (launcher + workspaces + window) - Exact Waybar Layout
                    LauncherWidget {
                        Layout.preferredWidth: 32
                        colors: bar.colors
                    }
                    
                    WorkspaceWidget {
                        Layout.preferredWidth: 160
                        colors: bar.colors
                    }
                    
                    WindowWidget {
                        Layout.preferredWidth: 240
                        Layout.fillWidth: false
                        colors: bar.colors
                    }
                    
                    // Center spacer
                    Item { Layout.fillWidth: true }
                    
                    // CENTER MODULES (weather + clock) - Waybar Style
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
                    
                    // RIGHT MODULES (system-stats + network + audio + tray + power + notifications)
                    SystemStatsWidget {
                        Layout.preferredWidth: 90
                        colors: bar.colors
                    }
                    
                    NetworkWidget {
                        Layout.preferredWidth: 140
                        colors: bar.colors
                    }
                    
                    AudioWidget {
                        Layout.preferredWidth: 80
                        colors: bar.colors
                    }
                    
                    SystemTrayWidget {
                        Layout.preferredWidth: 60
                        colors: bar.colors
                    }
                    
                    PowerWidget {
                        Layout.preferredWidth: 32
                        colors: bar.colors
                    }
                    
                    // Premium notification button with sophisticated styling
                    Rectangle {
                        id: notificationButtonRect
                        Layout.preferredWidth: 32
                        Layout.preferredHeight: 24
                        radius: 4
                        
                        property int notificationCount: Notifs.list.length
                        property bool hasNotifications: notificationCount > 0
                        
                        // Simple background color (avoiding gradient scope issues)
                        color: notificationButton.pressed ?
                            themeColors.primary + "30" :
                            notificationButton.hovered ? 
                                themeColors.primary + "25" : 
                                notificationButtonRect.hasNotifications ? 
                                    themeColors.primary + "15" : 
                                    themeColors.surface_container
                        
                        border.color: notificationButtonRect.hasNotifications ? 
                            themeColors.primary :
                            notificationButton.hovered ?
                                themeColors.primary + "60" :
                                themeColors.outline
                        border.width: notificationButton.hovered ? 2 : (notificationButtonRect.hasNotifications ? 1.5 : 1)
                        
                        // Inner glow effect
                        Rectangle {
                            anchors.fill: parent
                            anchors.margins: 1
                            radius: parent.radius - 1
                            color: "transparent"
                            border.color: themeColors.surface + "40"
                            border.width: 1
                            opacity: notificationButton.hovered ? 0.8 : 0.4
                        }
                        
                        Behavior on border.width { NumberAnimation { duration: 200 } }
                        
                        // Premium notification count badge with glow
                        Rectangle {
                            property int badgeCount: parent.notificationCount
                            visible: badgeCount > 0
                            width: Math.max(12, badgeText.implicitWidth + 4)
                            height: 12
                            radius: 6
                            anchors.right: parent.right
                            anchors.top: parent.top
                            anchors.margins: -2
                            z: 5
                            
                            // Badge background
                            color: themeColors.primary
                            border.color: themeColors.on_primary
                            border.width: 1
                            
                            // Simple outer glow ring
                            Rectangle {
                                anchors.fill: parent
                                anchors.margins: -1
                                radius: parent.radius + 1
                                color: "transparent"
                                border.color: themeColors.primary
                                border.width: 1
                                opacity: 0.4
                                z: -1
                            }
                            
                            Text {
                                id: badgeText
                                anchors.centerIn: parent
                                text: parent.badgeCount > 99 ? "99+" : parent.badgeCount.toString()
                                font.family: "JetBrainsMono Nerd Font"
                                font.pixelSize: 7
                                font.weight: Font.ExtraBold
                                color: themeColors.on_primary
                                
                                style: Text.Raised
                                styleColor: themeColors.primary + "80"
                            }
                            
                            // Simple pulse animation
                            SequentialAnimation on opacity {
                                running: notificationButtonRect.notificationCount > 0
                                loops: Animation.Infinite
                                
                                NumberAnimation { from: 1.0; to: 0.7; duration: 1000 }
                                NumberAnimation { from: 0.7; to: 1.0; duration: 1000 }
                            }
                        }
                        
                        Text {
                            anchors.centerIn: parent
                            text: notificationButtonRect.hasNotifications ? "🔔" : "🔕"
                            font.pixelSize: 12
                            color: notificationButtonRect.hasNotifications ? themeColors.primary : themeColors.on_surface
                            opacity: notificationButtonRect.hasNotifications ? 1.0 : 0.7
                            
                            // Enhanced text effects
                            style: Text.Raised
                            styleColor: notificationButtonRect.hasNotifications ? 
                                themeColors.primary + "30" : 
                                themeColors.outline + "20"
                            
                            // Sophisticated animations
                            Behavior on color { ColorAnimation { duration: 250 } }
                            Behavior on opacity { NumberAnimation { duration: 200 } }
                            
                            // Simple scale behavior on notifications change
                            Behavior on scale {
                                SequentialAnimation {
                                    running: notificationButtonRect.hasNotifications
                                    NumberAnimation { from: 1.0; to: 1.1; duration: 100 }
                                    NumberAnimation { from: 1.1; to: 1.0; duration: 100 }
                                }
                            }
                        }
                        
                        // Premium unread indicator with stunning effects
                        Rectangle {
                            id: unreadIndicator
                            visible: notificationButtonRect.hasNotifications
                            width: 6
                            height: 6
                            radius: 3
                            anchors.bottom: parent.bottom
                            anchors.left: parent.left
                            anchors.margins: 2
                            z: 3
                            
                            // Simple indicator
                            color: themeColors.primary
                            border.color: themeColors.on_primary
                            border.width: 1
                            
                            // Simple glow ring
                            Rectangle {
                                anchors.fill: parent
                                anchors.margins: -1
                                radius: parent.radius + 1
                                color: "transparent"
                                border.color: themeColors.primary
                                border.width: 1
                                opacity: 0.5
                                z: -1
                                
                                // Simple ring pulse
                                SequentialAnimation on opacity {
                                    running: notificationButtonRect.hasNotifications
                                    loops: Animation.Infinite
                                    
                                    NumberAnimation { from: 0.5; to: 1.0; duration: 1000 }
                                    NumberAnimation { from: 1.0; to: 0.5; duration: 1000 }
                                }
                            }
                            
                            // Simple core pulse animation
                            SequentialAnimation on opacity {
                                running: notificationButtonRect.hasNotifications
                                loops: Animation.Infinite
                                
                                NumberAnimation { from: 1.0; to: 0.4; duration: 800 }
                                NumberAnimation { from: 0.4; to: 1.0; duration: 800 }
                            }
                        }
                        
                        MouseArea {
                            id: notificationButton
                            anchors.fill: parent
                            hoverEnabled: true
                            
                            onClicked: {
                                console.log("Premium notification button clicked!")
                                if (notificationCenter) {
                                    notificationCenter.toggle()
                                } else {
                                    console.log("ERROR: notificationCenter is null!")
                                }
                            }
                        }
                        
                        // Premium button press effect
                        transform: Scale {
                            origin.x: 16  // half of preferredWidth (32)
                            origin.y: 12  // half of preferredHeight (24)
                            xScale: notificationButton.pressed ? 0.92 : 1.0
                            yScale: notificationButton.pressed ? 0.92 : 1.0
                            
                            Behavior on xScale {
                                NumberAnimation { 
                                    duration: 100
                                    easing.type: Easing.OutQuart 
                                }
                            }
                            Behavior on yScale {
                                NumberAnimation { 
                                    duration: 100
                                    easing.type: Easing.OutQuart 
                                }
                            }
                        }
                    }
                    
                }
            }
        }
    }
    
    // Notification Center - as a separate window
    NotificationCenter {
        id: notificationCenter
        
        // Pass theme colors from main scope
        themeColors: themeColors
        
        // Initially hidden
        panelVisible: false
        
        Component.onCompleted: {
            console.log("NotificationCenter component completed")
        }
    }
    
    // Notification Popup - shows in center of active screen (single instance for primary screen)
    NotificationPopup {
        id: notificationPopup
        screen: Quickshell.screens[0] // Use primary screen
        
        // Pass theme colors from main scope
        themeColors: themeColors
        
        // Handle popup requesting to open notification center
        onOpenNotificationCenter: {
            notificationCenter.show()
        }
        
        Component.onCompleted: {
            console.log("NotificationPopup component completed")
        }
    }
    
    // Component initialization
    Component.onCompleted: {
        console.log("Main Scope completed - using Notifs singleton service")
        console.log("Notifs service available:", typeof Notifs !== "undefined")
    }
}
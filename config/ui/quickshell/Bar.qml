import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import QtQuick
import QtQuick.Layouts
import "./components"

Scope {
    // Import dynamic colors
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
}
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import QtQuick
import QtQuick.Layouts
import "./components"

Scope {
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
            
            // Material Design 3 colors from matugen
            property var colors: {
                "background": "#19120c",
                "surface": "#19120c", 
                "primary": "#fdb876",
                "on_surface": "#efe0d5",
                "outline": "#9e8e81",
                "surface_container": "#261e18",
                "on_primary": "#4a2800"
            }
            
            Rectangle {
                anchors.fill: parent
                color: bar.colors.background
                border.color: bar.colors.outline
                border.width: 1
                radius: 6
                
                RowLayout {
                    anchors.fill: parent
                    anchors.margins: 8
                    spacing: 12
                    
                    // Left section - Workspaces
                    WorkspaceWidget {
                        Layout.preferredWidth: 200
                        colors: bar.colors
                    }
                    
                    // Center spacer
                    Item { Layout.fillWidth: true }
                    
                    // Center - Clock
                    ClockWidget {
                        Layout.preferredWidth: 120
                        colors: bar.colors
                    }
                    
                    // Center spacer  
                    Item { Layout.fillWidth: true }
                    
                    // Right section - System info
                    SystemWidget {
                        Layout.preferredWidth: 180
                        colors: bar.colors
                        screenName: bar.modelData.name
                    }
                }
            }
        }
    }
}
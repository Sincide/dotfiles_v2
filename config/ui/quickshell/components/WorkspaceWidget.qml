import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import QtQuick

Rectangle {
    id: workspaceContainer
    property var colors: ({})
    
    color: colors.surface || "#271d1e"
    border.color: colors.outline || "#524344"
    border.width: 1  
    radius: 6
    height: parent.height - 4
    
    Row {
        anchors.centerIn: parent
        spacing: 6
        
        // Launcher button
        Rectangle {
            width: 24
            height: 20
            radius: 4
            color: colors.primary || "#ffb2b8"
            
            Text {
                anchors.centerIn: parent
                text: "💀"
                font.pixelSize: 12
            }
            
            MouseArea {
                anchors.fill: parent
                onClicked: {
                    // Launch rofi using Process
                    rofiProcess.running = true
                }
            }
            
            Process {
                id: rofiProcess
                command: ["rofi", "-show", "drun"]
            }
        }
        
        // Workspaces
        Repeater {
            model: Hyprland.workspaces
            
            Rectangle {
                width: 24
                height: 20
                radius: 4
                color: modelData.active ? (colors.primary || "#ffb2b8") : (colors.surface_container || "#312828")
                border.color: colors.outline || "#524344"
                border.width: 1
                
                Text {
                    anchors.centerIn: parent
                    text: modelData.name
                    color: modelData.active ? (colors.on_primary || "#1a1112") : (colors.on_surface || "#f0dedf")
                    font.family: "JetBrainsMono Nerd Font"
                    font.pixelSize: 10
                    font.bold: modelData.active
                }
                
                MouseArea {
                    anchors.fill: parent
                    onClicked: {
                        // Use the workspace ID directly - no extra arguments
                        Hyprland.dispatch("workspace " + modelData.id)
                    }
                }
            }
        }
    }
}
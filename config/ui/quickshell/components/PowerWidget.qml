import Quickshell
import Quickshell.Io
import QtQuick

Rectangle {
    id: powerContainer
    property var colors: ({})
    
    color: colors.surface || "#1e1f25"
    border.color: colors.outline || "#44474f"
    border.width: 1
    radius: 6
    height: parent.height - 4
    width: 32
    
    Text {
        anchors.centerIn: parent
        text: "💀"
        color: colors.on_surface || "#e2e2e9"
        font.pixelSize: 14
    }
    
    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        
        onClicked: function(mouse) {
            if (mouse.button === Qt.LeftButton) {
                // Launch wlogout like waybar
                wlogoutProcess.running = true
            } else if (mouse.button === Qt.RightButton) {
                // Suspend like waybar
                suspendProcess.running = true
            }
        }
    }
    
    Process {
        id: wlogoutProcess
        command: ["wlogout"]
    }
    
    Process {
        id: suspendProcess
        command: ["systemctl", "suspend"]
    }
}
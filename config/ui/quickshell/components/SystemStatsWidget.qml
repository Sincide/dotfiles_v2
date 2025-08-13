import Quickshell
import Quickshell.Io
import QtQuick
import QtQuick.Controls

Rectangle {
    id: systemContainer
    property var colors: ({})
    property string cpuUsage: "0"
    
    color: colors.surface || "#1e1f25"
    border.color: colors.outline || "#44474f"
    border.width: 1
    radius: 6
    height: parent.height - 4
    
    Text {
        anchors.centerIn: parent
        text: "💀 CPU: " + cpuUsage + "%"
        color: colors.on_surface || "#e2e2e9"
        font.family: "JetBrainsMono Nerd Font"
        font.pixelSize: 11
    }
    
    Process {
        id: cpuProcess
        command: ["bash", "-c", "top -bn1 | grep 'Cpu(s)' | sed 's/.*, *\\([0-9.]*\\)%* id.*/\\1/' | awk '{print 100 - $1}'"]
        
        stdout: StdioCollector {
            onStreamFinished: {
                var usage = text.trim()
                if (usage && usage !== "") {
                    systemContainer.cpuUsage = Math.round(parseFloat(usage))
                }
            }
        }
    }
    
    Timer {
        interval: 5000  // 5 seconds
        running: true
        repeat: true
        onTriggered: cpuProcess.running = true
    }
    
    Component.onCompleted: {
        cpuProcess.running = true
    }
    
    MouseArea {
        anchors.fill: parent
        hoverEnabled: true
        
        onClicked: {
            // Launch htop like waybar does
            htopProcess.running = true
        }
        
        ToolTip.visible: containsMouse
        ToolTip.text: "System Status:\n🔥 CPU: " + cpuUsage + "%\n💀 Death Machine Power"
    }
    
    Process {
        id: htopProcess
        command: ["kitty", "-e", "htop"]
    }
}
import Quickshell
import Quickshell.Io
import QtQuick
import QtQuick.Controls

Rectangle {
    id: weatherContainer
    property var colors: ({})
    property string temperature: "..."
    
    color: colors.surface || "#1e1f25"
    border.color: colors.outline || "#44474f"
    border.width: 1
    radius: 6
    height: parent.height - 4
    
    Text {
        anchors.centerIn: parent
        text: "🌡️ " + temperature + "°C"
        color: colors.on_surface || "#e2e2e9"
        font.family: "JetBrainsMono Nerd Font"
        font.pixelSize: 11
    }
    
    Process {
        id: weatherProcess
        command: ["bash", "-c", "curl -s 'wttr.in/?format=%t' | tr -d '°C+' | tr -d ' '"]
        
        stdout: StdioCollector {
            onStreamFinished: {
                var temp = text.trim()
                if (temp && temp !== "") {
                    weatherContainer.temperature = temp
                } else {
                    weatherContainer.temperature = "??"
                }
            }
        }
    }
    
    Timer {
        interval: 1800000  // 30 minutes (1800 seconds)
        running: true
        repeat: true
        onTriggered: weatherProcess.running = true
    }
    
    Component.onCompleted: {
        weatherProcess.running = true
    }
    
    MouseArea {
        anchors.fill: parent
        hoverEnabled: true
        
        ToolTip.visible: containsMouse
        ToolTip.text: "Weather from the void 🕳️"
    }
}
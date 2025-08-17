import Quickshell
import Quickshell.Io
import QtQuick
import QtQuick.Controls
import "."

Rectangle {
    id: weatherContainer
    property var colors: ({})
    property string temperature: "..."
    
    implicitHeight: 24
    radius: 4
    
    // Premium gradient background matching Waybar's weather container (secondary theme)
    gradient: Gradient {
        GradientStop { position: 0.0; color: themeColors.surface_container }
        GradientStop { position: 1.0; color: themeColors.surface }
    }
    
    border.color: themeColors.outline
    border.width: weatherMouse.containsMouse ? 1.5 : 1
    
    // Inner highlight effect
    Rectangle {
        anchors.fill: parent
        anchors.margins: 1
        radius: parent.radius - 1
        color: "transparent"
        border.color: themeColors.surface + "40"
        border.width: 1
        opacity: 0.4
    }
    
    Text {
        anchors.centerIn: parent
        text: "🌡️ " + temperature + "°C"
        color: themeColors.on_surface
        font.family: "JetBrainsMono Nerd Font"
        font.pixelSize: 11
        font.weight: Font.Medium
        
        // Premium text styling
        style: Text.Raised
        styleColor: themeColors.outline + "30"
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
        id: weatherMouse
        anchors.fill: parent
        hoverEnabled: true
        
        onEntered: tooltip.show()
        onExited: tooltip.hide()
    }
    
    // Custom tooltip
    CustomToolTip {
        id: tooltip
        tooltipText: "Weather Information"
        delay: 500
        themeColors: weatherContainer.colors
    }
    
    // Premium hover effect
    Rectangle {
        anchors.fill: parent
        radius: parent.radius
        color: themeColors.primary + "15"
        opacity: weatherMouse.containsMouse ? 0.4 : 0.0
        
        Behavior on opacity {
            NumberAnimation { duration: 200; easing.type: Easing.OutCubic }
        }
    }
    
    // Smooth border animation
    Behavior on border.width {
        NumberAnimation { duration: 200 }
    }
}
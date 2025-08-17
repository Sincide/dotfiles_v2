import Quickshell
import Quickshell.Io
import QtQuick
import QtQuick.Controls
import "."

/*
 * AudioWidget.qml - PulseAudio volume control matching Waybar style
 * 
 * Replicates pulseaudio module:
 * - Shows volume level with dynamic icons (🔈🔉🔊🔇)
 * - Left-click: Launch pavucontrol volume mixer
 * - Right-click: Toggle mute/unmute
 * - Updates every second for responsive audio control
 * - Premium Material Design 3 surface theme colors
 */

Rectangle {
    id: audioContainer
    property var colors: ({})
    property var themeColors: colors
    property string audioInfo: "🔊 ..."
    
    implicitHeight: 24
    radius: 4
    
    // Premium gradient background matching Waybar's pulseaudio (surface theme)
    gradient: Gradient {
        GradientStop { 
            position: 0.0
            color: audioMouse.containsMouse ?
                themeColors.surface_container + "E0" :
                themeColors.surface_container
        }
        GradientStop { 
            position: 1.0
            color: audioMouse.containsMouse ?
                themeColors.surface + "C0" :
                themeColors.surface
        }
    }
    
    border.color: themeColors.outline
    border.width: audioMouse.containsMouse ? 1.5 : 1
    
    // Inner highlight effect
    Rectangle {
        anchors.fill: parent
        anchors.margins: 1
        radius: parent.radius - 1
        color: "transparent"
        border.color: themeColors.surface + "30"
        border.width: 1
        opacity: 0.3
    }
    
    Text {
        anchors.centerIn: parent
        text: audioInfo
        color: themeColors.on_surface || colors.on_surface
        font.family: "JetBrainsMono Nerd Font"
        font.pixelSize: 11
        font.weight: Font.Medium
        
        // Premium text styling
        style: Text.Raised
        styleColor: themeColors.outline + "20"
    }
    
    Process {
        id: volumeProcess
        command: ["bash", "-c", "volume=$(pactl get-sink-volume @DEFAULT_SINK@ 2>/dev/null | awk '/Volume:/ {print $5}' | sed 's/%//' | head -n1); muted=$(pactl get-sink-mute @DEFAULT_SINK@ 2>/dev/null | awk '{print $2}'); if [ -z \"$volume\" ]; then volume=0; fi; if [ \"$muted\" = \"yes\" ]; then echo \"🔇 ${volume}%\"; elif [ \"$volume\" -eq 0 ]; then echo \"🔈 0%\"; elif [ \"$volume\" -le 33 ]; then echo \"🔈 ${volume}%\"; elif [ \"$volume\" -le 66 ]; then echo \"🔉 ${volume}%\"; else echo \"🔊 ${volume}%\"; fi"]
        
        stdout: StdioCollector {
            onStreamFinished: {
                var info = text.trim()
                if (info && info !== "") {
                    audioContainer.audioInfo = info
                } else {
                    audioContainer.audioInfo = "💀 No Audio"
                }
            }
        }
    }
    
    Process {
        id: pavucontrolProcess
        command: ["bash", "-c", "test -x $(which pavucontrol) && pavucontrol || alsamixer"]
    }
    
    Process {
        id: muteProcess
        command: ["pactl", "set-sink-mute", "@DEFAULT_SINK@", "toggle"]
        
        stdout: StdioCollector {
            onStreamFinished: volumeProcess.running = true  // Refresh display after mute
        }
    }
    
    Timer {
        interval: 1000  // 1 second
        running: true
        repeat: true
        onTriggered: volumeProcess.running = true
    }
    
    Component.onCompleted: {
        volumeProcess.running = true
    }
    
    MouseArea {
        id: audioMouse
        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        
        onClicked: function(mouse) {
            if (mouse.button === Qt.LeftButton) {
                console.log("Launching audio control")
                pavucontrolProcess.running = true
            } else if (mouse.button === Qt.RightButton) {
                console.log("Toggling audio mute")
                muteProcess.running = true
            }
        }
        
        onWheel: function(wheel) {
            // Mouse wheel volume control (matching Waybar functionality)
            var direction = wheel.angleDelta.y > 0 ? "+5%" : "-5%"
            volumeChangeProcess.command = ["pactl", "set-sink-volume", "@DEFAULT_SINK@", direction]
            volumeChangeProcess.running = true
        }
        
        onEntered: tooltip.show()
        onExited: tooltip.hide()
    }
    
    // Custom tooltip
    CustomToolTip {
        id: tooltip
        tooltipText: "Audio Control\nLeft-click: Volume Mixer\nRight-click: Toggle Mute\nScroll: Adjust Volume"
        delay: 500
        themeColors: audioContainer.themeColors
    }
    
    Process {
        id: volumeChangeProcess
        stdout: StdioCollector {
            onStreamFinished: volumeProcess.running = true  // Refresh display after volume change
        }
    }
    
    // Premium hover effect
    Rectangle {
        anchors.fill: parent
        radius: parent.radius
        color: themeColors.primary + "15"
        opacity: audioMouse.containsMouse ? 0.4 : 0.0
        
        Behavior on opacity {
            NumberAnimation { duration: 200; easing.type: Easing.OutCubic }
        }
    }
    
    // Smooth border animation
    Behavior on border.width {
        NumberAnimation { duration: 200 }
    }
}
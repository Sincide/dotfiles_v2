import Quickshell
import Quickshell.Io
import QtQuick
import QtQuick.Controls

Rectangle {
    id: audioContainer
    property var colors: ({})
    property string audioInfo: "🔊 ..."
    property int volume: 50
    property bool muted: false
    
    color: colors.surface || "#1e1f25"
    border.color: colors.outline || "#44474f"
    border.width: 1
    radius: 6
    height: parent.height - 4
    
    Text {
        anchors.centerIn: parent
        text: audioInfo
        color: colors.on_surface || "#e2e2e9"
        font.family: "JetBrainsMono Nerd Font"
        font.pixelSize: 11
    }
    
    Process {
        id: volumeProcess
        command: ["bash", "-c", `
            volume=$(pactl get-sink-volume @DEFAULT_SINK@ | grep -oP '\\d+%' | head -n1 | tr -d '%')
            muted=$(pactl get-sink-mute @DEFAULT_SINK@ | grep -o 'yes\\|no')
            
            if [ "$muted" = "yes" ]; then
                echo "🔇 Silenced"
            else
                if [ "$volume" -le 33 ]; then
                    echo "🔈 ${volume}%"
                elif [ "$volume" -le 66 ]; then
                    echo "🔉 ${volume}%"
                else
                    echo "🔊 ${volume}%"
                fi
            fi
        `]
        
        stdout: StdioCollector {
            onStreamFinished: {
                var info = text.trim()
                if (info && info !== "") {
                    audioContainer.audioInfo = info
                }
            }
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
        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        
        onClicked: function(mouse) {
            if (mouse.button === Qt.LeftButton) {
                // Launch pavucontrol like waybar
                pavucontrolProcess.running = true
            } else if (mouse.button === Qt.RightButton) {
                // Toggle mute like waybar
                muteProcess.running = true
            }
        }
        
        ToolTip.visible: containsMouse
        ToolTip.text: "🎵 Audio Control\n🔊 Click: Volume Control\n🎧 Right-click: Toggle Mute"
    }
    
    Process {
        id: pavucontrolProcess
        command: ["pavucontrol"]
    }
    
    Process {
        id: muteProcess
        command: ["pactl", "set-sink-mute", "@DEFAULT_SINK@", "toggle"]
        
        stdout: StdioCollector {
            onStreamFinished: volumeProcess.running = true  // Refresh display after mute
        }
    }
}
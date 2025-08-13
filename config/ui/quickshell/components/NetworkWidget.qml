import Quickshell
import Quickshell.Io
import QtQuick
import QtQuick.Controls

Rectangle {
    id: networkContainer
    property var colors: ({})
    property string networkInfo: "💀 Checking..."
    
    color: colors.surface || "#1e1f25"
    border.color: colors.outline || "#44474f"
    border.width: 1
    radius: 6
    height: parent.height - 4
    
    Text {
        anchors.centerIn: parent
        anchors.margins: 6
        text: networkInfo
        color: colors.on_surface || "#e2e2e9"
        font.family: "JetBrainsMono Nerd Font"
        font.pixelSize: 10
        elide: Text.ElideRight
    }
    
    Process {
        id: networkProcess
        command: ["bash", "-c", `
            if ip route | grep -q "default"; then
                ip=$(ip route get 1.1.1.1 | grep -oP 'src \\K\\S+' 2>/dev/null || echo "No IP")
                interface=$(ip route | grep default | awk '{print $5}' | head -n1)
                if [ "$ip" != "No IP" ]; then
                    echo "🌐 $ip"
                else
                    echo "🔗 No IP"
                fi
            else
                echo "💀 Offline"
            fi
        `]
        
        stdout: StdioCollector {
            onStreamFinished: {
                var info = text.trim()
                if (info && info !== "") {
                    networkContainer.networkInfo = info
                }
            }
        }
    }
    
    Timer {
        interval: 2000  // 2 seconds like waybar
        running: true
        repeat: true
        onTriggered: networkProcess.running = true
    }
    
    Component.onCompleted: {
        networkProcess.running = true
    }
    
    MouseArea {
        anchors.fill: parent
        hoverEnabled: true
        
        onClicked: {
            // Launch network manager like waybar
            nmtuiProcess.running = true
        }
        
        ToolTip.visible: containsMouse
        ToolTip.text: "Network Connection\nClick to open Network Manager"
    }
    
    Process {
        id: nmtuiProcess
        command: ["kitty", "-e", "nmtui"]
    }
}
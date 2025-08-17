import Quickshell
import Quickshell.Io
import QtQuick
import QtQuick.Controls
import "."

/*
 * SystemStatsWidget.qml - CPU usage monitor matching Waybar style
 * 
 * Replicates custom/system-stats module:
 * - Shows CPU usage percentage with 💀 icon
 * - Updates every 5 seconds via top command
 * - Click to launch htop for detailed monitoring
 * - Premium Material Design 3 tertiary theme colors
 */

Rectangle {
    id: systemStatsContainer
    property var colors: ({})
    property var themeColors: colors
    property string cpuUsage: "..."
    
    implicitHeight: 24
    radius: 4
    
    // Premium gradient background matching Waybar's system-stats (tertiary theme)
    gradient: Gradient {
        GradientStop { 
            position: 0.0
            color: statsMouse.containsMouse ?
                themeColors.surface_container + "E0" :
                themeColors.surface_container
        }
        GradientStop { 
            position: 1.0
            color: statsMouse.containsMouse ?
                themeColors.surface + "C0" :
                themeColors.surface
        }
    }
    
    border.color: themeColors.outline
    border.width: statsMouse.containsMouse ? 1.5 : 1
    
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
        text: "💀 CPU: " + cpuUsage + "%"
        color: themeColors.on_surface
        font.family: "JetBrainsMono Nerd Font"
        font.pixelSize: 11
        font.weight: Font.Medium
        
        // Premium text styling
        style: Text.Raised
        styleColor: themeColors.outline + "30"
    }
    
    Process {
        id: cpuProcess
        command: ["bash", "-c", "awk '/^cpu / {idle=$5; total=0; for(i=2;i<=NF;i++) total+=$i; usage=100*(total-idle)/total; printf \"%.0f\", usage}' /proc/stat"]
        
        stdout: StdioCollector {
            onStreamFinished: {
                var usage = text.trim()
                if (usage && usage !== "" && !isNaN(usage)) {
                    systemStatsContainer.cpuUsage = usage
                } else {
                    systemStatsContainer.cpuUsage = "??"
                }
            }
        }
    }
    
    Process {
        id: htopProcess
        command: ["bash", "-c", "test -x $(which htop) && kitty --class floating -e htop || xterm -e top"]
    }
    
    Timer {
        interval: 1000  // 1 second for responsive updates
        running: true
        repeat: true
        onTriggered: cpuProcess.running = true
    }
    
    Component.onCompleted: {
        cpuProcess.running = true
    }
    
    MouseArea {
        id: statsMouse
        anchors.fill: parent
        hoverEnabled: true
        
        onClicked: {
            console.log("Launching htop system monitor")
            htopProcess.running = true
        }
        
        onEntered: tooltip.show()
        onExited: tooltip.hide()
    }
    
    // Custom tooltip
    CustomToolTip {
        id: tooltip
        tooltipText: "System Statistics\nClick for htop"
        delay: 500
        themeColors: systemStatsContainer.colors
    }
    
    // Premium hover effect
    Rectangle {
        anchors.fill: parent
        radius: parent.radius
        color: themeColors.primary + "15"
        opacity: statsMouse.containsMouse ? 0.4 : 0.0
        
        Behavior on opacity {
            NumberAnimation { duration: 200; easing.type: Easing.OutCubic }
        }
    }
    
    // Smooth border animation
    Behavior on border.width {
        NumberAnimation { duration: 200 }
    }
}
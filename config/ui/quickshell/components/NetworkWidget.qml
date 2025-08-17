import Quickshell
import Quickshell.Io
import QtQuick
import QtQuick.Controls
import "."

/*
 * NetworkWidget.qml - Network status display matching Waybar style
 * 
 * Replicates network module:
 * - Shows network connection status with dynamic icons
 * - Displays IP address when connected, "Offline" when disconnected  
 * - Updates every 2 seconds for responsive monitoring
 * - Click to launch NetworkManager TUI (nmtui)
 * - Premium Material Design 3 surface theme colors
 */

Rectangle {
    id: networkContainer
    property var colors: ({})
    property var themeColors: colors
    property string networkInfo: "Checking..."
    
    implicitHeight: 24
    radius: 4
    
    // Premium gradient background matching Waybar's network (surface theme)
    gradient: Gradient {
        GradientStop { 
            position: 0.0
            color: networkMouse.containsMouse ?
                themeColors.surface_container + "E0" :
                themeColors.surface_container
        }
        GradientStop { 
            position: 1.0
            color: networkMouse.containsMouse ?
                themeColors.surface + "C0" :
                themeColors.surface
        }
    }
    
    border.color: themeColors.outline
    border.width: networkMouse.containsMouse ? 1.5 : 1
    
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
        anchors.margins: 8
        text: networkInfo
        color: themeColors.on_surface || colors.on_surface
        font.family: "JetBrainsMono Nerd Font"
        font.pixelSize: 11
        font.weight: Font.Medium
        elide: Text.ElideRight
        
        // Premium text styling
        style: Text.Raised
        styleColor: themeColors.outline + "20"
    }
    
    Process {
        id: networkProcess
        command: ["bash", "-c", "interface=$(ip route | grep default | awk '{print $5}' | head -n1); if [ -z \"$interface\" ]; then echo 'Offline'; exit; fi; rx_file=\"/sys/class/net/$interface/statistics/rx_bytes\"; tx_file=\"/sys/class/net/$interface/statistics/tx_bytes\"; prev_file=\"/tmp/quickshell_net_$interface\"; if [ -f \"$rx_file\" ] && [ -f \"$tx_file\" ]; then rx_bytes=$(cat \"$rx_file\"); tx_bytes=$(cat \"$tx_file\"); current_time=$(date +%s); if [ -f \"$prev_file\" ]; then prev_data=$(cat \"$prev_file\"); prev_rx=$(echo \"$prev_data\" | cut -d' ' -f1); prev_tx=$(echo \"$prev_data\" | cut -d' ' -f2); prev_time=$(echo \"$prev_data\" | cut -d' ' -f3); time_diff=$((current_time - prev_time)); if [ $time_diff -gt 0 ]; then rx_rate=$(( (rx_bytes - prev_rx) / time_diff )); tx_rate=$(( (tx_bytes - prev_tx) / time_diff )); if [ $rx_rate -gt 1048576 ]; then rx_fmt=\"$(awk \"BEGIN{printf \\\"%.2f\\\", $rx_rate/1048576}\") MB/s\"; elif [ $rx_rate -gt 1024 ]; then rx_fmt=\"$(( rx_rate / 1024 )) KB/s\"; else rx_fmt=\"${rx_rate} B/s\"; fi; if [ $tx_rate -gt 1048576 ]; then tx_fmt=\"$(awk \"BEGIN{printf \\\"%.2f\\\", $tx_rate/1048576}\") MB/s\"; elif [ $tx_rate -gt 1024 ]; then tx_fmt=\"$(( tx_rate / 1024 )) KB/s\"; else tx_fmt=\"${tx_rate} B/s\"; fi; echo \"↓ $rx_fmt ↑ $tx_fmt\"; else echo 'Connected'; fi; else echo 'Connected'; fi; echo \"$rx_bytes $tx_bytes $current_time\" > \"$prev_file\"; else echo 'No Interface'; fi"]
        
        stdout: StdioCollector {
            onStreamFinished: {
                var info = text.trim()
                if (info && info !== "") {
                    networkContainer.networkInfo = info
                } else {
                    networkContainer.networkInfo = "Unknown"
                }
            }
        }
    }
    
    Process {
        id: nmtuiProcess
        command: ["bash", "-c", "test -x $(which nmtui) && kitty --class floating -e nmtui || kitty --class floating -e ip addr"]
    }
    
    Timer {
        interval: 1000  // 1 second for responsive updates
        running: true
        repeat: true
        onTriggered: networkProcess.running = true
    }
    
    Component.onCompleted: {
        networkProcess.running = true
    }
    
    MouseArea {
        id: networkMouse
        anchors.fill: parent
        hoverEnabled: true
        
        onClicked: {
            console.log("Launching Network Manager")
            nmtuiProcess.running = true
        }
        
        onEntered: tooltip.show()
        onExited: tooltip.hide()
    }
    
    // Custom tooltip
    CustomToolTip {
        id: tooltip
        tooltipText: "Network Connection\nClick for Network Manager"
        delay: 500
        themeColors: networkContainer.themeColors
    }
    
    // Premium hover effect
    Rectangle {
        anchors.fill: parent
        radius: parent.radius
        color: themeColors.primary + "15"
        opacity: networkMouse.containsMouse ? 0.4 : 0.0
        
        Behavior on opacity {
            NumberAnimation { duration: 200; easing.type: Easing.OutCubic }
        }
    }
    
    // Smooth border animation
    Behavior on border.width {
        NumberAnimation { duration: 200 }
    }
}
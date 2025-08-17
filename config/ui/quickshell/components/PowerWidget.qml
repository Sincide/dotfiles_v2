import Quickshell
import Quickshell.Io
import QtQuick
import QtQuick.Controls
import "."

/*
 * PowerWidget.qml - Power management control matching Waybar style
 * 
 * Replicates custom/power module:
 * - Shows power/shutdown icon with warning colors
 * - Left-click: Launch wlogout power menu
 * - Right-click: System suspend
 * - Premium Material Design 3 error theme (dangerous operations)
 * - Enhanced tooltips with power options
 */

Rectangle {
    id: powerContainer
    property var colors: ({})
    property var themeColors: colors
    
    implicitHeight: 24
    implicitWidth: 32
    radius: 4
    
    // Premium gradient background using error theme (warning colors for dangerous operations)
    gradient: Gradient {
        GradientStop { 
            position: 0.0
            color: powerMouse.pressed ?
                themeColors.primary + "C0" :
                powerMouse.containsMouse ?
                    themeColors.primary + "E0" :
                    themeColors.primary + "25"
        }
        GradientStop { 
            position: 1.0
            color: powerMouse.pressed ?
                themeColors.primary + "A0" :
                powerMouse.containsMouse ?
                    themeColors.primary + "C0" :
                    themeColors.primary + "15"
        }
    }
    
    border.color: themeColors.primary
    border.width: powerMouse.containsMouse ? 2 : 1.5
    
    // Inner highlight effect with warning glow
    Rectangle {
        anchors.fill: parent
        anchors.margins: 1
        radius: parent.radius - 1
        color: "transparent"
        border.color: themeColors.on_surface + "40"
        border.width: 1
        opacity: powerMouse.containsMouse ? 0.8 : 0.5
    }
    
    Text {
        anchors.centerIn: parent
        text: "💀"
        color: themeColors.on_primary
        font.family: "JetBrainsMono Nerd Font"
        font.pixelSize: 14
        font.weight: Font.Bold
        
        // Premium text effects with danger styling
        style: Text.Raised
        styleColor: themeColors.primary + "60"
        
        // Power button pulse effect
        SequentialAnimation on scale {
            running: powerMouse.containsMouse
            loops: Animation.Infinite
            NumberAnimation { to: 1.1; duration: 800; easing.type: Easing.InOutQuad }
            NumberAnimation { to: 1.0; duration: 800; easing.type: Easing.InOutQuad }
        }
    }
    
    MouseArea {
        id: powerMouse
        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        
        onClicked: function(mouse) {
            if (mouse.button === Qt.LeftButton) {
                console.log("Launching power menu")
                wlogoutProcess.running = true
            } else if (mouse.button === Qt.RightButton) {
                console.log("System suspend")
                suspendProcess.running = true
            }
        }
        
        onEntered: tooltip.show()
        onExited: tooltip.hide()
    }
    
    // Custom tooltip
    CustomToolTip {
        id: tooltip
        tooltipText: "Power Control\nLeft-click: Power Menu\nRight-click: Suspend System"
        delay: 200
        themeColors: powerContainer.themeColors
    }
    
    Process {
        id: wlogoutProcess
        command: ["bash", "-c", "test -x $(which wlogout) && wlogout || echo 'wlogout not installed'"]
    }
    
    Process {
        id: suspendProcess
        command: ["systemctl", "suspend"]
    }
    
    // Premium danger hover effect (red warning glow)
    Rectangle {
        anchors.fill: parent
        radius: parent.radius
        color: themeColors.primary + "20"
        opacity: powerMouse.containsMouse ? 0.6 : 0.0
        
        Behavior on opacity {
            NumberAnimation { duration: 300; easing.type: Easing.OutCubic }
        }
    }
    
    // Danger warning pulse border
    Rectangle {
        anchors.fill: parent
        radius: parent.radius
        color: "transparent"
        border.color: themeColors.primary + "80"
        border.width: 2
        opacity: powerMouse.containsMouse ? 1.0 : 0.0
        
        SequentialAnimation on opacity {
            running: powerMouse.containsMouse
            loops: Animation.Infinite
            NumberAnimation { to: 0.3; duration: 1000; easing.type: Easing.InOutQuad }
            NumberAnimation { to: 1.0; duration: 1000; easing.type: Easing.InOutQuad }
        }
        
        Behavior on opacity {
            NumberAnimation { duration: 200 }
        }
    }
    
    // Smooth animations
    Behavior on border.width {
        NumberAnimation { duration: 200 }
    }
    
    // Premium button press effect
    transform: Scale {
        origin.x: powerContainer.width / 2
        origin.y: powerContainer.height / 2
        xScale: powerMouse.pressed ? 0.9 : 1.0
        yScale: powerMouse.pressed ? 0.9 : 1.0
        
        Behavior on xScale {
            NumberAnimation { duration: 100; easing.type: Easing.OutQuart }
        }
        Behavior on yScale {
            NumberAnimation { duration: 100; easing.type: Easing.OutQuart }
        }
    }
}
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import Quickshell.Io

/*
 * LauncherWidget.qml - Application launcher with Waybar style
 * 
 * Replicates custom/launcher module:
 * - Skull emoji (💀) as launcher icon
 * - Primary color background (blue theme)
 * - Left-click: Launch rofi application launcher  
 * - Right-click: Toggle special workspace
 * - Premium Material Design 3 theming with hover effects
 */

Rectangle {
    id: launcher
    
    // Theme colors passed from parent
    property var colors: null
    
    implicitHeight: 24
    radius: 4
    
    // Premium gradient background matching Waybar's #004c6e primary color
    gradient: Gradient {
        GradientStop { 
            position: 0.0
            color: launcherMouse.pressed ?
                themeColors.primary + "40" :
                launcherMouse.hovered ?
                    themeColors.primary + "E0" :
                    themeColors.primary
        }
        GradientStop { 
            position: 1.0
            color: launcherMouse.pressed ?
                themeColors.primary + "60" :
                launcherMouse.hovered ?
                    themeColors.primary + "C0" :
                    themeColors.primary + "80"
        }
    }
    
    border.color: themeColors.primary + "80"
    border.width: launcherMouse.hovered ? 2 : 1
    
    // Inner highlight effect
    Rectangle {
        anchors.fill: parent
        anchors.margins: 1
        radius: parent.radius - 1
        color: "transparent"
        border.color: themeColors.on_primary + "30"
        border.width: 1
        opacity: launcherMouse.hovered ? 0.8 : 0.4
    }
    
    // Launcher icon with premium styling
    Text {
        anchors.centerIn: parent
        text: "💀"
        font.family: "JetBrainsMono Nerd Font"
        font.pixelSize: 14
        font.weight: Font.Bold
        
        // Enhanced visual effects
        style: Text.Raised
        styleColor: themeColors.primary + "60"
        
        // Subtle animations
        Behavior on scale {
            NumberAnimation { duration: 150; easing.type: Easing.OutBack }
        }
        
        scale: launcherMouse.pressed ? 0.9 : launcherMouse.hovered ? 1.1 : 1.0
    }
    
    MouseArea {
        id: launcherMouse
        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        
        onClicked: (mouse) => {
            if (mouse.button === Qt.LeftButton) {
                console.log("Launching rofi application launcher")
                // Launch rofi (matching Waybar config exactly)
                rofiProcess.running = true
            } else if (mouse.button === Qt.RightButton) {
                console.log("Toggling special workspace")
                // Toggle special workspace (matching Waybar config)
                hyprlandProcess.running = true
            }
        }
    }
    
    // Rofi launcher process
    Process {
        id: rofiProcess
        command: ["bash", "-lc", "test -f ~/.config/rofi/config.rasi && rofi -show drun -theme ~/.config/rofi/config.rasi || rofi -show drun"]
    }
    
    // Hyprland special workspace toggle
    Process {
        id: hyprlandProcess
        command: ["hyprctl", "dispatch", "togglespecialworkspace"]
    }
    
    // Premium button press effect
    transform: Scale {
        origin.x: launcher.width / 2
        origin.y: launcher.height / 2
        xScale: launcherMouse.pressed ? 0.95 : 1.0
        yScale: launcherMouse.pressed ? 0.95 : 1.0
        
        Behavior on xScale {
            NumberAnimation { duration: 100; easing.type: Easing.OutQuart }
        }
        Behavior on yScale {
            NumberAnimation { duration: 100; easing.type: Easing.OutQuart }
        }
    }
    
    // Smooth animations for all state changes
    Behavior on border.width { NumberAnimation { duration: 200 } }
}
import Quickshell
import Quickshell.Hyprland
import QtQuick

/*
 * WindowWidget.qml - Current window title display matching Waybar style
 * 
 * Replicates hyprland/window module with exact rewrite rules:
 * - Shows focused window title with app-specific icons
 * - Mozilla Firefox → 🌐, fish → 🐚, nvim → ⚡, Code → 💻
 * - Default: 💀 icon, empty state: "🌑 Dark Void"
 * - Premium Material Design 3 theming
 */

Rectangle {
    id: windowContainer
    property var colors: ({})
    
    implicitHeight: 24
    radius: 4
    
    // Premium gradient background matching Waybar's window container
    gradient: Gradient {
        GradientStop { position: 0.0; color: themeColors.surface_container }
        GradientStop { position: 1.0; color: themeColors.surface }
    }
    
    border.color: themeColors.outline
    border.width: 1
    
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
        anchors.margins: 12
        
        text: {
            if (!Hyprland.focusedClient || !Hyprland.focusedClient.title) {
                return "🌑 Dark Void"
            }
            
            var title = Hyprland.focusedClient.title
            var icon = "💀"
            
            // Exact rewrite rules from Waybar config
            if (title.includes("Mozilla Firefox")) {
                icon = "🌐"
                title = title.replace(" — Mozilla Firefox", "")
            } else if (title.includes("- fish")) {
                icon = "🐚"
                title = "[" + title.replace(" - fish", "") + "]"
            } else if (title.includes("- nvim")) {
                icon = "⚡"
                title = title.replace(" - nvim", "")
            } else if (title.includes("- Code")) {
                icon = "💻"
                title = title.replace(" - Code", "")
            }
            
            var displayText = icon + " " + title
            return displayText.length > 40 ? displayText.substring(0, 37) + "..." : displayText
        }
        
        color: themeColors.on_surface
        font.family: "JetBrainsMono Nerd Font"
        font.pixelSize: 11
        font.weight: Font.Medium
        elide: Text.ElideRight
        
        // Premium text styling
        style: Text.Raised
        styleColor: themeColors.outline + "15"
    }
}
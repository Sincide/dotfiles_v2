import Quickshell
import Quickshell.Hyprland
import QtQuick

Rectangle {
    id: windowContainer
    property var colors: ({})
    
    color: colors.surface || "#1e1f25"
    border.color: colors.outline || "#44474f"
    border.width: 1
    radius: 6
    height: parent.height - 4
    
    Text {
        anchors.centerIn: parent
        anchors.margins: 8
        
        text: {
            if (!Hyprland.focusedClient || !Hyprland.focusedClient.title) {
                return "🌑 Dark Void"
            }
            
            var title = Hyprland.focusedClient.title
            var icon = "💀"
            
            // Rewrite rules from waybar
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
        
        color: colors.on_surface || "#e2e2e9"
        font.family: "JetBrainsMono Nerd Font"
        font.pixelSize: 11
        elide: Text.ElideRight
    }
}
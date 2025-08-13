import Quickshell
import QtQuick

Rectangle {
    id: trayContainer
    property var colors: ({})
    
    color: colors.surface || "#1e1f25"
    border.color: colors.outline || "#44474f"
    border.width: 1
    radius: 6
    height: parent.height - 4
    width: 32
    
    // System tray placeholder - QuickShell doesn't have native tray support yet
    Text {
        anchors.centerIn: parent
        text: "📊"
        color: colors.on_surface || "#e2e2e9"
        font.pixelSize: 12
    }
}
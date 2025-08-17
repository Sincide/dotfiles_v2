import Quickshell
import Quickshell.Services.SystemTray
import QtQuick
import QtQuick.Layouts

/*
 * SystemTrayWidget.qml - Simple system tray implementation for QuickShell
 * 
 * Uses official Quickshell.Services.SystemTray module
 * Shows system tray icons without text fallbacks
 */

Rectangle {
    id: trayContainer
    property var colors: ({})
    property var themeColors: colors
    
    implicitHeight: 24
    implicitWidth: Math.max(32, trayLayout.implicitWidth + 8)
    radius: 4
    
    color: themeColors.surface_container || "#1c2024"
    border.color: themeColors.outline || "#8b9198"
    border.width: 1
    
    RowLayout {
        id: trayLayout
        anchors.centerIn: parent
        spacing: 4
        
        Repeater {
            model: SystemTray.items.values
            
            onCountChanged: {
                console.log("Repeater count changed to:", count)
            }
            
            Rectangle {
                Layout.preferredWidth: 20
                Layout.preferredHeight: 20
                radius: 2
                color: trayItemMouse.containsMouse ? 
                    themeColors.primary + "20" : 
                    "transparent"
                
                // System tray icon - try different icon access methods
                Image {
                    id: trayIcon
                    anchors.centerIn: parent
                    width: 16
                    height: 16
                    source: {
                        console.log("Trying to load icon for:", modelData.id || modelData.title || "unknown")
                        console.log("Available modelData properties:", Object.keys(modelData))
                        
                        // Try accessing icon in different ways
                        if (modelData.icon) {
                            console.log("Icon object found, properties:", Object.keys(modelData.icon))
                            if (typeof modelData.icon === "string") {
                                return modelData.icon
                            }
                            if (modelData.icon.pixmap) {
                                console.log("Using pixmap:", modelData.icon.pixmap)
                                return modelData.icon.pixmap
                            }
                            if (modelData.icon.name) {
                                console.log("Using icon name:", modelData.icon.name)
                                return "image://icon/" + modelData.icon.name
                            }
                            if (modelData.icon.path) {
                                console.log("Using icon path:", modelData.icon.path)
                                return modelData.icon.path
                            }
                        }
                        // Try direct properties
                        if (modelData.iconName) {
                            console.log("Using iconName:", modelData.iconName)
                            return "image://icon/" + modelData.iconName
                        }
                        if (modelData.iconPath) {
                            console.log("Using iconPath:", modelData.iconPath)
                            return modelData.iconPath
                        }
                        if (modelData.iconPixmap) {
                            console.log("Using iconPixmap:", modelData.iconPixmap)
                            return modelData.iconPixmap
                        }
                        
                        console.log("No valid icon source found")
                        return ""
                    }
                    fillMode: Image.PreserveAspectFit
                    smooth: true
                    
                    onStatusChanged: {
                        console.log("Icon status changed to:", status, "for", modelData.title || "unknown")
                        if (status === Image.Error) {
                            console.log("Failed to load tray icon from source:", source)
                        } else if (status === Image.Ready) {
                            console.log("Successfully loaded tray icon from:", source)
                        }
                    }
                }
                
                // Fallback when icon fails to load
                Rectangle {
                    visible: trayIcon.status !== Image.Ready
                    anchors.centerIn: parent
                    width: 14
                    height: 14
                    radius: 7
                    color: themeColors.primary || "#94cdf7"
                    opacity: 0.9
                    
                    Text {
                        anchors.centerIn: parent
                        text: {
                            if (modelData.title) {
                                return modelData.title.charAt(0).toUpperCase()
                            } else if (modelData.id) {
                                return modelData.id.charAt(0).toUpperCase()
                            } else {
                                return "●"
                            }
                        }
                        font.pixelSize: 9
                        font.weight: Font.Bold
                        color: themeColors.on_primary || "#00344d"
                    }
                }
                
                MouseArea {
                    id: trayItemMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
                    
                    onClicked: (mouse) => {
                        console.log("Tray item clicked:", modelData.title || modelData.id, "button:", mouse.button)
                        console.log("Available methods:", Object.getOwnPropertyNames(modelData))
                        
                        if (mouse.button === Qt.LeftButton) {
                            if (typeof modelData.activate === "function") {
                                modelData.activate()
                            } else {
                                console.log("activate method not available")
                            }
                        } else if (mouse.button === Qt.RightButton) {
                            // Try different context menu methods
                            if (typeof modelData.showContextMenu === "function") {
                                modelData.showContextMenu()
                            } else if (typeof modelData.contextMenu === "function") {
                                modelData.contextMenu()
                            } else if (typeof modelData.secondaryActivate === "function") {
                                modelData.secondaryActivate()
                            } else {
                                console.log("No context menu method available")
                            }
                        } else if (mouse.button === Qt.MiddleButton) {
                            if (typeof modelData.secondaryActivate === "function") {
                                modelData.secondaryActivate()
                            } else {
                                console.log("secondaryActivate method not available")
                            }
                        }
                    }
                    
                    onWheel: (wheel) => {
                        if (typeof modelData.scroll === "function") {
                            modelData.scroll(wheel.angleDelta.y / 120, "vertical")
                        }
                    }
                }
                
                // Smooth hover animation
                Behavior on color {
                    ColorAnimation { duration: 150; easing.type: Easing.OutCubic }
                }
            }
        }
    }
    
    // Simple placeholder when no tray items  
    Text {
        visible: !SystemTray.items.values || SystemTray.items.values.length === 0
        anchors.centerIn: parent
        text: "Tray (0)"
        font.pixelSize: 9
        color: themeColors.on_surface || "#dfe3e8"
        opacity: 0.5
    }
    
    // Monitor SystemTray changes
    Connections {
        target: SystemTray.items
        function onValuesChanged() {
            console.log("SystemTray values changed, new count:", SystemTray.items.values.length)
        }
    }
    
    // Debug info
    Component.onCompleted: {
        console.log("SystemTray object available:", typeof SystemTray !== "undefined")
        console.log("SystemTray items:", SystemTray.items)
        console.log("SystemTray items type:", SystemTray.items ? typeof SystemTray.items : "undefined")
        console.log("SystemTray items count:", SystemTray.items ? SystemTray.items.count : "no count property")
        
        // Check what properties/methods are available
        if (SystemTray.items) {
            console.log("Available SystemTray.items properties:", Object.getOwnPropertyNames(SystemTray.items))
            console.log("SystemTray.items.values:", SystemTray.items.values)
            console.log("SystemTray.items.values length:", SystemTray.items.values ? SystemTray.items.values.length : "no values")
        }
    }
}
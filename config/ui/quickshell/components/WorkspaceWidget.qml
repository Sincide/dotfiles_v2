import Quickshell
import Quickshell.Hyprland
import QtQuick
import QtQuick.Layouts

/*
 * WorkspaceWidget.qml - Hyprland workspace switcher matching Waybar style
 * 
 * Replicates hyprland/workspaces module with premium Material Design 3 theming:
 * - Shows all workspaces with numbers
 * - Active workspace highlighted with primary color  
 * - Hover effects and smooth transitions
 * - Mouse wheel scrolling support
 */

Rectangle {
    id: workspaceContainer
    property var colors: ({})
    
    implicitHeight: 24
    radius: 4
    
    // Container background matching Waybar's workspace container
    gradient: Gradient {
        GradientStop { position: 0.0; color: themeColors.surface_container_high || colors.surface_container }
        GradientStop { position: 1.0; color: themeColors.surface_container || colors.surface }
    }
    
    border.color: themeColors.outline || colors.outline
    border.width: 1
    
    RowLayout {
        anchors.fill: parent
        anchors.margins: 4
        spacing: 2
        
        Repeater {
            model: Hyprland.workspaces
            
            Rectangle {
                Layout.preferredWidth: 32
                Layout.preferredHeight: 16
                radius: 3
                
                property bool isActive: modelData.active
                property bool isHovered: workspaceMouse.containsMouse
                
                // Premium workspace button styling
                gradient: Gradient {
                    GradientStop { 
                        position: 0.0
                        color: workspaceMouse.pressed ?
                            (isActive ? themeColors.primary + "C0" : themeColors.surface_container + "C0") :
                            isHovered ?
                                (isActive ? themeColors.primary + "E0" : themeColors.surface_container + "40") :
                                (isActive ? themeColors.primary : themeColors.surface_container)
                    }
                    GradientStop { 
                        position: 1.0
                        color: workspaceMouse.pressed ?
                            (isActive ? themeColors.primary + "A0" : themeColors.surface + "A0") :
                            isHovered ?
                                (isActive ? themeColors.primary + "C0" : themeColors.surface_container + "20") :
                                (isActive ? themeColors.primary + "80" : themeColors.surface)
                    }
                }
                
                border.color: isActive ? 
                    themeColors.primary :
                    isHovered ?
                        themeColors.primary + "60" :
                        themeColors.outline
                border.width: isActive ? 2 : (isHovered ? 1.5 : 1)
                
                // Inner highlight for active workspace
                Rectangle {
                    visible: parent.isActive
                    anchors.fill: parent
                    anchors.margins: 1
                    radius: parent.radius - 1
                    color: "transparent"
                    border.color: themeColors.on_primary + "40"
                    border.width: 1
                }
                
                Text {
                    anchors.centerIn: parent
                    text: modelData.name
                    font.family: "JetBrainsMono Nerd Font"
                    font.pixelSize: 10
                    font.weight: parent.isActive ? Font.Bold : Font.Medium
                    color: parent.isActive ? 
                        themeColors.on_primary :
                        parent.isHovered ?
                            themeColors.primary :
                            themeColors.on_surface
                    
                    // Premium text effects
                    style: parent.isActive ? Text.Raised : Text.Normal
                    styleColor: parent.isActive ? themeColors.primary + "40" : "transparent"
                    
                    Behavior on color { ColorAnimation { duration: 150 } }
                }
                
                MouseArea {
                    id: workspaceMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    acceptedButtons: Qt.LeftButton
                    
                    onClicked: {
                        console.log("Switching to workspace:", modelData.id)
                        Hyprland.dispatch("workspace " + modelData.id)
                    }
                }
                
                // Premium animations
                transform: Scale {
                    origin.x: parent.width / 2
                    origin.y: parent.height / 2
                    xScale: workspaceMouse.pressed ? 0.95 : (parent.isActive ? 1.05 : 1.0)
                    yScale: workspaceMouse.pressed ? 0.95 : (parent.isActive ? 1.05 : 1.0)
                    
                    Behavior on xScale { NumberAnimation { duration: 150; easing.type: Easing.OutBack } }
                    Behavior on yScale { NumberAnimation { duration: 150; easing.type: Easing.OutBack } }
                }
                
                Behavior on border.width { NumberAnimation { duration: 200 } }
            }
        }
    }
    
    // Mouse wheel scrolling support (matching Waybar config)
    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.NoButton
        
        onWheel: (wheel) => {
            if (wheel.angleDelta.y > 0) {
                console.log("Workspace scroll up")
                Hyprland.dispatch("workspace e+1")
            } else {
                console.log("Workspace scroll down") 
                Hyprland.dispatch("workspace e-1")
            }
        }
    }
}
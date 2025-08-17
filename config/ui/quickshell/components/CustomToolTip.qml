import QtQuick

/*
 * CustomToolTip.qml - Simple tooltip implementation for QuickShell
 * 
 * Uses a plain Rectangle and Text instead of Qt Controls ToolTip
 * which may not work properly in QuickShell context
 */

Rectangle {
    id: tooltip
    
    property string tooltipText: ""
    property var themeColors: null
    property bool tooltipVisible: false
    property int delay: 500
    
    // Sizing based on text content
    width: tooltipTextItem.implicitWidth + 16
    height: tooltipTextItem.implicitHeight + 12
    
    // Positioning - below parent with offset  
    x: Math.max(4, Math.min(parent ? parent.width - width - 4 : 0, parent ? (parent.width - width) / 2 : 0))
    y: parent ? parent.height + 8 : 0
    z: 1000  // High z-index to ensure tooltip appears above other elements
    
    // Styling
    color: themeColors?.surface_container || "#1c2024"
    border.color: themeColors?.outline || "#8b9198"
    border.width: 1
    radius: 6
    
    // Only show when visible and text is not empty
    opacity: (tooltipVisible && tooltipText.length > 0) ? 1.0 : 0.0
    scale: (tooltipVisible && tooltipText.length > 0) ? 1.0 : 0.9
    
    // Smooth animations
    Behavior on opacity {
        NumberAnimation { duration: 200; easing.type: Easing.OutCubic }
    }
    
    Behavior on scale {
        NumberAnimation { duration: 200; easing.type: Easing.OutBack }
    }
    
    // Text content
    Text {
        id: tooltipTextItem
        anchors.centerIn: parent
        text: tooltip.tooltipText
        font.family: "JetBrainsMono Nerd Font"
        font.pixelSize: 11
        font.weight: Font.Medium
        color: themeColors?.on_surface || "#dfe3e8"
        wrapMode: Text.WordWrap
    }
    
    // Drop shadow effect
    Rectangle {
        anchors.fill: parent
        anchors.margins: -1
        radius: parent.radius + 1
        color: "transparent"
        border.color: "#00000020"
        border.width: 1
        z: -1
        opacity: 0.3
    }
    
    // Timer for delayed showing
    Timer {
        id: showTimer
        interval: tooltip.delay
        running: false
        onTriggered: tooltip.tooltipVisible = true
    }
    
    // Public functions
    function show() {
        showTimer.restart()
    }
    
    function hide() {
        showTimer.stop()
        tooltip.tooltipVisible = false
    }
}
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import "./components"

/*
 * NotificationCard.qml - Individual notification display component
 * 
 * A Material Design 3 notification card that displays:
 * - App icon and name
 * - Notification title and body  
 * - Timestamp
 * - Action buttons
 * - Interactive elements (dismiss, actions)
 * 
 * THEMING: Fully integrated with matugen ThemeColors.qml for real-time theming
 */

Rectangle {
    id: notificationCard
    
    // Import dynamic theme colors - updates in real-time via matugen
    ThemeColors {
        id: themeColors
    }
    
    // Notification data
    property var notification: null
    property bool isRead: notification?.read ?? false
    property bool isDismissed: notification?.dismissed ?? false
    
    // Visual properties
    property bool hovered: false
    property bool pressed: false
    
    // Signals
    signal dismissed(int notificationId)
    signal actionTriggered(int notificationId, string actionId)
    signal clicked(int notificationId)
    
    // Card dimensions
    width: 380
    height: Math.max(80, contentColumn.height + 32)
    
    // Material Design 3 styling - uses matugen theme colors
    color: themeColors.surface_container
    radius: 16
    
    // Elevation shadow effect
    Rectangle {
        anchors.fill: parent
        anchors.margins: -2
        radius: parent.radius + 2
        color: "transparent"
        border.color: themeColors.outline
        border.width: isRead ? 0.5 : 1.5
        opacity: isRead ? 0.3 : 0.6
        z: -1
    }
    
    // Hover effect
    Rectangle {
        anchors.fill: parent
        radius: parent.radius
        color: themeColors.primary
        opacity: hovered ? 0.08 : 0.0
        
        Behavior on opacity {
            NumberAnimation { duration: 150 }
        }
    }
    
    // Unread indicator (primary theme color)
    Rectangle {
        visible: !isRead
        width: 4
        height: parent.height * 0.6
        anchors.left: parent.left
        anchors.leftMargin: 2
        anchors.verticalCenter: parent.verticalCenter
        radius: 2
        color: themeColors.primary
    }
    
    // Main content
    RowLayout {
        id: mainRow
        anchors.fill: parent
        anchors.margins: 16
        spacing: 12
        
        // App icon
        Rectangle {
            Layout.preferredWidth: 48
            Layout.preferredHeight: 48
            Layout.alignment: Qt.AlignTop
            radius: 12
            color: themeColors.surface
            
            // Placeholder icon (future: load actual app icon)
            Text {
                anchors.centerIn: parent
                text: notification?.appName?.charAt(0)?.toUpperCase() ?? "?"
                font.family: "JetBrainsMono Nerd Font"
                font.pixelSize: 20
                font.weight: Font.Bold
                color: themeColors.on_surface
            }
        }
        
        // Content column
        ColumnLayout {
            id: contentColumn
            Layout.fillWidth: true
            Layout.alignment: Qt.AlignTop
            spacing: 4
            
            // Header row (app name + timestamp)
            RowLayout {
                Layout.fillWidth: true
                
                Text {
                    Layout.fillWidth: true
                    text: notification?.appName ?? "Unknown App"
                    font.family: "JetBrainsMono Nerd Font"
                    font.pixelSize: 11
                    font.weight: Font.Medium
                    color: themeColors.primary
                    elide: Text.ElideRight
                }
                
                Text {
                    text: formatTimestamp(notification?.timestamp ?? 0)
                    font.family: "JetBrainsMono Nerd Font"
                    font.pixelSize: 10
                    color: themeColors.on_surface
                    opacity: 0.7
                }
            }
            
            // Title
            Text {
                Layout.fillWidth: true
                text: notification?.title ?? ""
                font.family: "JetBrainsMono Nerd Font"
                font.pixelSize: 14
                font.weight: Font.DemiBold
                color: themeColors.on_surface
                wrapMode: Text.WordWrap
                maximumLineCount: 2
                elide: Text.ElideRight
                visible: text.length > 0
            }
            
            // Body
            Text {
                Layout.fillWidth: true
                text: notification?.body ?? ""
                font.family: "JetBrainsMono Nerd Font"
                font.pixelSize: 12
                color: themeColors.on_surface
                opacity: 0.8
                wrapMode: Text.WordWrap
                maximumLineCount: 3
                elide: Text.ElideRight
                visible: text.length > 0
            }
            
            // Action buttons
            RowLayout {
                Layout.fillWidth: true
                spacing: 8
                visible: notification?.actions?.length > 0
                
                Repeater {
                    model: notification?.actions ?? []
                    
                    Button {
                        Layout.preferredHeight: 32
                        text: modelData.label
                        font.family: "JetBrainsMono Nerd Font"
                        font.pixelSize: 11
                        
                        background: Rectangle {
                            radius: 16
                            color: parent.hovered ? 
                                themeColors.primary + "20" :
                                themeColors.surface_container
                            border.color: themeColors.outline
                            border.width: 1
                        }
                        
                        contentItem: Text {
                            text: parent.text
                            font: parent.font
                            color: themeColors.primary
                            horizontalAlignment: Text.AlignHCenter
                            verticalAlignment: Text.AlignVCenter
                        }
                        
                        onClicked: {
                            actionTriggered(notification.id, modelData.id)
                        }
                    }
                }
            }
        }
        
        // Dismiss button
        Button {
            Layout.preferredWidth: 32
            Layout.preferredHeight: 32
            Layout.alignment: Qt.AlignTop
            
            text: "×"
            font.family: "JetBrainsMono Nerd Font"
            font.pixelSize: 16
            font.weight: Font.Bold
            
            background: Rectangle {
                radius: 16
                color: parent.hovered ? 
                    "#ffb4ab20" :  // Error color with transparency
                    "transparent"
            }
            
            contentItem: Text {
                text: parent.text
                font: parent.font
                color: parent.hovered ? 
                    "#ffb4ab" :  // Error color for hover state
                    themeColors.on_surface
                opacity: 0.6
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter
            }
            
            onClicked: {
                dismissed(notification.id)
            }
        }
    }
    
    // Mouse area for card interaction
    MouseArea {
        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton
        
        onEntered: notificationCard.hovered = true
        onExited: notificationCard.hovered = false
        onPressed: notificationCard.pressed = true
        onReleased: notificationCard.pressed = false
        
        onClicked: {
            if (notification) {
                clicked(notification.id)
            }
        }
    }
    
    // Entry animation
    PropertyAnimation {
        id: entryAnimation
        target: notificationCard
        property: "x"
        from: 400
        to: 0
        duration: 300
        easing.type: Easing.OutCubic
    }
    
    // Dismiss animation
    SequentialAnimation {
        id: dismissAnimation
        
        ParallelAnimation {
            PropertyAnimation {
                target: notificationCard
                property: "opacity"
                to: 0
                duration: 200
                easing.type: Easing.OutCubic
            }
            PropertyAnimation {
                target: notificationCard
                property: "x"
                to: 400
                duration: 200
                easing.type: Easing.OutCubic
            }
        }
        
        PropertyAnimation {
            target: notificationCard
            property: "height"
            to: 0
            duration: 150
            easing.type: Easing.OutCubic
        }
        
        onFinished: {
            notificationCard.visible = false
        }
    }
    
    // Utility functions
    function formatTimestamp(timestamp) {
        if (!timestamp) return ""
        
        const now = Date.now()
        const diff = now - timestamp
        
        if (diff < 60000) { // Less than 1 minute
            return "now"
        } else if (diff < 3600000) { // Less than 1 hour
            return Math.floor(diff / 60000) + "m"
        } else if (diff < 86400000) { // Less than 1 day
            return Math.floor(diff / 3600000) + "h"
        } else { // More than 1 day
            const date = new Date(timestamp)
            return date.toLocaleDateString()
        }
    }
    
    function playEntryAnimation() {
        entryAnimation.start()
    }
    
    function playDismissAnimation() {
        dismissAnimation.start()
    }
    
    // Component initialization
    Component.onCompleted: {
        // Play entry animation
        if (Qt.application.arguments.includes("--notification-animations")) {
            playEntryAnimation()
        }
    }
}
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import "../services"

/*
 * NotificationCard.qml - Individual notification display component
 * 
 * CURRENT ARCHITECTURE: Direct integration with Notifs singleton service
 * - Dismiss button calls Notifs.remove() directly (no signals needed)
 * - MouseArea excludes dismiss button area (anchors.rightMargin: 40)
 * - Uses QuickShell Notification object properties directly
 * - No custom signal emissions or model interactions
 * 
 * FEATURES:
 * - Material Design 3 card styling with elevation shadows and hover effects
 * - App icon placeholder with first letter of app name
 * - Timestamp formatting (future: real timestamp calculation)
 * - Action buttons with custom Material Design styling
 * - Unread indicator bar on left edge (primary color)
 * - Entry and dismiss animations with smooth easing curves
 * 
 * INTERACTION:
 * - Dismiss button (×) removes notification from Notifs service
 * - Card click area excludes dismiss button to prevent conflicts
 * - Action buttons trigger notification.action handlers (future feature)
 * - Hover states provide visual feedback with color transitions
 * 
 * THEMING: Fully integrated with matugen ThemeColors.qml for real-time theming
 * - All colors derived from dynamic theme colors passed from parent
 * - Error color for dismiss button hover state (#ffb4ab)
 * - Primary color accents for unread state and app name
 */

Rectangle {
    id: notificationCard
    
    // Import dynamic theme colors - will be passed from parent
    property var themeColors: null
    
    // Notification data - wrapper object from Notifs.list containing notification + metadata
    property var notification: null
    property bool isRead: false // QuickShell notifications don't have read state
    property bool isDismissed: false
    
    // Visual properties
    property bool hovered: false
    property bool pressed: false
    
    // Direct interaction with Notifs singleton - no signals needed
    
    // Card dimensions - compact
    width: 360
    height: Math.max(80, contentColumn.height + 24)
    
    // Consistent styling matching bar widgets
    color: themeColors.surface_container
    radius: 4
    
    // Simple border matching bar styling
    border.color: themeColors.outline
    border.width: isRead ? 1 : 2
    
    // Premium hover effect with gradient overlay
    Rectangle {
        anchors.fill: parent
        radius: parent.radius
        opacity: hovered ? 1.0 : 0.0
        
        gradient: Gradient {
            GradientStop { position: 0.0; color: themeColors.primary + "12" }
            GradientStop { position: 0.5; color: themeColors.primary + "08" }
            GradientStop { position: 1.0; color: themeColors.surface + "06" }
        }
        
        Behavior on opacity {
            NumberAnimation { 
                duration: 250
                easing.type: Easing.OutCubic
            }
        }
    }
    
    // Pressed effect with scale animation
    transform: Scale {
        origin.x: notificationCard.width / 2
        origin.y: notificationCard.height / 2
        xScale: pressed ? 0.98 : 1.0
        yScale: pressed ? 0.98 : 1.0
        
        Behavior on xScale {
            NumberAnimation { duration: 100; easing.type: Easing.OutQuad }
        }
        Behavior on yScale {
            NumberAnimation { duration: 100; easing.type: Easing.OutQuad }
        }
    }
    
    // Simple unread indicator matching bar theme
    Rectangle {
        visible: !isRead
        width: 3
        height: parent.height - 4
        anchors.left: parent.left
        anchors.leftMargin: 1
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
        
        // Premium app icon with gradient background
        Rectangle {
            Layout.preferredWidth: 56
            Layout.preferredHeight: 56
            Layout.alignment: Qt.AlignTop
            radius: 16
            
            gradient: Gradient {
                GradientStop { position: 0.0; color: themeColors.primary + "20" }
                GradientStop { position: 0.7; color: themeColors.surface_container + "15" }
                GradientStop { position: 1.0; color: themeColors.surface + "10" }
            }
            
            // Subtle border
            border.color: themeColors.outline
            border.width: 1
            
            // Inner shadow effect
            Rectangle {
                anchors.fill: parent
                anchors.margins: 2
                radius: parent.radius - 2
                color: "transparent"
                border.color: themeColors.surface + "40"
                border.width: 1
            }
            
            // App icon text with enhanced typography
            Text {
                anchors.centerIn: parent
                text: notification?.appName?.charAt(0)?.toUpperCase() ?? "📱"
                font.family: "JetBrainsMono Nerd Font"
                font.pixelSize: 24
                font.weight: Font.ExtraBold
                color: themeColors.on_primary
                
                // Subtle text shadow
                style: Text.Raised
                styleColor: "#00000020"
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
                    text: notification?.appName ?? "System"
                    font.family: "JetBrainsMono Nerd Font"
                    font.pixelSize: 12
                    font.weight: Font.DemiBold
                    color: themeColors.primary
                    elide: Text.ElideRight
                    
                    // Subtle glow effect for app name
                    style: Text.Raised
                    styleColor: themeColors.primary + "30"
                }
                
                Rectangle {
                    Layout.preferredWidth: 60
                    Layout.preferredHeight: 20
                    radius: 10
                    color: themeColors.surface_container + "20"
                    border.color: themeColors.primary
                    border.width: 1
                    
                    Text {
                        anchors.centerIn: parent
                        text: "now"
                        font.family: "JetBrainsMono Nerd Font"
                        font.pixelSize: 9
                        font.weight: Font.Medium
                        color: themeColors.on_surface
                    }
                }
            }
            
            // Title with enhanced typography
            Text {
                Layout.fillWidth: true
                text: notification?.summary ?? ""
                font.family: "JetBrainsMono Nerd Font"
                font.pixelSize: 16
                font.weight: Font.Bold
                color: themeColors.on_surface
                wrapMode: Text.WordWrap
                maximumLineCount: 2
                elide: Text.ElideRight
                visible: text.length > 0
                lineHeight: 1.2
                
                // Premium text rendering
                style: Text.Raised
                styleColor: "#00000010"
            }
            
            // Body with elegant styling
            Text {
                Layout.fillWidth: true
                text: notification?.body ?? ""
                font.family: "JetBrainsMono Nerd Font"
                font.pixelSize: 13
                color: themeColors.on_surface
                opacity: 0.9
                wrapMode: Text.WordWrap
                maximumLineCount: 4
                elide: Text.ElideRight
                visible: text.length > 0
                lineHeight: 1.4
                
                // Subtle text enhancement
            }
            
            // Action buttons
            RowLayout {
                Layout.fillWidth: true
                spacing: 8
                visible: notification?.actions?.length > 0
                
                Repeater {
                    model: notification?.actions ?? []
                    
                    Button {
                        Layout.preferredHeight: 36
                        text: modelData.label
                        font.family: "JetBrainsMono Nerd Font"
                        font.pixelSize: 11
                        font.weight: Font.Medium
                        
                        background: Rectangle {
                            radius: 18
                            
                            gradient: Gradient {
                                GradientStop { 
                                    position: 0.0
                                    color: parent.pressed ? 
                                        themeColors.primary + "30" :
                                        parent.hovered ? 
                                            themeColors.primary + "20" :
                                            themeColors.surface_container
                                }
                                GradientStop { 
                                    position: 1.0
                                    color: parent.pressed ?
                                        themeColors.primary + "20" :
                                        parent.hovered ?
                                            themeColors.primary + "10" :
                                            themeColors.surface_container
                                }
                            }
                            
                            border.color: parent.hovered ? themeColors.primary : themeColors.outline
                            border.width: parent.hovered ? 1.5 : 1
                            
                            // Inner highlight
                            Rectangle {
                                anchors.fill: parent
                                anchors.margins: 1
                                radius: parent.radius - 1
                                color: "transparent"
                                border.color: themeColors.surface + "30"
                                border.width: 1
                                opacity: parent.parent.hovered ? 0.8 : 0.3
                            }
                            
                            Behavior on border.width {
                                NumberAnimation { duration: 150 }
                            }
                        }
                        
                        contentItem: Text {
                            text: parent.text
                            font: parent.font
                            color: parent.hovered ? themeColors.primary : themeColors.on_surface
                            horizontalAlignment: Text.AlignHCenter
                            verticalAlignment: Text.AlignVCenter
                            
                            style: Text.Raised
                            styleColor: "#00000015"
                            
                            Behavior on color {
                                ColorAnimation { duration: 150 }
                            }
                        }
                        
                        // Scale animation on press
                        transform: Scale {
                            origin.x: parent.width / 2
                            origin.y: parent.height / 2
                            xScale: parent.pressed ? 0.95 : 1.0
                            yScale: parent.pressed ? 0.95 : 1.0
                            
                            Behavior on xScale { NumberAnimation { duration: 100 } }
                            Behavior on yScale { NumberAnimation { duration: 100 } }
                        }
                        
                        onClicked: {
                            actionTriggered(notification.id, modelData.id)
                        }
                    }
                }
            }
        }
        
        // Premium dismiss button with sophisticated styling
        Button {
            Layout.preferredWidth: 40
            Layout.preferredHeight: 40
            Layout.alignment: Qt.AlignTop
            z: 10  // Ensure button is above MouseArea
            
            text: "✕"
            font.family: "JetBrainsMono Nerd Font"
            font.pixelSize: 14
            font.weight: Font.ExtraBold
            
            background: Rectangle {
                radius: 20
                
                gradient: Gradient {
                    GradientStop { 
                        position: 0.0
                        color: parent.pressed ?
                            "#ffb4ab40" :
                            parent.hovered ? 
                                "#ffb4ab30" :
                                "transparent"
                    }
                    GradientStop { 
                        position: 1.0
                        color: parent.pressed ?
                            "#ffb4ab30" :
                            parent.hovered ?
                                "#ffb4ab20" :
                                "transparent"
                    }
                }
                
                border.color: parent.hovered ? 
                    "#ffb4ab" :
                    themeColors.outline
                border.width: parent.hovered ? 2 : 1
                opacity: parent.hovered ? 1.0 : 0.6
                
                // Inner glow for hover state
                Rectangle {
                    visible: parent.parent.hovered
                    anchors.fill: parent
                    anchors.margins: 2
                    radius: parent.radius - 2
                    color: "transparent"
                    border.color: "#ffb4ab"
                    border.width: 1
                    opacity: 0.5
                }
                
                Behavior on opacity { NumberAnimation { duration: 200 } }
                Behavior on border.width { NumberAnimation { duration: 150 } }
            }
            
            contentItem: Text {
                text: parent.text
                font: parent.font
                color: parent.pressed ?
                    "#65001a" :
                    parent.hovered ? 
                        "#ffb4ab" :
                        themeColors.on_surface
                opacity: parent.hovered ? 1.0 : 0.7
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter
                
                // Premium text styling
                style: Text.Raised
                styleColor: parent.parent.hovered ? 
                    "#ffb4ab20" :
                    "#00000020"
                
                Behavior on color { ColorAnimation { duration: 200 } }
                Behavior on opacity { NumberAnimation { duration: 200 } }
            }
            
            // Scale and rotation animation
            transform: [
                Scale {
                    origin.x: 20; origin.y: 20
                    xScale: parent.pressed ? 0.9 : parent.hovered ? 1.1 : 1.0
                    yScale: parent.pressed ? 0.9 : parent.hovered ? 1.1 : 1.0
                    
                    Behavior on xScale { NumberAnimation { duration: 150; easing.type: Easing.OutBack } }
                    Behavior on yScale { NumberAnimation { duration: 150; easing.type: Easing.OutBack } }
                },
                Rotation {
                    origin.x: 20; origin.y: 20
                    angle: parent.hovered ? 90 : 0
                    
                    Behavior on angle { NumberAnimation { duration: 250; easing.type: Easing.OutCubic } }
                }
            ]
            
            onClicked: {
                console.log("NotificationCard dismiss button clicked")
                console.log("Notification object type:", typeof notification)
                console.log("Notification object keys:", notification ? Object.keys(notification) : "null")
                
                // Use singleton service to remove notification directly
                if (notification) {
                    console.log("Calling Notifs.remove() for notification:", notification.summary)
                    try {
                        Notifs.remove(notification)
                    } catch (e) {
                        console.log("ERROR in Notifs.remove():", e)
                    }
                } else {
                    console.log("ERROR: notification is null in NotificationCard")
                }
            }
        }
    }
    
    // Mouse area for card interaction (excluding dismiss button area)
    MouseArea {
        anchors.fill: parent
        anchors.rightMargin: 50 // Exclude larger dismiss button area
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton
        z: 1  // Below dismiss button
        
        onEntered: notificationCard.hovered = true
        onExited: notificationCard.hovered = false
        onPressed: notificationCard.pressed = true
        onReleased: notificationCard.pressed = false
        
        onClicked: {
            console.log("NotificationCard clicked (not dismiss button) - this should NOT capture dismiss clicks")
            // Card click functionality can be added here if needed
        }
    }
    
    // Premium entry animation with bounce effect
    ParallelAnimation {
        id: entryAnimation
        
        PropertyAnimation {
            target: notificationCard
            property: "x"
            from: 450
            to: 0
            duration: 400
            easing.type: Easing.OutBack
            easing.overshoot: 1.2
        }
        
        PropertyAnimation {
            target: notificationCard
            property: "opacity"
            from: 0
            to: 1
            duration: 300
            easing.type: Easing.OutCubic
        }
        
        SequentialAnimation {
            PropertyAnimation {
                target: notificationCard
                property: "scale"
                from: 0.8
                to: 1.05
                duration: 200
                easing.type: Easing.OutBack
            }
            PropertyAnimation {
                target: notificationCard
                property: "scale"
                from: 1.05
                to: 1.0
                duration: 150
                easing.type: Easing.OutCubic
            }
        }
    }
    
    // Elegant dismiss animation with sophisticated easing
    SequentialAnimation {
        id: dismissAnimation
        
        ParallelAnimation {
            PropertyAnimation {
                target: notificationCard
                property: "opacity"
                to: 0
                duration: 250
                easing.type: Easing.InCubic
            }
            PropertyAnimation {
                target: notificationCard
                property: "x"
                to: 450
                duration: 300
                easing.type: Easing.InBack
                easing.overshoot: 1.1
            }
            PropertyAnimation {
                target: notificationCard
                property: "scale"
                to: 0.9
                duration: 250
                easing.type: Easing.InCubic
            }
        }
        
        PropertyAnimation {
            target: notificationCard
            property: "height"
            to: 0
            duration: 200
            easing.type: Easing.InOutCubic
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
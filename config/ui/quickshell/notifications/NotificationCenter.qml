import QtQuick
import QtQuick.Layouts
import QtQuick.Controls

/*
 * NotificationCenter.qml - Main notification panel/sidebar
 * 
 * This is the main notification center that displays:
 * - Active notifications in a scrollable list
 * - Clear all button
 * - Notification count indicator
 * - Future: History view, search, settings
 * 
 * THEMING: Fully integrated with matugen ThemeColors.qml for real-time theming
 * ARCHITECTURE: Slide-out panel with smooth animations
 */

Rectangle {
    id: notificationCenter
    
    // Import dynamic theme colors - updates in real-time via matugen
    ThemeColors {
        id: themeColors
    }
    
    // Notification model for data management
    NotificationModel {
        id: notificationModel
    }
    
    // Panel properties
    property bool visible: false
    property bool expanded: false
    property int animationDuration: 300
    
    // Panel dimensions
    width: 400
    height: parent.height
    
    // Position (slide from right)
    x: visible ? parent.width - width : parent.width
    y: 0
    
    // Material Design 3 styling
    color: themeColors.surface
    
    // Smooth slide animation
    Behavior on x {
        NumberAnimation {
            duration: notificationCenter.animationDuration
            easing.type: Easing.OutCubic
        }
    }
    
    // Drop shadow effect
    Rectangle {
        anchors.fill: parent
        anchors.leftMargin: -8
        color: "transparent"
        border.color: themeColors.outline
        border.width: 1
        opacity: 0.3
        radius: 0
        z: -1
        
        // Shadow gradient
        LinearGradient {
            anchors.fill: parent
            start: Qt.point(0, 0)
            end: Qt.point(8, 0)
            gradient: Gradient {
                GradientStop { position: 0; color: "#00000030" }
                GradientStop { position: 1; color: "transparent" }
            }
        }
    }
    
    // Main content layout
    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 16
        spacing: 16
        
        // Header section
        RowLayout {
            Layout.fillWidth: true
            spacing: 12
            
            // Title
            Text {
                Layout.fillWidth: true
                text: "Notifications"
                font.family: "JetBrainsMono Nerd Font"
                font.pixelSize: 20
                font.weight: Font.Bold
                color: themeColors.on_surface
            }
            
            // Notification count badge
            Rectangle {
                Layout.preferredWidth: 32
                Layout.preferredHeight: 20
                radius: 10
                color: notificationModel.unreadCount > 0 ? themeColors.primary : themeColors.surface_container
                visible: notificationModel.activeNotifications.length > 0
                
                Text {
                    anchors.centerIn: parent
                    text: notificationModel.activeNotifications.length.toString()
                    font.family: "JetBrainsMono Nerd Font"
                    font.pixelSize: 11
                    font.weight: Font.Bold
                    color: notificationModel.unreadCount > 0 ? themeColors.on_primary : themeColors.on_surface
                }
            }
            
            // Clear all button
            Button {
                Layout.preferredWidth: 80
                Layout.preferredHeight: 32
                text: "Clear All"
                font.family: "JetBrainsMono Nerd Font"
                font.pixelSize: 11
                enabled: notificationModel.activeNotifications.length > 0
                
                background: Rectangle {
                    radius: 16
                    color: parent.enabled ? 
                        (parent.hovered ? themeColors.primary + "20" : themeColors.surface_container) :
                        themeColors.surface_container
                    border.color: themeColors.outline
                    border.width: 1
                    opacity: parent.enabled ? 1.0 : 0.5
                }
                
                contentItem: Text {
                    text: parent.text
                    font: parent.font
                    color: parent.enabled ? themeColors.primary : themeColors.on_surface
                    opacity: parent.enabled ? 1.0 : 0.5
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                }
                
                onClicked: {
                    notificationModel.clearAllActive()
                }
            }
        }
        
        // Separator
        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: 1
            color: themeColors.outline
            opacity: 0.3
        }
        
        // Notifications list
        ScrollView {
            Layout.fillWidth: true
            Layout.fillHeight: true
            
            clip: true
            
            // Custom scrollbar styling
            ScrollBar.vertical: ScrollBar {
                policy: ScrollBar.AsNeeded
                width: 8
                
                background: Rectangle {
                    color: themeColors.surface_container
                    radius: 4
                }
                
                contentItem: Rectangle {
                    color: themeColors.outline
                    radius: 4
                }
            }
            
            // Notifications list view
            ListView {
                id: notificationsList
                
                model: notificationModel.activeNotifications
                spacing: 12
                
                // Empty state
                Rectangle {
                    visible: notificationModel.activeNotifications.length === 0
                    anchors.centerIn: parent
                    width: parent.width - 32
                    height: 120
                    color: "transparent"
                    
                    ColumnLayout {
                        anchors.centerIn: parent
                        spacing: 8
                        
                        Text {
                            Layout.alignment: Qt.AlignHCenter
                            text: "🔔"
                            font.pixelSize: 32
                            opacity: 0.5
                        }
                        
                        Text {
                            Layout.alignment: Qt.AlignHCenter
                            text: "No notifications"
                            font.family: "JetBrainsMono Nerd Font"
                            font.pixelSize: 14
                            color: themeColors.on_surface
                            opacity: 0.7
                        }
                        
                        Text {
                            Layout.alignment: Qt.AlignHCenter
                            text: "You're all caught up!"
                            font.family: "JetBrainsMono Nerd Font"
                            font.pixelSize: 11
                            color: themeColors.on_surface
                            opacity: 0.5
                        }
                    }
                }
                
                // Notification delegate
                delegate: NotificationCard {
                    width: notificationsList.width
                    notification: modelData
                    themeColors: notificationCenter.themeColors
                    
                    // Handle notification interactions
                    onDismissed: function(notificationId) {
                        notificationModel.dismissNotification(notificationId)
                    }
                    
                    onActionTriggered: function(notificationId, actionId) {
                        console.log("Action triggered:", actionId, "for notification:", notificationId)
                        // Future: Handle action button clicks
                        // This would integrate with D-Bus to send action responses
                    }
                    
                    onClicked: function(notificationId) {
                        notificationModel.markAsRead(notificationId)
                        console.log("Notification clicked:", notificationId)
                    }
                    
                    // Remove animation when dismissed
                    ListView.onRemove: SequentialAnimation {
                        PropertyAnimation {
                            target: this
                            property: "opacity"
                            to: 0
                            duration: 200
                        }
                        PropertyAnimation {
                            target: this
                            property: "height"
                            to: 0
                            duration: 150
                        }
                    }
                    
                    // Add animation when added
                    ListView.onAdd: SequentialAnimation {
                        PropertyAnimation {
                            target: this
                            property: "x"
                            from: 400
                            to: 0
                            duration: 300
                            easing.type: Easing.OutCubic
                        }
                    }
                }
            }
        }
        
        // Footer section (future: settings, history buttons)
        RowLayout {
            Layout.fillWidth: true
            spacing: 8
            visible: false // Hidden for now - future feature
            
            Button {
                Layout.fillWidth: true
                text: "History"
                font.family: "JetBrainsMono Nerd Font"
                font.pixelSize: 11
                // Implementation for history view
            }
            
            Button {
                Layout.fillWidth: true  
                text: "Settings"
                font.family: "JetBrainsMono Nerd Font"
                font.pixelSize: 11
                // Implementation for notification settings
            }
        }
    }
    
    // Public API methods
    function show() {
        visible = true
        expanded = true
    }
    
    function hide() {
        visible = false
        expanded = false
    }
    
    function toggle() {
        if (visible) {
            hide()
        } else {
            show()
        }
    }
    
    function addTestNotification() {
        notificationModel.addTestNotification()
    }
    
    // Component initialization  
    Component.onCompleted: {
        console.log("NotificationCenter initialized")
        
        // Connect to notification model signals
        notificationModel.notificationAdded.connect(function(notification) {
            console.log("New notification:", notification.title)
        })
        
        notificationModel.unreadCountChanged.connect(function(count) {
            console.log("Unread count changed:", count)
        })
        
        // Add test notifications in debug mode
        if (Qt.application.arguments.includes("--notification-debug")) {
            // Delay to ensure UI is ready
            Qt.callLater(() => {
                addTestNotification()
                addTestNotification()
            })
        }
    }
}
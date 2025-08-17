import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import Quickshell
import "../services"

/*
 * NotificationPopup.qml - Temporary notification popup for top center of active screen
 * 
 * CURRENT ARCHITECTURE: Listens to Notifs singleton for new notifications
 * - Connections to Notifs.onListChanged automatically shows newest notification
 * - Dismiss button calls Notifs.remove() and hidePopup() simultaneously
 * - Mouse area excludes dismiss button (anchors.rightMargin: 50)
 * - Card click opens NotificationCenter via signal emission
 * 
 * FEATURES:
 * - Auto-positioned at top center of primary screen (exclusiveZone: 0)
 * - Smart display duration based on notification urgency and content length
 * - Auto-dismiss timer with configurable timeout (5-10 seconds)
 * - Entry animations with fade and scale effects (OutBack easing)
 * - Exit animation with cleanup (resets opacity and scale)
 * - Urgency indicator bar for critical notifications (left edge)
 * 
 * INTERACTION:
 * - Dismiss (×): Removes from Notifs service AND hides popup
 * - Card click: Opens notification center sidebar
 * - Auto-dismiss: Timer-based cleanup after display duration
 * - Multiple notification queue: Shows newest when current expires
 * 
 * THEMING: Fully integrated with matugen ThemeColors.qml for real-time theming
 * - Primary color accents and Material Design 3 elevation shadows
 * - Error color (#ffb4ab) for critical urgency indicators
 * - Smooth color transitions and consistent typography
 */

PanelWindow {
    id: notificationPopup
    
    // Import dynamic theme colors - will be passed from parent
    property var themeColors: null
    
    // Notification data - using QuickShell Notification object
    property var notification: null
    property bool popupVisible: false
    property int displayDuration: 5000 // 5 seconds default
    
    // Screen positioning - floating overlay at top center
    anchors {
        top: true
        bottom: false
        left: false
        right: false
    }
    
    // Float as overlay without affecting other windows
    exclusiveZone: 0 // Don't reserve space for this window
    
    // Top center positioning using margins
    margins {
        top: 60 // Space below the top bar
        left: 100 // Fixed left margin for now
        right: 100 // Fixed right margin for now
    }
    
    implicitWidth: 420
    implicitHeight: Math.max(140, contentColumn.height + 40)
    
    // Initially hidden
    color: "transparent"
    visible: popupVisible && notification !== null
    
    // Premium notification card with glass morphism effect
    Rectangle {
        id: popupCard
        anchors.fill: parent
        
        // Sophisticated gradient background
        gradient: Gradient {
            orientation: Gradient.Vertical
            GradientStop { position: 0.0; color: themeColors.surface_container + "F0" }
            GradientStop { position: 0.3; color: themeColors.surface_container + "E8" }
            GradientStop { position: 1.0; color: themeColors.surface_container || themeColors.surface + "E0" }
        }
        
        radius: 24
        
        // Glass morphism border effect
        border.color: themeColors.on_surface + "20"
        border.width: 1
        
        // Multi-layered premium shadow system
        Rectangle {
            anchors.fill: parent
            anchors.margins: -2
            radius: parent.radius + 2
            color: "transparent"
            border.color: themeColors.outline
            border.width: 1
            opacity: 0.4
            z: -1
        }
        
        // Deep shadow layer
        Rectangle {
            anchors.fill: parent
            anchors.margins: -6
            radius: parent.radius + 6
            color: themeColors.shadow || "#00000020"
            opacity: 0.3
            z: -2
        }
        
        // Ambient glow
        Rectangle {
            anchors.fill: parent
            anchors.margins: -8
            radius: parent.radius + 8
            color: "transparent"
            border.color: themeColors.primary + "15"
            border.width: 3
            opacity: 0.8
            z: -3
            
            // Subtle glow pulse
            SequentialAnimation on opacity {
                running: popupVisible
                loops: Animation.Infinite
                
                NumberAnimation { from: 0.8; to: 0.4; duration: 2000; easing.type: Easing.InOutSine }
                NumberAnimation { from: 0.4; to: 0.8; duration: 2000; easing.type: Easing.InOutSine }
            }
        }
        
        // Premium urgency indicator with animation
        Rectangle {
            visible: notification?.urgency === 2 // Critical urgency
            width: 8
            height: parent.height * 0.9
            anchors.left: parent.left
            anchors.leftMargin: 0
            anchors.verticalCenter: parent.verticalCenter
            radius: 4
            
            gradient: Gradient {
                orientation: Gradient.Vertical
                GradientStop { position: 0.0; color: "#ffb4ab" }
                GradientStop { position: 0.5; color: "#ffb4ab80" }
                GradientStop { position: 1.0; color: "#ffb4ab" }
            }
            
            border.color: "#65001a"
            border.width: 1
            
            // Intense pulse for critical notifications
            SequentialAnimation on width {
                running: notification?.urgency === 2
                loops: Animation.Infinite
                
                NumberAnimation { from: 8; to: 12; duration: 500; easing.type: Easing.InOutSine }
                NumberAnimation { from: 12; to: 8; duration: 500; easing.type: Easing.InOutSine }
            }
        }
        
        // Main content
        RowLayout {
            id: mainRow
            anchors.fill: parent
            anchors.margins: 20
            spacing: 16
            
            // Premium app icon with stunning effects
            Rectangle {
                Layout.preferredWidth: 64
                Layout.preferredHeight: 64
                Layout.alignment: Qt.AlignTop
                radius: 20
                
                // Radial gradient background
                gradient: Gradient {
                    GradientStop { position: 0.0; color: themeColors.primary + "30" }
                    GradientStop { position: 0.6; color: themeColors.surface_container + "25" }
                    GradientStop { position: 1.0; color: themeColors.surface + "20" }
                }
                
                // Sophisticated border system
                border.color: themeColors.primary + "60"
                border.width: 2
                
                // Inner glow ring
                Rectangle {
                    anchors.fill: parent
                    anchors.margins: 3
                    radius: parent.radius - 3
                    color: "transparent"
                    border.color: themeColors.surface + "80"
                    border.width: 2
                }
                
                // App icon text with premium styling
                Text {
                    anchors.centerIn: parent
                    text: notification?.appName?.charAt(0)?.toUpperCase() ?? "🔔"
                    font.family: "JetBrainsMono Nerd Font"
                    font.pixelSize: 28
                    font.weight: Font.ExtraBold
                    color: themeColors.primary
                    
                    // Advanced text rendering
                    style: Text.Raised
                    styleColor: themeColors.primary + "40"
                }
                
                // Subtle rotation animation
                RotationAnimation on rotation {
                    from: 0
                    to: 360
                    duration: 20000
                    loops: Animation.Infinite
                    running: popupVisible
                }
            }
            
            // Content column
            ColumnLayout {
                id: contentColumn
                Layout.fillWidth: true
                Layout.alignment: Qt.AlignTop
                spacing: 6
                
                // App name with elegant badge
                Rectangle {
                    Layout.preferredHeight: 28
                    Layout.preferredWidth: Math.min(appNameText.implicitWidth + 16, 200)
                    radius: 14
                    
                    color: themeColors.surface_container + "25"
                    
                    border.color: themeColors.primary
                    border.width: 1
                    
                    Text {
                        id: appNameText
                        anchors.centerIn: parent
                        text: notification?.appName ?? "System"
                        font.family: "JetBrainsMono Nerd Font"
                        font.pixelSize: 12
                        font.weight: Font.Bold
                        color: themeColors.on_surface
                        elide: Text.ElideRight
                        
                        style: Text.Raised
                        styleColor: themeColors.primary + "30"
                    }
                }
                
                // Title/Summary with premium typography
                Text {
                    Layout.fillWidth: true
                    text: notification?.summary ?? ""
                    font.family: "JetBrainsMono Nerd Font"
                    font.pixelSize: 18
                    font.weight: Font.ExtraBold
                    color: themeColors.on_surface
                    wrapMode: Text.WordWrap
                    maximumLineCount: 2
                    elide: Text.ElideRight
                    visible: text.length > 0
                    lineHeight: 1.2
                    
                    // Premium text effects
                    style: Text.Raised
                    styleColor: themeColors.shadow || "#00000015"
                }
                
                // Body with refined styling
                Text {
                    Layout.fillWidth: true
                    text: notification?.body ?? ""
                    font.family: "JetBrainsMono Nerd Font"
                    font.pixelSize: 14
                    color: themeColors.on_surface_variant || themeColors.on_surface
                    opacity: 0.95
                    wrapMode: Text.WordWrap
                    maximumLineCount: 4
                    elide: Text.ElideRight
                    visible: text.length > 0
                    lineHeight: 1.3
                    
                    // Subtle text enhancement
                }
                
                // Action buttons (if any)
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
                                    themeColors.primary + "30" :
                                    themeColors.surface
                                border.color: themeColors.primary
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
                                console.log("Popup action triggered:", modelData.id)
                                // Future: Handle action button clicks
                            }
                        }
                    }
                }
            }
            
            // Spectacular dismiss button
            Button {
                Layout.preferredWidth: 44
                Layout.preferredHeight: 44
                Layout.alignment: Qt.AlignTop
                
                text: "✕"
                font.family: "JetBrainsMono Nerd Font"
                font.pixelSize: 16
                font.weight: Font.ExtraBold
                
                background: Rectangle {
                    radius: 22
                    
                    // Sophisticated gradient
                    gradient: Gradient {
                        GradientStop { 
                            position: 0.0
                            color: "#ffb4ab40"
                        }
                        GradientStop { 
                            position: 1.0
                            color: "#ffb4ab30"
                        }
                    }
                    
                    border.color: "#ffb4ab"
                    border.width: 1
                    opacity: 0.8
                    
                    // Multi-layer glow system
                    Rectangle {
                        visible: true
                        anchors.fill: parent
                        anchors.margins: 2
                        radius: parent.radius - 2
                        color: "transparent"
                        border.color: "#ffb4ab"
                        border.width: 1
                        opacity: 0.3
                        
                        Rectangle {
                            anchors.fill: parent
                            anchors.margins: 1
                            radius: parent.radius - 1
                            color: "transparent"
                            border.color: themeColors.surface + "60"
                            border.width: 1
                            opacity: 0.8
                        }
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
                    
                    // Premium text effects
                    style: Text.Raised
                    styleColor: parent.parent.hovered ? 
                        "#ffb4ab30" :
                        "#00000030"
                    
                    Behavior on color { ColorAnimation { duration: 200 } }
                    Behavior on opacity { NumberAnimation { duration: 200 } }
                }
                
                // Simple scale effect without transform scope issues
                scale: pressed ? 0.85 : hovered ? 1.15 : 1.0
                rotation: hovered ? 180 : 0
                
                Behavior on scale { NumberAnimation { duration: 200; easing.type: Easing.OutBack } }
                Behavior on rotation { NumberAnimation { duration: 300; easing.type: Easing.OutElastic } }
                
                onClicked: {
                    console.log("NotificationPopup dismiss button clicked")
                    
                    // Remove from Notifs service (will update both popup and panel)
                    if (notification) {
                        console.log("Removing notification from service:", notification.summary)
                        Notifs.remove(notification)
                    }
                    
                    // Hide the popup
                    hidePopup()
                }
            }
        }
        
        // Mouse area for click to show notification center (excluding dismiss button)
        MouseArea {
            anchors.fill: parent
            anchors.rightMargin: 50 // Exclude dismiss button area
            acceptedButtons: Qt.LeftButton
            
            onClicked: {
                console.log("Notification popup clicked - opening notification center")
                hidePopup()
                // Signal to show notification center
                notificationPopup.openNotificationCenter()
            }
        }
    }
    
    // Auto-dismiss timer
    Timer {
        id: dismissTimer
        interval: displayDuration
        repeat: false
        
        onTriggered: {
            hidePopup()
        }
    }
    
    // Spectacular entry animation with bounce and glow
    ParallelAnimation {
        id: entryAnimation
        
        // Fade in with sophisticated curve
        PropertyAnimation {
            target: popupCard
            property: "opacity"
            from: 0.0
            to: 1.0
            duration: 400
            easing.type: Easing.OutQuart
        }
        
        // Dramatic scale entrance
        SequentialAnimation {
            PropertyAnimation {
                target: popupCard
                property: "scale"
                from: 0.3
                to: 1.15
                duration: 300
                easing.type: Easing.OutBack
                easing.overshoot: 1.8
            }
            PropertyAnimation {
                target: popupCard
                property: "scale"
                from: 1.15
                to: 1.0
                duration: 200
                easing.type: Easing.OutElastic
                easing.amplitude: 1.3
            }
        }
        
        // Y-axis entrance (drop from above)
        PropertyAnimation {
            target: popupCard
            property: "y"
            from: -popupCard.height
            to: 0
            duration: 500
            easing.type: Easing.OutBounce
        }
        
        // Rotation entrance
        PropertyAnimation {
            target: popupCard
            property: "rotation"
            from: -15
            to: 0
            duration: 400
            easing.type: Easing.OutBack
        }
    }
    
    // Scale animation for entry (separate for easier control)
    PropertyAnimation {
        id: scaleEntryAnimation
        target: popupCard
        property: "scale"
        from: 0.85
        to: 1.0
        duration: 350
        easing.type: Easing.OutElastic
        easing.amplitude: 1.2
    }
    
    // Magnificent exit animation with style
    ParallelAnimation {
        id: exitAnimation
        
        // Fade out with elegance
        PropertyAnimation {
            target: popupCard
            property: "opacity"
            from: 1.0
            to: 0.0
            duration: 300
            easing.type: Easing.InQuart
        }
        
        // Scale down dramatically
        PropertyAnimation {
            target: popupCard
            property: "scale"
            from: 1.0
            to: 0.7
            duration: 280
            easing.type: Easing.InBack
            easing.overshoot: 1.2
        }
        
        // Slide up and away
        PropertyAnimation {
            target: popupCard
            property: "y"
            from: 0
            to: -popupCard.height * 0.5
            duration: 300
            easing.type: Easing.InQuart
        }
        
        // Rotation exit
        PropertyAnimation {
            target: popupCard
            property: "rotation"
            from: 0
            to: 10
            duration: 280
            easing.type: Easing.InBack
        }
        
        onFinished: {
            // Reset all properties for next notification
            notificationPopup.popupVisible = false
            notificationPopup.notification = null
            popupCard.scale = 1.0
            popupCard.opacity = 1.0
            popupCard.rotation = 0
            popupCard.y = 0
        }
    }
    
    // Signals
    signal openNotificationCenter()
    
    // Public API methods
    function showNotification(notificationData) {
        console.log("NotificationPopup.showNotification called")
        notification = notificationData
        
        // Set display duration based on urgency and content length
        if (notification?.urgency === 2) { // Critical
            displayDuration = 10000 // 10 seconds for critical
        } else if (notification?.body?.length > 100) {
            displayDuration = 7000 // 7 seconds for long messages
        } else {
            displayDuration = 5000 // 5 seconds default
        }
        
        // Show the popup
        popupVisible = true
        
        // Play entry animations
        entryAnimation.start()
        scaleEntryAnimation.start()
        
        // Start auto-dismiss timer
        dismissTimer.restart()
        
        console.log("Popup displayed for", displayDuration / 1000, "seconds")
    }
    
    function hidePopup() {
        console.log("NotificationPopup.hidePopup called")
        dismissTimer.stop()
        exitAnimation.start()
    }
    
    // Listen for new notifications from singleton service
    Connections {
        target: Notifs
        function onListChanged() {
            // Show popup for newest notification
            if (Notifs.list.length > 0 && !popupVisible) {
                var newestNotif = Notifs.list[Notifs.list.length - 1]
                if (newestNotif && !newestNotif.expired) {
                    showNotification(newestNotif)
                }
            }
        }
    }
    
    // Component initialization
    Component.onCompleted: {
        console.log("NotificationPopup initialized with singleton service")
        popupVisible = false
        notification = null
    }
}
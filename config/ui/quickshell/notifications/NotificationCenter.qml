import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import Quickshell
import "../services"

/*
 * NotificationCenter.qml - Main notification panel/sidebar
 * 
 * CURRENT ARCHITECTURE: Uses Notifs singleton for centralized notification management
 * - Direct binding to Notifs.list for real-time updates
 * - No custom models or signal handling needed
 * - Individual dismiss via Notifs.remove() calls in NotificationCard
 * - Bulk clear via Notifs.clearAll() function
 * 
 * FEATURES:
 * - Slide-out panel with smooth animations (exclusiveZone: 0 for overlay mode)
 * - ScrollView with custom Material Design 3 scrollbar styling
 * - Real-time notification count badge with primary color theming
 * - Empty state with friendly messaging when no notifications
 * - Debug button for troubleshooting notification list state
 * 
 * THEMING: Fully integrated with matugen ThemeColors.qml for real-time theming
 * - All colors update automatically when wallpaper changes
 * - Material Design 3 color scheme with proper contrast ratios
 * - Consistent button styling and hover states
 */

PanelWindow {
    id: notificationCenter
    
    // Import dynamic theme colors - updates in real-time via matugen
    property var themeColors: null
    
    // Direct access to Notifs singleton - no external properties needed
    
    // Panel properties
    property bool panelVisible: false
    property bool expanded: false
    property int animationDuration: 300
    property bool mouseInside: false
    
    // QuickShell PanelWindow configuration - positioned from top to middle
    anchors {
        top: true
        right: true
    }
    
    // Float as overlay without affecting other windows
    exclusiveZone: 0 // Don't reserve space for this window
    
    margins {
        top: 48  // Start just below the bar (32px + 8px margin + 8px gap)
        right: panelVisible ? 8 : -370  // Hide completely off-screen when not visible
    }
    
    implicitWidth: 360  // Slightly smaller for better proportions
    
    // Height from top to middle of screen (approximately 50% of screen height)  
    property int maxPanelHeight: 400  // Fixed height for now
    implicitHeight: maxPanelHeight
    color: "transparent"  // Let the child rectangle handle the background
    
    // Auto-hide timer (6 seconds when mouse not hovering)
    Timer {
        id: autoHideTimer
        interval: 6000  // 6 seconds
        running: false
        repeat: false
        onTriggered: {
            if (!mouseInside && panelVisible) {
                console.log("Auto-hiding notification panel after 6 seconds")
                hide()
            }
        }
    }
    
    // Mouse area to track mouse presence
    MouseArea {
        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.NoButton  // Don't capture clicks, just track mouse
        
        onEntered: {
            mouseInside = true
            autoHideTimer.stop()
            console.log("Mouse entered notification panel - stopping auto-hide timer")
        }
        
        onExited: {
            mouseInside = false
            if (panelVisible) {
                autoHideTimer.restart()
                console.log("Mouse exited notification panel - starting 6 second auto-hide timer")
            }
        }
    }
    
    // Main panel background with consistent styling
    Rectangle {
        anchors.fill: parent
        color: themeColors.background
        border.color: themeColors.outline
        border.width: 1
        radius: 6  // Matching the bar's radius for consistency
        
        // Premium gradient background overlay matching bar style
        gradient: Gradient {
            orientation: Gradient.Vertical
            GradientStop { position: 0.0; color: themeColors.surface_container }
            GradientStop { position: 1.0; color: themeColors.surface }
        }
    }
    
    // Smooth slide animation matching bar timing
    Behavior on margins.right {
        NumberAnimation {
            duration: 250
            easing.type: Easing.OutCubic
        }
    }
    
    // Accent border on left edge - consistent with bar styling
    Rectangle {
        width: 3
        anchors.left: parent.left
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        anchors.margins: 1  // Inside the main border
        
        color: themeColors.primary
        radius: 2  // Slightly rounded to match overall theme
        
        opacity: panelVisible ? 1.0 : 0.0
        Behavior on opacity {
            NumberAnimation { duration: animationDuration; easing.type: Easing.OutCubic }
        }
    }
    
    // Main content layout with consistent spacing
    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 12  // Slightly smaller margins for better proportions
        spacing: 8
        
        // Header section matching bar styling
        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: 48  // More compact header
            
            color: themeColors.surface_container
            border.color: themeColors.outline
            border.width: 1
            radius: 4  // Consistent with bar widgets
            
            RowLayout {
                anchors.fill: parent
                anchors.margins: 12
                spacing: 8
                
                // Title with icon - compact styling
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 6
                    
                    Text {
                        text: "🔔"
                        font.pixelSize: 16  // Smaller icon
                        opacity: 0.8
                    }
                    
                    Text {
                        Layout.fillWidth: true
                        text: "Notifications"
                        font.family: "JetBrainsMono Nerd Font"
                        font.pixelSize: 14  // More compact
                        font.weight: Font.Bold
                        color: themeColors.on_surface
                    }
                }
                
                // Notification count badge - compact design
                Rectangle {
                    Layout.preferredWidth: 32
                    Layout.preferredHeight: 20
                    radius: 4
                    visible: Notifs.list.length > 0
                    
                    color: themeColors.primary
                    border.color: themeColors.outline
                    border.width: 1
                    
                    Text {
                        anchors.centerIn: parent
                        text: Notifs.list.length > 99 ? "99+" : Notifs.list.length.toString()
                        font.family: "JetBrainsMono Nerd Font"
                        font.pixelSize: 10
                        font.weight: Font.Bold
                        color: themeColors.on_primary
                    }
                }
            }
        }
        
        // Action buttons row - compact design
        RowLayout {
            Layout.fillWidth: true
            spacing: 8
            
            // Debug button - compact
            Button {
                Layout.preferredWidth: 60
                Layout.preferredHeight: 24
                text: "Debug"
                font.family: "JetBrainsMono Nerd Font"
                font.pixelSize: 10
                
                background: Rectangle {
                    radius: 4
                    color: parent.hovered ? themeColors.primary + "20" : themeColors.surface_container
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
                    console.log("=== NOTIFICATION DEBUG ===")
                    console.log("Notifs singleton available:", typeof Notifs !== "undefined")
                    console.log("Current notification count:", Notifs.list.length)
                    console.log("Notifications:", JSON.stringify(Notifs.list.map(n => ({
                        summary: n.summary,
                        appName: n.appName,
                        expired: n.expired
                    }))))
                    console.log("ListView delegate count:", notificationsList.count)
                    console.log("=== END DEBUG ===")
                }
            }
            
            // Clear all button - compact
            Button {
                Layout.preferredWidth: 70
                Layout.preferredHeight: 24
                text: "Clear All"
                font.family: "JetBrainsMono Nerd Font"
                font.pixelSize: 10
                enabled: Notifs.list.length > 0
                
                background: Rectangle {
                    radius: 4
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
                    // Use singleton service to clear all (caelestia pattern)
                    console.log("Clear All clicked - using Notifs.clearAll()")
                    Notifs.clearAll()
                }
            }
        }
        
        // Simple separator
        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: 1
            color: themeColors.outline
            opacity: 0.5
        }
        
        // Notifications list
        ScrollView {
            Layout.fillWidth: true
            Layout.fillHeight: true
            
            clip: true
            
            // Simple scrollbar matching bar theme
            ScrollBar.vertical: ScrollBar {
                policy: ScrollBar.AsNeeded
                width: 8
                
                background: Rectangle {
                    color: themeColors.surface_container
                    radius: 4
                    border.color: themeColors.outline
                    border.width: 1
                    opacity: 0.3
                }
                
                contentItem: Rectangle {
                    radius: 3
                    color: themeColors.primary + "60"
                }
            }
            
            // Notifications list view
            ListView {
                id: notificationsList
                
                model: Notifs.list
                spacing: 6  // More compact spacing
                
                // Empty state
                Rectangle {
                    visible: Notifs.list.length === 0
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
                    notification: modelData  // Pass entire wrapper object (has both wrapper props and .notification)
                    themeColors: notificationCenter.themeColors
                    
                    Component.onCompleted: {
                        console.log("NotificationCard created with modelData:", modelData)
                        console.log("modelData type:", typeof modelData)
                        if (modelData) {
                            console.log("modelData properties:", Object.getOwnPropertyNames(modelData))
                        }
                    }
                    
                    // Individual dismiss handled by NotificationCard -> Notifs.remove() direct calls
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
        console.log("Show function called")
        panelVisible = true
        expanded = true
        
        // Start auto-hide timer if mouse is not inside
        if (!mouseInside) {
            autoHideTimer.restart()
            console.log("Started 6 second auto-hide timer")
        }
        
        console.log("Panel should now be visible. panelVisible =", panelVisible)
    }
    
    function hide() {
        console.log("Hide function called")
        panelVisible = false
        expanded = false
        autoHideTimer.stop()  // Stop the auto-hide timer
        console.log("Panel should now be hidden. panelVisible =", panelVisible)
    }
    
    function toggle() {
        console.log("Toggle called! Current panelVisible:", panelVisible)
        if (panelVisible) {
            console.log("Hiding panel...")
            hide()
        } else {
            console.log("Showing panel...")
            show()
        }
    }
    
    // Component initialization  
    Component.onCompleted: {
        console.log("NotificationCenter initialized with Notifs singleton")
        console.log("Initial notification count:", Notifs.list.length)
    }
}
import QtQuick
import Quickshell

/*
 * NotificationModel.qml - Core notification data management
 * 
 * This component manages notification data, history, and persistence.
 * It provides the foundation for the notification system with:
 * - In-memory notification storage
 * - Notification lifecycle management
 * - History and search functionality
 * - Future: SQLite persistence integration
 * 
 * THEMING: Integrated with matugen ThemeColors.qml for real-time theming
 */

QtObject {
    id: notificationModel
    
    // Import dynamic theme colors - updates in real-time via matugen
    ThemeColors {
        id: themeColors
    }
    
    // Active notifications (currently visible)
    property var activeNotifications: []
    
    // Notification history (all notifications)
    property var notificationHistory: []
    
    // Configuration
    property int maxActiveNotifications: 5
    property int maxHistorySize: 1000
    property int defaultTimeout: 5000
    
    // Statistics
    property int totalNotifications: 0
    property int unreadCount: 0
    
    // Signals for UI updates
    signal notificationAdded(var notification)
    signal notificationRemoved(int notificationId)
    signal notificationUpdated(int notificationId)
    signal historyChanged()
    signal unreadCountChanged(int count)
    
    // Add a new notification
    function addNotification(notificationData) {
        const timestamp = Date.now()
        const notification = {
            id: generateNotificationId(),
            appName: notificationData.app_name || "Unknown App",
            appIcon: notificationData.app_icon || "",
            title: notificationData.summary || "",
            body: notificationData.body || "",
            timestamp: timestamp,
            urgency: parseUrgency(notificationData.hints?.urgency),
            actions: parseActions(notificationData.actions),
            category: notificationData.hints?.category || "general",
            persistent: notificationData.expire_timeout === 0,
            timeout: notificationData.expire_timeout || defaultTimeout,
            read: false,
            dismissed: false,
            replaces_id: notificationData.replaces_id || 0
        }
        
        // Handle notification replacement
        if (notification.replaces_id > 0) {
            replaceNotification(notification.replaces_id, notification)
        } else {
            // Add to active notifications
            activeNotifications.push(notification)
            
            // Limit active notifications
            if (activeNotifications.length > maxActiveNotifications) {
                const oldest = activeNotifications.shift()
                oldest.dismissed = true
            }
            
            // Add to history
            notificationHistory.unshift(notification)
            
            // Limit history size
            if (notificationHistory.length > maxHistorySize) {
                notificationHistory = notificationHistory.slice(0, maxHistorySize)
            }
            
            totalNotifications++
            unreadCount++
            
            // Emit signals
            notificationAdded(notification)
            historyChanged()
            unreadCountChanged(unreadCount)
            
            // Set up auto-dismiss timer if not persistent
            if (!notification.persistent && notification.timeout > 0) {
                createDismissTimer(notification.id, notification.timeout)
            }
        }
        
        return notification.id
    }
    
    // Remove/dismiss a notification
    function dismissNotification(notificationId) {
        // Remove from active notifications
        activeNotifications = activeNotifications.filter(n => {
            if (n.id === notificationId) {
                n.dismissed = true
                return false
            }
            return true
        })
        
        // Update in history
        const historyNotification = notificationHistory.find(n => n.id === notificationId)
        if (historyNotification) {
            historyNotification.dismissed = true
            if (!historyNotification.read) {
                historyNotification.read = true
                unreadCount = Math.max(0, unreadCount - 1)
                unreadCountChanged(unreadCount)
            }
        }
        
        notificationRemoved(notificationId)
        historyChanged()
    }
    
    // Mark notification as read
    function markAsRead(notificationId) {
        const notification = notificationHistory.find(n => n.id === notificationId)
        if (notification && !notification.read) {
            notification.read = true
            unreadCount = Math.max(0, unreadCount - 1)
            notificationUpdated(notificationId)
            unreadCountChanged(unreadCount)
        }
    }
    
    // Clear all active notifications
    function clearAllActive() {
        activeNotifications.forEach(n => {
            n.dismissed = true
            if (!n.read) {
                n.read = true
                unreadCount = Math.max(0, unreadCount - 1)
            }
        })
        activeNotifications = []
        historyChanged()
        unreadCountChanged(unreadCount)
    }
    
    // Get notifications by criteria
    function getNotifications(criteria = {}) {
        let notifications = criteria.includeHistory ? notificationHistory : activeNotifications
        
        if (criteria.appName) {
            notifications = notifications.filter(n => n.appName === criteria.appName)
        }
        
        if (criteria.category) {
            notifications = notifications.filter(n => n.category === criteria.category)
        }
        
        if (criteria.urgency) {
            notifications = notifications.filter(n => n.urgency === criteria.urgency)
        }
        
        if (criteria.unreadOnly) {
            notifications = notifications.filter(n => !n.read)
        }
        
        return notifications
    }
    
    // Search notifications
    function searchNotifications(query) {
        const lowerQuery = query.toLowerCase()
        return notificationHistory.filter(n => 
            n.title.toLowerCase().includes(lowerQuery) ||
            n.body.toLowerCase().includes(lowerQuery) ||
            n.appName.toLowerCase().includes(lowerQuery)
        )
    }
    
    // Private helper functions
    function generateNotificationId() {
        return Date.now() + Math.floor(Math.random() * 1000)
    }
    
    function parseUrgency(urgencyHint) {
        switch (urgencyHint) {
            case 0: return "low"
            case 2: return "critical" 
            default: return "normal"
        }
    }
    
    function parseActions(actions) {
        if (!actions || !Array.isArray(actions)) return []
        
        const result = []
        for (let i = 0; i < actions.length; i += 2) {
            if (i + 1 < actions.length) {
                result.push({
                    id: actions[i],
                    label: actions[i + 1],
                    type: "button"
                })
            }
        }
        return result
    }
    
    function replaceNotification(replaces_id, newNotification) {
        // Find and replace in active notifications
        const activeIndex = activeNotifications.findIndex(n => n.id === replaces_id)
        if (activeIndex >= 0) {
            newNotification.id = replaces_id // Keep the same ID
            activeNotifications[activeIndex] = newNotification
        } else {
            newNotification.id = replaces_id
            activeNotifications.push(newNotification)
        }
        
        // Find and replace in history
        const historyIndex = notificationHistory.findIndex(n => n.id === replaces_id)
        if (historyIndex >= 0) {
            notificationHistory[historyIndex] = newNotification
        } else {
            notificationHistory.unshift(newNotification)
        }
        
        notificationUpdated(replaces_id)
        historyChanged()
    }
    
    function createDismissTimer(notificationId, timeout) {
        const timer = Qt.createComponent("qrc:/qt/qml/QtQml/Timer.qml").createObject(notificationModel, {
            interval: timeout,
            repeat: false,
            triggeredOnStart: false
        })
        
        timer.triggered.connect(() => {
            dismissNotification(notificationId)
            timer.destroy()
        })
        
        timer.start()
    }
    
    // Development/Debug functions
    function addTestNotification() {
        const testApps = ["Firefox", "Discord", "Thunderbird", "VS Code", "System"]
        const testTitles = ["New Message", "Update Available", "Build Complete", "Low Battery", "Network Connected"]
        const testBodies = ["You have a new notification", "Click to see details", "The operation completed successfully"]
        
        addNotification({
            app_name: testApps[Math.floor(Math.random() * testApps.length)],
            summary: testTitles[Math.floor(Math.random() * testTitles.length)],
            body: testBodies[Math.floor(Math.random() * testBodies.length)],
            expire_timeout: 5000,
            hints: {
                urgency: Math.floor(Math.random() * 3),
                category: "test"
            }
        })
    }
    
    // Initialize with some test data in development
    Component.onCompleted: {
        console.log("NotificationModel initialized")
        
        // Add a few test notifications for development
        if (Qt.application.arguments.includes("--notification-debug")) {
            addTestNotification()
            addTestNotification() 
            addTestNotification()
        }
    }
}
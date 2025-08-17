pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Services.Notifications

/*
 * Notifs.qml - Notification service singleton (based on caelestia-dots implementation)
 * 
 * ARCHITECTURE: Singleton pattern for centralized notification management
 * - Single source of truth for all notifications
 * - Direct D-Bus integration via NotificationServer
 * - Automatic list updates trigger UI refresh via property signals
 * - No custom model classes or signal/slot patterns needed
 * 
 * FEATURES:
 * - NotificationServer with full D-Bus capabilities (actions, markup, images, etc.)
 * - Real-time notification list with automatic property change signals
 * - Individual notification dismiss and bulk clear functions
 * - Popup filtering (expired notifications excluded)
 * - Tracked notification cleanup when dismissed
 * 
 * USAGE:
 * - Import as singleton: import "../services" -> Notifs.list, Notifs.clearAll(), etc.
 * - UI components bind directly to Notifs.list.length, Notifs.list, etc.
 * - No need for custom models, connections, or signal handlers
 * - Array reassignment (list = newList) triggers automatic listChanged signals
 */

Item {
    id: root
    
    // Main notification list
    property var list: []
    
    // Filtered list for popups (non-expired notifications)
    property var popups: list.filter(notif => !notif.expired)
    
    // NotificationServer with full capabilities
    NotificationServer {
        id: server
        
        // Enable all notification capabilities
        actionsSupported: true
        bodySupported: true
        bodyMarkupSupported: true
        bodyImagesSupported: true
        bodyHyperlinksSupported: true
        imageSupported: true
        persistenceSupported: true
        
        onNotification: (notification) => {
            console.log("Notifs service received notification:", notification.summary)
            
            // Track the notification
            notification.tracked = true
            
            // Create simple notification object
            var notif = {
                notification: notification,
                summary: notification.summary || "",
                body: notification.body || "",
                appName: notification.appName || "Unknown",
                appIcon: notification.appIcon || "",
                urgency: notification.urgency || 1,
                actions: notification.actions || [],
                expired: false,
                timeStr: "now"
            }
            
            // Add to our list (trigger signal by reassigning)
            var newList = root.list.slice() // Copy existing list
            newList.push(notif)
            root.list = newList // Reassign to trigger listChanged signal
            
            console.log("Notification added to list. Total count:", root.list.length)
        }
    }
    
    // Clear all notifications
    function clearAll() {
        console.log("Clearing all notifications")
        for (var i = 0; i < list.length; i++) {
            if (list[i].notification && typeof list[i].notification.dismiss === 'function') {
                list[i].notification.dismiss()
            }
        }
        list = [] // Reassignment triggers listChanged signal automatically
    }
    
    // Remove specific notification
    function remove(notif) {
        console.log("Removing notification:", notif ? notif.summary : "null notif")
        console.log("notif type:", typeof notif)
        console.log("notif keys:", notif ? Object.keys(notif) : "null")
        
        if (!notif) {
            console.log("ERROR: notif is null in remove()")
            return
        }
        
        try {
            if (notif.notification && typeof notif.notification.dismiss === 'function') {
                console.log("Calling dismiss on QuickShell notification")
                notif.notification.dismiss()
            } else {
                console.log("No dismiss function available on notification")
            }
        } catch (e) {
            console.log("ERROR dismissing notification:", e)
        }
        
        // Find by notification ID instead of object reference equality
        var index = -1
        for (var i = 0; i < list.length; i++) {
            if (list[i].notification && notif.notification && 
                list[i].notification.id === notif.notification.id) {
                index = i
                break
            }
        }
        
        console.log("Found notification at index:", index)
        if (index >= 0) {
            var newList = list.slice() // Copy existing list
            newList.splice(index, 1)
            list = newList // Reassign to trigger listChanged signal
            console.log("Notification removed from list. New count:", list.length)
        } else {
            console.log("ERROR: notification not found in list by ID")
            // Fallback: try to find by summary as backup
            for (var j = 0; j < list.length; j++) {
                if (list[j].summary === notif.summary) {
                    console.log("Found notification by summary at index:", j)
                    var newList2 = list.slice()
                    newList2.splice(j, 1)
                    list = newList2
                    console.log("Notification removed by summary. New count:", list.length)
                    return
                }
            }
            console.log("ERROR: notification not found by ID or summary")
        }
    }
}
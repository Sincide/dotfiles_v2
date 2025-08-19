// Notification card component using only official Quickshell modules
import QtQuick 2.15
import QtQuick.Controls 2.15
import QtQuick.Layouts 1.15

import Quickshell.Services.Notifications 0.2

import ".." as Theme

Item {
    id: root
    property var notification // Quickshell.Services.Notifications.Notification

    implicitHeight: col.implicitHeight + Theme.Theme.spacing

    Rectangle {
        id: card
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.margins: Theme.Theme.spacing / 2
        radius: Theme.Theme.radius
        color: Theme.Theme.surfaceVariant
        border.color: urgencyColor()
        border.width: 1
        opacity: 0.98

        ColumnLayout {
            id: col
            anchors.fill: parent
            anchors.margins: Theme.Theme.spacing
            spacing: Theme.Theme.spacing / 2

            RowLayout {
                Layout.fillWidth: true
                spacing: Theme.Theme.spacing

                // Icon (if provided)
                Rectangle {
                    width: 28; height: 28; radius: 6
                    color: Theme.Theme.surface
                    border.color: Theme.Theme.border
                    border.width: 1
                    Label {
                        anchors.centerIn: parent
                        text: "🔔"
                        color: Theme.Theme.onSurface
                    }
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 2
                    Text {
                        text: notification && notification.summary || "(no title)"
                        color: Theme.Theme.onSurface
                        font.bold: true
                        elide: Text.ElideRight
                        wrapMode: Text.NoWrap
                    }
                    Text {
                        text: notification && notification.body || ""
                        color: Theme.Theme.onSurfaceVariant
                        wrapMode: Text.WordWrap
                        maximumLineCount: 4
                        elide: Text.ElideRight
                    }
                    Text {
                        text: notification && notification.appName || ""
                        color: Theme.Theme.onSurfaceVariant
                        font.pixelSize: 11
                        opacity: 0.8
                    }
                }

                Button {
                    text: "Dismiss"
                    onClicked: if (notification && notification.close) notification.close()
                }
            }

            // Actions row (if any)
            RowLayout {
                Layout.fillWidth: true
                spacing: Theme.Theme.spacing / 2
                visible: notification && notification.actions && notification.actions.length > 0

                Repeater {
                    model: notification && notification.actions ? notification.actions : []
                    delegate: Button {
                        text: (modelData && modelData.label) ? modelData.label : "Action"
                        onClicked: {
                            // Either trigger action directly or via notification helper
                            if (modelData && modelData.trigger) {
                                modelData.trigger()
                            } else if (notification && notification.invokeAction && modelData && modelData.id) {
                                notification.invokeAction(modelData.id)
                            }
                        }
                    }
                }
            }
        }
    }

    function urgencyColor() {
        if (!notification || !notification.urgency)
            return Theme.Theme.border
        // Map urgency to accent colors
        switch (notification.urgency) {
        case NotificationUrgency.Critical:
            return Theme.Theme.error
        case NotificationUrgency.Normal:
            return Theme.Theme.primary
        case NotificationUrgency.Low:
            return Theme.Theme.outline
        default:
            return Theme.Theme.border
        }
    }
}


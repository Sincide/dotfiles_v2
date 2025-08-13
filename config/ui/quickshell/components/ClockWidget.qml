import Quickshell
import QtQuick
import QtQuick.Controls

Rectangle {
    id: clockContainer
    property var colors: ({})
    
    color: colors.surface || "#1e1f25"
    border.color: colors.primary || "#adc6ff" 
    border.width: 1
    radius: 6
    height: parent.height - 4
    
    Text {
        id: clockText
        anchors.centerIn: parent
        color: colors.primary || "#adc6ff"
        font.family: "JetBrainsMono Nerd Font"
        font.pixelSize: 11
        font.bold: true
        
        SystemClock {
            id: clock
            precision: SystemClock.Seconds
            onDateChanged: {
                // Format like waybar: 🗓️ {:%A, %B %d, %Y - %H:%M:%S - W%V}
                var weekNum = Math.ceil((clock.date.getTime() - new Date(clock.date.getFullYear(), 0, 1).getTime()) / (24 * 60 * 60 * 1000 * 7))
                clockText.text = "🗓️ " + Qt.formatDateTime(date, "dddd, MMMM d, yyyy - hh:mm:ss") + " - W" + weekNum
            }
        }
        
        Component.onCompleted: {
            var weekNum = Math.ceil((clock.date.getTime() - new Date(clock.date.getFullYear(), 0, 1).getTime()) / (24 * 60 * 60 * 1000 * 7))
            text = "🗓️ " + Qt.formatDateTime(clock.date, "dddd, MMMM d, yyyy - hh:mm:ss") + " - W" + weekNum
        }
    }
    
    MouseArea {
        anchors.fill: parent
        hoverEnabled: true
        
        ToolTip.visible: containsMouse
        ToolTip.text: Qt.formatDateTime(clock.date, "yyyy MMMM") + "\nCalendar tooltip"
    }
}
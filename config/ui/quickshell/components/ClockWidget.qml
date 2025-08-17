import Quickshell
import QtQuick
import QtQuick.Controls

Rectangle {
    id: clockContainer
    property var colors: ({})
    
    implicitHeight: 24
    radius: 4
    
    // Premium gradient background matching Waybar's clock (primary theme)
    gradient: Gradient {
        GradientStop { 
            position: 0.0
            color: clockMouse.containsMouse ?
                themeColors.primary + "E0" :
                themeColors.primary
        }
        GradientStop { 
            position: 1.0
            color: clockMouse.containsMouse ?
                themeColors.primary + "C0" :
                themeColors.primary + "80"
        }
    }
    
    border.color: themeColors.primary + "80"
    border.width: clockMouse.containsMouse ? 2 : 1
    
    // Inner highlight effect
    Rectangle {
        anchors.fill: parent
        anchors.margins: 1
        radius: parent.radius - 1
        color: "transparent"
        border.color: themeColors.on_primary + "30"
        border.width: 1
        opacity: 0.6
    }
    
    Text {
        id: clockText
        anchors.centerIn: parent
        anchors.margins: 8
        color: themeColors.on_primary
        font.family: "JetBrainsMono Nerd Font"
        font.pixelSize: 11
        font.weight: Font.Bold
        
        // Premium text effects matching Waybar's prominent clock
        style: Text.Raised
        styleColor: themeColors.primary + "60"
        
        // Better week number calculation (ISO 8601 standard)
        function getWeekNumber(date) {
            var d = new Date(Date.UTC(date.getFullYear(), date.getMonth(), date.getDate()))
            var dayNum = d.getUTCDay() || 7
            d.setUTCDate(d.getUTCDate() + 4 - dayNum)
            var yearStart = new Date(Date.UTC(d.getUTCFullYear(), 0, 1))
            return Math.ceil((((d - yearStart) / 86400000) + 1) / 7)
        }
        
        SystemClock {
            id: clock
            precision: SystemClock.Seconds
            onDateChanged: {
                // Exact Waybar format: 🗓️ {:%A, %B %d, %Y - %H:%M:%S - W%V}
                var weekNum = clockText.getWeekNumber(date)
                clockText.text = "🗓️ " + Qt.formatDateTime(date, "dddd, MMMM d, yyyy - hh:mm:ss") + " - W" + weekNum
            }
        }
        
        Component.onCompleted: {
            var weekNum = getWeekNumber(clock.date)
            text = "🗓️ " + Qt.formatDateTime(clock.date, "dddd, MMMM d, yyyy - hh:mm:ss") + " - W" + weekNum
        }
    }
    
    MouseArea {
        id: clockMouse
        anchors.fill: parent
        hoverEnabled: true
        
        // Enhanced tooltip matching Waybar's calendar tooltip
        ToolTip.visible: containsMouse
        ToolTip.text: {
            var monthName = Qt.formatDateTime(clock.date, "yyyy MMMM")
            var calendar = generateCalendar(clock.date)
            return monthName + "\n" + calendar
        }
        ToolTip.delay: 500
        ToolTip.timeout: 5000
        
        // Simple calendar generation for tooltip
        function generateCalendar(date) {
            var year = date.getFullYear()
            var month = date.getMonth()
            var today = date.getDate()
            
            // Get first day of month and number of days
            var firstDay = new Date(year, month, 1).getDay()
            var daysInMonth = new Date(year, month + 1, 0).getDate()
            
            var calendar = "Mo Tu We Th Fr Sa Su\n"
            var dayCount = 1
            
            // First week with proper spacing
            var firstWeek = ""
            for (var i = 0; i < 7; i++) {
                if (i < firstDay) {
                    firstWeek += "   "
                } else {
                    var dayStr = dayCount.toString()
                    if (dayCount === today) dayStr = "[" + dayStr + "]"
                    firstWeek += (dayStr.length === 1 ? " " + dayStr : dayStr) + " "
                    dayCount++
                }
            }
            calendar += firstWeek + "\n"
            
            // Remaining weeks
            while (dayCount <= daysInMonth) {
                var week = ""
                for (var j = 0; j < 7 && dayCount <= daysInMonth; j++) {
                    var dayStr = dayCount.toString()
                    if (dayCount === today) dayStr = "[" + dayStr + "]"
                    week += (dayStr.length === 1 ? " " + dayStr : dayStr) + " "
                    dayCount++
                }
                calendar += week + "\n"
            }
            
            return calendar
        }
    }
    
    // Premium hover effects
    Rectangle {
        anchors.fill: parent
        radius: parent.radius
        color: themeColors.primary + "10"
        opacity: clockMouse.containsMouse ? 0.3 : 0.0
        
        Behavior on opacity {
            NumberAnimation { duration: 200; easing.type: Easing.OutCubic }
        }
    }
    
    // Smooth border animation
    Behavior on border.width {
        NumberAnimation { duration: 200 }
    }
}
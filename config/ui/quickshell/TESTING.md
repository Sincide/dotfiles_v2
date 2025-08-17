# QuickShell Notification System Testing Guide

## 🚀 Quick Start Testing

### Method 1: Launch QuickShell with Notifications

1. **Start QuickShell** (will load the notification system):
   ```bash
   cd ~/dotfiles/config/ui/quickshell
   quickshell -p . --verbose
   ```

2. **Test the notification button**:
   - Look for the 🔔 bell icon in the top bar
   - Click it to toggle the notification panel
   - Panel should slide out from the right side

### Method 2: Add Test Notifications via Debug Console

Since the notification system includes test notification generation, you can trigger them through the QML console or by modifying the code temporarily.

#### Option A: Enable Debug Mode in Code
Edit `NotificationModel.qml` temporarily:

```qml
// In Component.onCompleted section, change this:
if (Qt.application.arguments.includes("--notification-debug")) {
    addTestNotification()
    addTestNotification() 
    addTestNotification()
}

// To this (always add test notifications):
// Add a few test notifications for development
addTestNotification()
addTestNotification() 
addTestNotification()
```

#### Option B: Use QML Debugger
```bash
cd ~/dotfiles/config/ui/quickshell  
quickshell -p . --debug 1234 --verbose
```

Then connect a QML debugger and call `notificationCenter.addTestNotification()`

---

## 📋 Testing Checklist

### Core Functionality
- [ ] QuickShell launches without errors
- [ ] Notification button appears in top bar
- [ ] Clicking notification button toggles panel
- [ ] Panel slides smoothly from right side
- [ ] Test notifications appear when added
- [ ] Notification cards display properly
- [ ] Dismiss button works (X button on cards)
- [ ] Clear all button works
- [ ] Unread count badge appears on button

### Visual Design
- [ ] Colors match current theme (check ThemeColors.qml)
- [ ] Material Design 3 styling is consistent
- [ ] Typography uses JetBrainsMono Nerd Font
- [ ] Animations are smooth (300ms slide)
- [ ] Hover effects work on interactive elements
- [ ] Empty state shows when no notifications

### Theme Integration
- [ ] Change wallpaper with `matugen image /path/to/wallpaper.jpg`
- [ ] Notification panel colors update automatically
- [ ] No restart needed for color changes
- [ ] All text remains readable with new colors

### Error Handling
- [ ] No QML errors in console output
- [ ] Panel doesn't break with many notifications
- [ ] System remains responsive during animations

---

## 🎨 Theme Testing Commands

Test the real-time theming integration:

```bash
# Test with different wallpapers to see color changes
cd ~/dotfiles

# Dark theme
matugen image ~/dotfiles/assets/wallpapers/space/dark_space.jpg

# Light theme  
matugen image ~/dotfiles/assets/wallpapers/abstract/abstract_light.png

# Nature theme
matugen image ~/dotfiles/assets/wallpapers/nature/gradiant_sky.png

# Check that notification panel colors update automatically
```

---

## 🐛 Troubleshooting

### Common Issues

**QuickShell won't start:**
```bash
# Check if quickshell is installed
which quickshell

# Check for QML errors
quickshell -p ~/dotfiles/config/ui/quickshell --verbose

# Check logs
quickshell log
```

**Notification panel doesn't appear:**
- Check console for QML import errors
- Verify all notification QML files exist
- Check if Bar.qml properly imports notifications

**Colors don't update:**
- Verify ThemeColors.qml exists and is generated
- Check that matugen is working: `matugen --version`
- Run theme generation manually: `cd ~/dotfiles && matugen image /path/to/wallpaper.jpg`

**Missing fonts:**
```bash
# Install JetBrainsMono Nerd Font if missing
sudo pacman -S ttf-jetbrains-mono-nerd
fc-cache -fv
```

---

## 🔧 Development Testing

### Add More Test Notifications

Edit `NotificationModel.qml` and modify the `addTestNotification()` function:

```qml
function addTestNotification() {
    const testApps = ["Firefox", "Discord", "Thunderbird", "VS Code", "System", "Spotify", "Steam"]
    const testTitles = ["New Message", "Update Available", "Build Complete", "Low Battery", "Network Connected", "Song Changed", "Download Complete"]
    const testBodies = [
        "You have a new notification from a friend",
        "Click to see important details about this update", 
        "The operation completed successfully with no errors",
        "Battery level is critically low - please charge",
        "Connected to WiFi network successfully"
    ]
    
    // Add more variety
    const urgencies = [0, 1, 2] // low, normal, critical
    const categories = ["email", "im", "system", "media", "network"]
    
    addNotification({
        app_name: testApps[Math.floor(Math.random() * testApps.length)],
        summary: testTitles[Math.floor(Math.random() * testTitles.length)],
        body: testBodies[Math.floor(Math.random() * testBodies.length)],
        expire_timeout: Math.random() > 0.5 ? 5000 : 0, // Some persistent
        actions: Math.random() > 0.7 ? ["reply", "Reply", "dismiss", "Dismiss"] : [],
        hints: {
            urgency: urgencies[Math.floor(Math.random() * urgencies.length)],
            category: categories[Math.floor(Math.random() * categories.length)]
        }
    })
}
```

### Test Different Notification Types

Add this function to `NotificationModel.qml`:

```qml
function addSpecificNotification(type) {
    switch(type) {
        case "email":
            addNotification({
                app_name: "Thunderbird",
                summary: "New Email",
                body: "You have received a new email from john@example.com",
                actions: ["reply", "Reply", "mark-read", "Mark Read"],
                hints: { category: "email", urgency: 1 }
            })
            break
        case "chat":
            addNotification({
                app_name: "Discord", 
                summary: "New Message",
                body: "friend123: Hey, want to play some games?",
                actions: ["reply", "Reply"],
                hints: { category: "im", urgency: 1 }
            })
            break
        case "system":
            addNotification({
                app_name: "System",
                summary: "System Update Available", 
                body: "A new system update is available for installation",
                actions: ["update", "Update Now", "later", "Remind Later"],
                hints: { category: "system", urgency: 2 }
            })
            break
        case "media":
            addNotification({
                app_name: "Spotify",
                summary: "Now Playing",
                body: "♪ Artist Name - Song Title",
                expire_timeout: 0, // Persistent
                hints: { category: "media", urgency: 0 }
            })
            break
    }
}
```

---

## 📊 Performance Testing

### Memory Usage
```bash
# Monitor QuickShell memory usage
ps aux | grep quickshell

# Monitor while adding many notifications
# Should stay under reasonable limits
```

### Animation Performance
- Panel slide should be smooth (60fps)
- No stuttering during theme changes
- Responsive during heavy notification load

---

## 🎯 Next Steps After Basic Testing

Once basic functionality works:

1. **D-Bus Integration Testing**:
   - Test with real system notifications
   - Verify protocol compliance

2. **Advanced Features**:
   - Action button functionality
   - Notification persistence
   - History management

3. **Multi-Monitor Testing**:
   - Test on different screen configurations
   - Verify proper positioning

4. **Integration Testing**:
   - Test with existing applications
   - Verify Dunst replacement capability

---

## 🚨 Known Limitations (Current Version)

- No D-Bus integration yet (Phase 3.2)
- No persistent storage (Phase 3.3)  
- No action button handling (Phase 3.4)
- No multi-monitor optimization
- Test notifications only (no real system notifications)

These will be addressed in upcoming development phases.

---

*Happy Testing! 🎉*
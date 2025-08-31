# Terminal Screensaver System

EvilSpace features a simple, effective animated terminal screensaver system with multi-monitor support and instant mouse dismissal.

## Features

- **Automatic activation** after 2.5 minutes of inactivity
- **Multi-monitor support** - launches on all connected displays simultaneously
- **Instant dismissal** on mouse movement
- **Animated ASCII art** using Terminal Text Effects (TTE)
- **Material Design 3 theming** for screensaver terminals
- **Seamless integration** with hypridle and hyprlock

## Components

### Scripts

- **`screensaver`** - Simple launcher that starts screensaver on all monitors and watches for mouse movement
- **`screensaver-kill`** - Kills all screensaver instances

### Configuration Files

- **`hypridle.conf`** - Idle management with 2.5/5/5.5 minute intervals
- **`screensaver.toml`** - Alacritty configuration for screensaver terminals
- **`screensaver.txt`** - NIHILIX ASCII art branding file

## Usage

### Manual Control

```bash
# Launch screensaver manually
screensaver

# Kill screensaver manually  
screensaver-kill
```

### Keyboard Shortcuts

- **Super+S** - Manual screensaver launch (configured in Hyprland keybinds)

### Automatic Behavior

The screensaver follows this timing sequence:

1. **2.5 minutes idle** → Launch screensaver (if not already locked)
2. **Mouse movement** → Instantly dismiss screensaver
3. **5.0 minutes idle** → Lock screen with hyprlock
4. **5.5 minutes idle** → Turn off displays

## Technical Details

### Simple Architecture

The new system is deliberately simple:
1. **Single launch script** iterates through all monitors and launches a screensaver on each
2. **Built-in mouse detection** watches cursor position and kills screensaver on movement
3. **Process-based identification** uses "screensaver-session" title for easy management

### Multi-Monitor Implementation

The launcher script:
1. Gets all monitor names using `hyprctl monitors -j | jq -r '.[] | .name'`
2. Focuses each monitor in turn and launches alacritty with screensaver config
3. All instances run simultaneously across monitors
4. Mouse movement detection kills all instances at once

### Integration with Lock Screen

The screensaver respects the lock screen state using `pidof hyprlock ||` logic in hypridle, preventing conflicts when the screen is already locked.

## Dependencies

- **`python-terminaltexteffects`** - TTE animation engine
- **`alacritty`** - Terminal emulator for screensaver display
- **`hypridle`** - Idle detection and management
- **`hyprlock`** - Screen locking integration
- **`jq`** - JSON parsing for monitor detection

## Troubleshooting

### Screensaver Not Starting
- Check if TTE is installed: `which tte`
- Verify hypridle is running: `pgrep hypridle`
- Test manual launch: `screensaver`

### Not Dismissing on Mouse Movement
- Check if screensaver processes are running: `pgrep -f "screensaver-session"`
- Test manual kill: `screensaver-kill`
- Verify mouse cursor movement detection

### Multi-Monitor Issues
- Verify all monitors detected: `hyprctl monitors -j | jq -r '.[] | .name'`
- Check if screensaver launched on all monitors: `hyprctl clients -j | jq -r '.[] | select(.class=="Screensaver")'`

## Configuration Locations

```
~/dotfiles/
├── bin/screensaver                                 # Main launcher script
├── bin/screensaver-kill                           # Kill script  
├── config/wm/hypr/hypridle.conf                   # Idle timing configuration
├── config/terminals/alacritty/screensaver.toml    # Screensaver Alacritty config
├── config/branding/screensaver.txt                # NIHILIX ASCII art
└── docs/SCREENSAVER.md                            # This documentation
```
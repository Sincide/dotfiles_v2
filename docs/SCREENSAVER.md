# NIHILIX Screensaver System

EvilSpace features an animated terminal screensaver system with NIHILIX ASCII art branding, based on the proven omarchy implementation.

## Features

- **Automatic activation** after 2.5 minutes of inactivity
- **Multi-monitor support** - launches on all connected displays
- **Auto-dismissal** on mouse movement or keyboard input
- **Animated ASCII art** using Terminal Text Effects (TTE)
- **Material Design 3 theming** for screensaver terminals
- **Toggle functionality** to enable/disable screensaver
- **Integration with system lock** - won't interfere with hyprlock

## Components

### Scripts

- **`nihilix-launch-screensaver`** - Main launcher script for multi-monitor screensaver
- **`nihilix-cmd-screensaver`** - Command script that runs TTE animations with input detection
- **`nihilix-toggle-screensaver`** - Toggle screensaver on/off functionality

### Configuration Files

- **`hypridle.conf`** - Idle management with omarchy timing (2.5/5/5.5 min intervals)
- **`screensaver.toml`** - Alacritty configuration for screensaver terminals
- **`screensaver.txt`** - NIHILIX ASCII art branding file

### Window Rules

- **`windowrule = fullscreen, class:^(Screensaver)$`** - Ensures proper fullscreen behavior

## Usage

### Manual Control

```bash
# Launch screensaver manually (force)
nihilix-launch-screensaver force

# Toggle screensaver on/off
nihilix-toggle-screensaver

# Check if screensaver is disabled
ls ~/.local/state/nihilix/toggles/screensaver-off
```

### Keyboard Shortcuts

- **Super+S** - Manual screensaver launch (configured in Hyprland keybinds)

### Automatic Behavior

The screensaver follows this timing sequence:

1. **2.5 minutes idle** → Launch NIHILIX screensaver (if not already locked)
2. **5.0 minutes idle** → Lock screen with hyprlock
3. **5.5 minutes idle** → Turn off displays

## Technical Details

### Input Detection

The screensaver uses dual input detection:

1. **Hypridle on-resume** — Dismisses the screensaver on any activity (mouse or keyboard) after the idle timeout has fired.
2. **Terminal input** — The command script also listens for keyboard input inside the screensaver terminal to exit immediately on a keypress.

Together, this ensures the screensaver dismisses on any user activity.

### Multi-Monitor Implementation

The launcher script:
1. Saves the currently focused monitor
2. Iterates through all connected monitors
3. Focuses each monitor and launches alacritty screensaver
4. Restores focus to the original monitor

### State Management

Screensaver state is managed via filesystem toggles:
- **Enabled**: No toggle file present
- **Disabled**: `~/.local/state/nihilix/toggles/screensaver-off` exists

### Integration with Lock Screen

The screensaver respects the lock screen state using `pidof hyprlock ||` logic, preventing conflicts when the screen is already locked.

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
- Check if disabled: `ls ~/.local/state/nihilix/toggles/screensaver-off`

### Not Dismissing on Mouse Movement
- Ensure the first hypridle listener has `on-resume = pkill -f "alacritty --class Screensaver"`
- Verify fullscreen window rule is applied
- Check hypridle logs for input detection

### Multi-Monitor Issues
- Verify all monitors detected: `hyprctl monitors -j | jq -r '.[] | .name'`
- Check if screensaver processes launched: `pgrep -f "alacritty --class Screensaver"`
- Ensure proper monitor focus restoration

## Configuration Locations

```
~/dotfiles/
├── config/wm/hypr/hypridle.conf               # Idle timing configuration
├── config/screensaver/screensaver.toml         # Screensaver Alacritty config in repo
├── config/branding/screensaver.txt            # NIHILIX ASCII art
├── scripts/screensaver/                       # Screensaver scripts
└── docs/SCREENSAVER.md                        # This documentation
```

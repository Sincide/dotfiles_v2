# Niri Configuration Fixes

## Fixed Issues

### 1. Double Border Problem
**Issue**: Windows had double borders due to both focus-ring and border being enabled
**Fix**: Disabled the border in `config.kdl` line 184 by adding `off`
**Details**: Focus ring (blue) and border (orange) were both 4px wide, creating overlapping visual elements

### 2. Bottom Waybar Not Starting
**Issue**: Bottom waybar wasn't launching at startup
**Fix**: Changed spawn command in `config.kdl` line 254 from:
```kdl
spawn-at-startup "waybar" "-c" "~/.config/waybar/config-bottom" "-s" "~/.config/waybar/style-bottom.css"
```
To:
```kdl
spawn-at-startup "bash" "-c" "waybar -c ~/.config/waybar/config-bottom -s ~/.config/waybar/style-bottom.css"
```
**Details**: Niri's spawn-at-startup doesn't handle tilde expansion with multiple arguments, so wrapping in bash fixes it

## Test Results
- [ ] Double border fixed (restart niri to test)
- [ ] Bottom waybar starts on login

## Configuration Files Modified
- `config.kdl` - Main niri configuration
# Quickshell Notification Center — Devlog

This devlog tracks the implementation of a Matugen-themed notification center using only official Quickshell modules.

## 2025-08-19 — Initial design and scaffolding

- Research
  - Verified official documentation and module namespaces:
    - `Quickshell` core (ShellRoot, PanelWindow, Edges)
    - `Quickshell.Services.Notifications` (NotificationServer, Notification, NotificationAction, NotificationUrgency)
    - `Quickshell.Hyprland` (GlobalShortcut)
- Design Decisions
  - Use a right-edge `PanelWindow` as a slide-in notification center
  - Theme strictly via Matugen-generated QML singleton (no hardcoded colors)
  - Toggling via `GlobalShortcut` (Super+N) inside Quickshell to avoid compositor coupling
- Files Added
  - `config/ui/quickshell/shell.qml` — top-level `ShellRoot` with `NotificationServer`, `PanelWindow`, and `GlobalShortcut`
  - `config/ui/quickshell/components/NotificationCard.qml` — card UI for individual notifications
  - `config/themes/matugen/templates/quickshell-theme.template` — produces `~/.config/quickshell/Theme.qml`
  - Updated `config/themes/matugen/config.toml` with `[templates.quickshell-theme]`
  - Updated deployer to symlink `config/ui/quickshell` consistently
- Open Questions / Next Steps
  - Confirm `NotificationServer` model property name (bound as `notif.notifications`)
  - Confirm action trigger API (`action.trigger()` vs `notification.invokeAction(action.id)`)
  - Add optional blur/shadow if/when exposed by PanelWindow/Compositor (keep official)
  - Consider adding filters (all/low/normal/critical) and DnD toggle when APIs are available

## Usage Notes

1) Ensure Matugen regenerates the Quickshell theme:
   - `matugen image --config ~/dotfiles/config/themes/matugen/config.toml <wallpaper>`
2) Start Quickshell (hot reload is built-in):
   - `quickshell`
3) Toggle the notification center:
   - Press Super+N (set via `GlobalShortcut`)

## Testing Checklist

- [ ] Colors update when changing wallpaper (Theme.qml regenerates)
- [x] Panel toggles smoothly and overlays correctly
- [ ] Notifications list renders title/body/app name
- [ ] Per-item dismiss works; Clear All closes visible items
- [ ] Action buttons invoke actions (after API confirmation)

## 2025-08-19 — Animations + Empty State

- UI Polish
  - Added slide/fade animations for opening/closing the panel
  - Implemented imperative `openPanel()`/`closePanel()` to animate before hiding
  - Added empty state overlay when there are zero notifications
  - Header buttons now call the new helpers to keep animations consistent
- Notes
  - Still pending API confirmation for `notif.notifications` model name and action invocation (`action.trigger()` vs `notification.invokeAction(id)`). Current implementation supports both patterns.
  - Consider outside-click/escape-to-close once PanelWindow exposes a suitable event surface.

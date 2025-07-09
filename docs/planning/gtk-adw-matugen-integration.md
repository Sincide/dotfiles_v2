# GTK 3/4 + adw-gtk-theme + Matugen Integration Plan

**Goal**: Enable dynamic Material You theming for all GTK 3/4 applications using adw-gtk-theme and matugen templates

**Date**: January 22, 2025  
**Status**: ✅ COMPLETE - Successfully Implemented

## **Overview**

Replace the current static Graphite theme with adw-gtk-theme and create matugen templates to provide dynamic Material You colors for all non-libadwaita GTK applications. This will ensure GTK apps match the rest of the Evil Space dynamic theming system.

---

## **Phase 1: Package Installation and Verification**

### **Step 1.1: Install adw-gtk-theme**
```fish
# Install the package
sudo pacman -S adw-gtk-theme

# Verify installation
pacman -Q adw-gtk-theme

# Check theme location and variants
ls /usr/share/themes/adw-gtk3*
```

### **Step 1.2: Backup Current Configuration**
```fish
# Backup GTK settings
cp gtk-3.0/settings.ini gtk-3.0/settings.ini.backup
cp gtk-4.0/settings.ini gtk-4.0/settings.ini.backup

# Backup existing theme files (if they exist)
cp gtk-3.0/gtk.css gtk-3.0/gtk.css.backup 2>/dev/null || true
cp gtk-4.0/gtk.css gtk-4.0/gtk.css.backup 2>/dev/null || true
cp gtk-3.0/colors.css gtk-3.0/colors.css.backup 2>/dev/null || true
cp gtk-4.0/colors.css gtk-4.0/colors.css.backup 2>/dev/null || true
```

---

## **Phase 2: Create Matugen Template**

### **Step 2.1: Create adw-gtk Template File**
**File**: `matugen/templates/adw-gtk.template`

**Content Structure** (based on [matugen-themes #19](https://github.com/InioX/matugen-themes/issues/19)):

```css
/*
 adw-gtk-theme colors
 Generated with Matugen

 GTK 3
 https://github.com/lassekongo83/adw-colors/blob/main/HOWTO.md
*/

@define-color window_bg_color {{colors.surface_dim.default.hex}};
@define-color window_fg_color {{colors.on_surface.default.hex}};
@define-color view_bg_color {{colors.surface.default.hex}};
@define-color view_fg_color @window_fg_color;
@define-color accent_bg_color {{colors.primary_fixed_dim.default.hex}};
@define-color accent_fg_color {{colors.on_primary_fixed.default.hex}};
@define-color accent_color @accent_bg_color;
@define-color headerbar_bg_color @window_bg_color;
@define-color headerbar_fg_color @window_fg_color;
@define-color headerbar_backdrop_color @window_bg_color;
@define-color headerbar_border_color @window_bg_color;
@define-color headerbar_shade_color @window_bg_color;
@define-color card_bg_color {{colors.surface.default.hex}};
@define-color card_fg_color @window_fg_color;
@define-color card_shade_color rgba(0, 0, 0, 0.07);
@define-color popover_bg_color @window_bg_color;
@define-color popover_fg_color @window_fg_color;
@define-color dialog_bg_color @card_bg_color;
@define-color dialog_fg_color @card_fg_color;
@define-color sidebar_bg_color @window_bg_color;
@define-color sidebar_fg_color @window_fg_color;
@define-color sidebar_backdrop_color @window_bg_color;
@define-color sidebar_shade_color rgba(0,0,0,0.25);
@define-color secondary_sidebar_bg_color @window_bg_color;
@define-color secondary_sidebar_fg_color @window_fg_color;
@define-color secondary_sidebar_backdrop_color @window_bg_color;
@define-color secondary_sidebar_shade_color rgba(0,0,0,0.25);
@define-color secondary_sidebar_border_color @window_bg_color;

@define-color warning_bg_color {{colors.tertiary_container.default.hex}};
@define-color warning_fg_color {{colors.on_tertiary_container.default.hex}};
@define-color warning_color {{colors.tertiary.default.hex}};
@define-color error_bg_color {{colors.error_container.default.hex}};
@define-color error_fg_color {{colors.on_error_container.default.hex}};
@define-color error_color {{colors.error.default.hex}};
@define-color success_bg_color {{colors.secondary_container.default.hex}};
@define-color success_fg_color {{colors.on_secondary_container.default.hex}};
@define-color success_color {{colors.secondary.default.hex}};
@define-color destructive_bg_color {{colors.error_container.default.hex}};
@define-color destructive_fg_color {{colors.on_error_container.default.hex}};
@define-color destructive_color {{colors.error.default.hex}};


/*
 adw-gtk-theme colors
 Generated with Matugen

 GTK 4.16+
 https://gitlab.gnome.org/GNOME/libadwaita/-/blob/main/src/stylesheet/_colors.scss
*/

:root {
    --accent-blue: #3584e4;
    --accent-teal: #2190a4;
    --accent-green: #3a944a;
    --accent-yellow: #c88800;
    --accent-orange: #ed5b00;
    --accent-red: #e62d42;
    --accent-pink: #d56199;
    --accent-purple: #9141ac;
    --accent-slate: #6f8396;

    --accent-bg-color: @accent_bg_color;
    --accent-fg-color: @accent_fg_color;

    --destructive-bg-color: @destructive_bg_color;
    --destructive-fg-color: @destructive_fg_color;

    --success-bg-color: @success_bg_color;
    --success-fg-color: @success_fg_color;

    --warning-bg-color: @warning_bg_color;
    --warning-fg-color: @warning_fg_color;

    --error-bg-color: @error_bg_color;
    --error-fg-color: @error_fg_color;

    --window-bg-color: @window_bg_color;
    --window-fg-color: @window_fg_color;

    --view-bg-color: @view_bg_color;
    --view-fg-color: @view_fg_color;

    --headerbar-bg-color: @headerbar_bg_color;
    --headerbar-fg-color: @headerbar_fg_color;
    --headerbar-border-color: @headerbar_border_color;
    --headerbar-backdrop-color: @headerbar_backdrop_color;
    --headerbar-shade-color: @headerbar_shade_color;

    --sidebar-bg-color: @sidebar_bg_color;
    --sidebar-fg-color: @sidebar_fg_color;
    --sidebar-backdrop-color: @sidebar_backdrop_color;
    --sidebar-border-color: @sidebar_border_color;
    --sidebar-shade-color: @sidebar_shade_color;

    --secondary-sidebar-bg-color: @secondary_sidebar_bg_color;
    --secondary-sidebar-fg-color: @secondary_sidebar_fg_color;
    --secondary-sidebar-backdrop-color: @secondary_sidebar_backdrop_color;
    --secondary-sidebar-border-color: @secondary_sidebar_border_color;
    --secondary-sidebar-shade-color: @secondary_sidebar_shade_color;

    --card-bg-color: @card_bg_color;
    --card-fg-color: @card_fg_color;
    --card-shade-color: @card_shade_color;

    --dialog-bg-color: @dialog_bg_color;
    --dialog-fg-color: @dialog_fg_color;

    --popover-bg-color: @popover_bg_color;
    --popover-fg-color: @popover_fg_color;

    --shade-color: @shade_color;
    --scrollbar-outline-color: @scrollbar_outline_color;
}
```

---

## **Phase 3: Update Matugen Configuration**

### **Step 3.1: Add Template Configuration**
**File**: `matugen/config.toml`

**Add new template section**:
```toml
# adw-gtk-theme theming (unified GTK 3/4)
[templates.adw-gtk]
input_path = "~/dotfiles/matugen/templates/adw-gtk.template"
output_path = "~/dotfiles/gtk-3.0/gtk.css"
```

### **Step 3.2: Remove/Update Existing GTK Templates**
- **Remove**: `[templates.gtk3]` section (if exists)
- **Remove**: `[templates.gtk4]` section (if exists)
- **Keep**: Only the new unified `[templates.adw-gtk]`

### **Step 3.3: Create Symlink for GTK 4**
Since adw-gtk-theme uses the same color definitions for both GTK 3 and 4, create a symlink:
```fish
ln -sf ../gtk-3.0/gtk.css gtk-4.0/gtk.css
```

---

## **Phase 4: Update GTK Settings**

### **Step 4.1: Update GTK 3 Settings**
**File**: `gtk-3.0/settings.ini`

**Changes**:
```ini
[Settings]
gtk-theme-name=adw-gtk3  # Changed from Graphite
gtk-icon-theme-name=Papirus
gtk-font-name=Adwaita Sans 11
gtk-cursor-theme-name=Bibata-Modern-Amber
gtk-cursor-theme-size=24
# ... keep all other settings
gtk-application-prefer-dark-theme=1
```

### **Step 4.2: Update GTK 4 Settings**
**File**: `gtk-4.0/settings.ini`

**Changes**:
```ini
[Settings]
gtk-theme-name=adw-gtk3  # Changed from Graphite
gtk-icon-theme-name=Papirus
gtk-font-name=Adwaita Sans 11
gtk-cursor-theme-name=Bibata-Modern-Amber
gtk-cursor-theme-size=24
gtk-application-prefer-dark-theme=1
```

### **Step 4.3: Clean Up Old Color Files**
```fish
# Remove old static color files
rm -f gtk-3.0/colors.css
rm -f gtk-4.0/colors.css

# The new gtk.css will be generated by matugen
```

---

## **Phase 5: Testing and Generation**

### **Step 5.1: Generate Initial Theme**
```fish
# Generate theme from current wallpaper
matugen image $(cat ~/.cache/current_wallpaper 2>/dev/null || echo "~/assets/wallpapers/space/space1.jpg")

# Verify generation
ls -la gtk-3.0/gtk.css
ls -la gtk-4.0/gtk.css  # Should be symlink
```

### **Step 5.2: Test GTK Applications**

**GTK 3 Applications to Test**:
- Thunar (file manager)
- GIMP (if installed)
- LibreOffice (if installed)
- Nemo (if installed)
- Old GTK 3 applications

**GTK 4 Applications to Test**:
- Non-libadwaita GTK 4 apps
- Text Editor (if not using libadwaita)
- Calculator (if not using libadwaita)

**Verification Steps**:
1. Open applications
2. Check background colors match Material You palette
3. Check text colors are readable
4. Verify dark theme preference is respected
5. Check that colors match other system components

### **Step 5.3: Test Theme Switching**
```fish
# Test with different wallpaper categories
cd ~/dotfiles
./scripts/theming/dynamic_theme_switcher.sh

# Or test manually
matugen image ~/assets/wallpapers/nature/nature1.jpg
# Check GTK apps update colors

matugen image ~/assets/wallpapers/abstract/abstract1.jpg  
# Check GTK apps update colors again
```

---

## **Phase 6: Integration with Existing System**

### **Step 6.1: Update Theme Switching Scripts**
**File**: `scripts/theming/dynamic_theme_switcher.sh`

**Verify Script Includes**:
- GTK theme regeneration
- Proper matugen execution
- GTK app refresh triggers

### **Step 6.2: Verify Cross-Component Consistency**
**Test Matrix**:
- GTK apps ↔ Waybar colors
- GTK apps ↔ Hyprland colors
- GTK apps ↔ Kitty terminal colors
- GTK apps ↔ Dunst notification colors
- GTK apps ↔ Fuzzel launcher colors

### **Step 6.3: Performance and Stability Testing**
- **Theme switching speed**: Should be fast
- **Application startup**: No delays
- **Memory usage**: No increased overhead
- **File watching**: Proper updates on wallpaper change

---

## **Phase 7: Documentation and Cleanup**

### **Step 7.1: Document Compatible Applications**
Create list of tested applications:
- ✅ Working applications
- ❌ Applications with issues
- 🔧 Applications needing adjustments

### **Step 7.2: Clean Up Old Theme Files**
```fish
# Remove old Graphite theme dependencies (if not used elsewhere)
# Keep backups for rollback if needed
```

### **Step 7.3: Update DEVLOG**
Document the GTK theming integration in `dashboard/DEVLOG.md`

---

## **Expected Benefits**

1. **Unified Theming**: All GTK apps match Material You system
2. **Automatic Updates**: GTK colors change with wallpaper
3. **Modern Appearance**: libadwaita-style design for all GTK apps
4. **System Integration**: GTK apps match Waybar, Hyprland, terminal
5. **Future Proof**: Compatible with new GTK applications

---

## **Rollback Plan**

If issues occur:

1. **Restore settings**:
   ```fish
   cp gtk-3.0/settings.ini.backup gtk-3.0/settings.ini
   cp gtk-4.0/settings.ini.backup gtk-4.0/settings.ini
   ```

2. **Restore theme files**:
   ```fish
   cp gtk-3.0/gtk.css.backup gtk-3.0/gtk.css 2>/dev/null || true
   cp gtk-4.0/gtk.css.backup gtk-4.0/gtk.css 2>/dev/null || true
   ```

3. **Remove matugen template**:
   - Comment out `[templates.adw-gtk]` in `matugen/config.toml`
   - Restore original GTK template sections if they existed

---

## **Implementation Checklist**

- [ ] Install adw-gtk-theme package
- [ ] Backup current configuration
- [ ] Create adw-gtk matugen template
- [ ] Update matugen config.toml
- [ ] Update GTK 3 settings.ini
- [ ] Update GTK 4 settings.ini
- [ ] Create GTK 4 symlink
- [ ] Generate initial theme
- [ ] Test GTK 3 applications
- [ ] Test GTK 4 applications
- [ ] Test theme switching
- [ ] Verify system integration
- [ ] Update documentation
- [ ] Clean up old files

---

**References**:
- [matugen-themes #19](https://github.com/InioX/matugen-themes/issues/19)
- [adw-colors HOWTO](https://github.com/lassekongo83/adw-colors/blob/main/HOWTO.md)
- [libadwaita color documentation](https://gitlab.gnome.org/GNOME/libadwaita/-/blob/main/src/stylesheet/_colors.scss) 
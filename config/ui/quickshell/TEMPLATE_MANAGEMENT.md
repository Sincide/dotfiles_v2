# QuickShell Template Management Guide

**CRITICAL: Understanding Template vs Non-Template Files for Theme Updates**

This document outlines which QuickShell files are managed by matugen templates and which are static, ensuring proper theme integration without breaking functionality after wallpaper changes.

---

## 🎨 Template System Overview

Your dotfiles use **matugen** to generate Material Design 3 colors from wallpapers. Some QuickShell files are **template-generated** (automatically overwritten) while others are **static** (manually maintained).

### Template Flow:
1. **Wallpaper Change** → `matugen image wallpaper.jpg`
2. **Color Generation** → Material Design 3 palette created
3. **Template Processing** → Specific files regenerated with new colors
4. **Static Files** → Remain unchanged, use color references

---

## 📁 File Management Categories

### ✅ TEMPLATE-MANAGED FILES (Auto-Generated)
**These files are OVERWRITTEN on every theme update:**

```
~/dotfiles/config/ui/quickshell/Bar.qml
    ↳ Generated from: ~/dotfiles/config/themes/matugen/templates/quickshell-bar.template
    ↳ Contains: Hardcoded hex colors from current theme
    ↳ WARNING: Manual edits will be LOST on theme change
```

**Color Source:**
```qml
// These get replaced with actual hex values
property var colors: {
    "background": "{{colors.background.default.hex}}",     // → "#19120c" 
    "surface": "{{colors.surface.default.hex}}",          // → "#261e18"
    "primary": "{{colors.primary.default.hex}}",          // → "#fdb876"
    "on_surface": "{{colors.on_surface.default.hex}}",    // → "#efe0d5"
    "outline": "{{colors.outline.default.hex}}",          // → "#9e8e81"
    "surface_container": "{{colors.surface_container.default.hex}}", // → "#312822"
    "on_primary": "{{colors.on_primary.default.hex}}"     // → "#4a2800"
}
```

### 🔒 STATIC FILES (Manual Management)
**These files are NOT overwritten - safe to edit:**

```
~/dotfiles/config/ui/quickshell/
├── shell.qml                    ✅ SAFE - Entry point, no colors
├── components/
│   ├── ClockWidget.qml          ✅ SAFE - Uses color properties
│   ├── WorkspaceWidget.qml      ✅ SAFE - Uses color properties  
│   ├── WindowWidget.qml         ✅ SAFE - Uses color properties
│   ├── WeatherWidget.qml        ✅ SAFE - Uses color properties
│   ├── SystemStatsWidget.qml    ✅ SAFE - Uses color properties
│   ├── NetworkWidget.qml        ✅ SAFE - Uses color properties
│   ├── AudioWidget.qml          ✅ SAFE - Uses color properties
│   ├── PowerWidget.qml          ✅ SAFE - Uses color properties
│   └── SystemWidget.qml         ✅ SAFE - Uses color properties
├── README.md                    ✅ SAFE - Documentation
├── PLANNED_FEATURES.md          ✅ SAFE - Documentation
├── TEMPLATE_MANAGEMENT.md       ✅ SAFE - This file
└── [research files]             ✅ SAFE - Documentation
```

---

## 🎯 Critical Development Rules

### ❌ DO NOT EDIT TEMPLATE FILES DIRECTLY
**Files that get regenerated:**
- `Bar.qml` - Generated from `quickshell-bar.template`
- Any future template-generated components

### ✅ SAFE TO EDIT - COMPONENT FILES
**Component files use color references, not hardcoded colors:**

```qml
// ✅ CORRECT - Uses passed color property
Rectangle {
    color: colors.surface || "#fallback"  // Gets color from Bar.qml
    border.color: colors.outline || "#fallback"
}

// ❌ WRONG - Hardcoded color (breaks on theme change)
Rectangle {
    color: "#261e18"  // This won't update with themes!
}
```

### 🔧 PROPER COLOR USAGE PATTERNS

**In Template Files (Bar.qml):**
```qml
// Template generates actual hex values
property var colors: {
    "background": "#19120c",    // From {{colors.background.default.hex}}
    "primary": "#fdb876"        // From {{colors.primary.default.hex}}
}
```

**In Component Files:**
```qml
// Components receive colors as properties
Rectangle {
    property var colors: ({})   // Passed from parent
    color: colors.background || "#fallback"
    
    Text {
        color: colors.on_surface || "#fallback"
    }
}
```

---

## 🔄 Template Update Workflow

### When Colors Change:
1. **Run matugen**: `matugen image /path/to/wallpaper.jpg`
2. **Template Regeneration**: `Bar.qml` automatically updated with new hex colors
3. **Component Updates**: Static components receive new colors via properties
4. **No Manual Work**: Color propagation is automatic

### Template Configuration:
```toml
# In ~/dotfiles/config/themes/matugen/config.toml
[templates.quickshell-bar]
input_path = "~/dotfiles/config/themes/matugen/templates/quickshell-bar.template"
output_path = "~/dotfiles/config/ui/quickshell/Bar.qml"
```

---

## 🚨 Development Best Practices

### ✅ Safe Development Patterns:

1. **Component Architecture**: Keep components separate from main bar
2. **Color Properties**: Always pass colors as properties, never hardcode
3. **Template Awareness**: Know which files are generated vs static
4. **Fallback Colors**: Always provide fallback colors for reliability
5. **Property Inheritance**: Use color references consistently

### ❌ Dangerous Patterns to Avoid:

1. **Editing Generated Files**: Never edit `Bar.qml` directly
2. **Hardcoded Colors**: Don't put hex colors in component files
3. **Template Mixing**: Don't mix template and static color definitions
4. **Missing Fallbacks**: Always provide fallback colors

---

## 📝 Future Template Expansion

### When Adding New Components:

1. **Decide Template vs Static**:
   - Template: Needs hardcoded colors (rare)
   - Static: Uses color properties (preferred)

2. **Template Creation Process**:
   ```bash
   # Create template file
   vim ~/dotfiles/config/themes/matugen/templates/quickshell-newcomponent.template
   
   # Add to matugen config
   vim ~/dotfiles/config/themes/matugen/config.toml
   # Add:
   # [templates.quickshell-newcomponent]
   # input_path = "~/dotfiles/config/themes/matugen/templates/quickshell-newcomponent.template" 
   # output_path = "~/dotfiles/config/ui/quickshell/NewComponent.qml"
   ```

3. **Static Component Process**:
   ```bash
   # Create static component
   vim ~/dotfiles/config/ui/quickshell/components/NewComponent.qml
   # Use: property var colors: ({})
   # Reference: colors.primary, colors.surface, etc.
   ```

### Component Color Standards:
```qml
// Standard color property structure for all components
Rectangle {
    id: componentContainer
    property var colors: ({})
    
    // Use semantic color names
    color: colors.surface || "#default"
    border.color: colors.outline || "#default"
    
    Text {
        color: colors.on_surface || "#default"
    }
}
```

---

## 🔍 Debugging Template Issues

### Common Problems:

1. **Colors Not Updating**: 
   - Check if editing template-generated file
   - Verify matugen config has correct paths
   - Run `matugen image wallpaper.jpg` manually

2. **Component Colors Missing**:
   - Ensure colors property is passed to component
   - Check fallback colors are defined
   - Verify color property names match

3. **Template Syntax Errors**:
   - Check template file for correct `{{colors.name.default.hex}}` syntax
   - Verify QML syntax in template
   - Test template generation manually

### Debug Commands:
```bash
# Test matugen generation
matugen image ~/dotfiles/assets/wallpapers/space/dark_space.jpg

# Check generated file
cat ~/dotfiles/config/ui/quickshell/Bar.qml | grep -A 10 "property var colors"

# Test quickshell loading
quickshell --version
quickshell  # Should load without errors
```

---

## 📋 Summary Checklist

**Before Theme Updates:**
- [ ] Identify which files are template-managed
- [ ] Backup any custom changes to template files
- [ ] Verify all components use color properties, not hardcoded colors

**After Theme Updates:**
- [ ] Check that Bar.qml has new hex color values
- [ ] Verify components receive and use new colors correctly
- [ ] Test quickshell loads without errors
- [ ] Confirm visual appearance matches new theme

**During Development:**
- [ ] Always create static components when possible
- [ ] Use color properties consistently
- [ ] Provide fallback colors in all components
- [ ] Document any new template files created

This template management system ensures your QuickShell interface remains perfectly themed while allowing safe customization and development of new features.
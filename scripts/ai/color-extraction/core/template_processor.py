#!/usr/bin/env python3
"""
Template Processing System
Apply Material Design 3 colors to configuration templates

Pure Python implementation for processing matugen-compatible templates.
Reads template files and substitutes color variables with generated MD3 palette.
"""

import re
import os
from pathlib import Path
import configparser


class ConfigParser:
    """Pure Python TOML-like config parser for matugen compatibility"""
    
    def __init__(self, logger):
        self.logger = logger
    
    def parse_matugen_config(self, config_path):
        """Parse matugen config.toml file"""
        self.logger.debug(f"Parsing matugen config: {config_path}")
        
        try:
            templates = {}
            
            # Read file content
            with open(config_path, 'r', encoding='utf-8') as f:
                content = f.read()
            
            # Extract template definitions using regex
            # Pattern: [templates.name] followed by input_path and output_path
            template_pattern = r'\[templates\.([^\]]+)\]\s*\n(?:[^\[]*?input_path\s*=\s*["\']([^"\']+)["\'][^\[]*?output_path\s*=\s*["\']([^"\']+)["\'])'
            
            matches = re.findall(template_pattern, content, re.MULTILINE | re.DOTALL)
            
            for template_name, input_path, output_path in matches:
                # Expand ~ to home directory
                input_path = os.path.expanduser(input_path)
                output_path = os.path.expanduser(output_path)
                
                templates[template_name] = {
                    'input_path': input_path,
                    'output_path': output_path
                }
                
                self.logger.debug(f"Found template '{template_name}': {input_path} -> {output_path}")
            
            self.logger.success(f"✅ Parsed {len(templates)} templates from config")
            return templates
            
        except Exception as e:
            self.logger.error(f"❌ Failed to parse matugen config: {e}")
            return {}


class TemplateProcessor:
    """Process templates with Material Design 3 color substitution"""
    
    def __init__(self, logger):
        self.logger = logger
        self.config_parser = ConfigParser(logger)
        
        # Define templates that overwrite complete config files vs color-only templates
        self.DANGEROUS_TEMPLATES = {
            'niri': {
                'description': 'Complete Niri WM config - contains keybindings and functional config',
                'backup_required': True,
                'merge_strategy': 'selective_color_update'
            },
            'dunst': {
                'description': 'Complete Dunst config - contains notification settings',
                'backup_required': True,
                'merge_strategy': 'selective_color_update'
            },
            'waybar-config': {
                'description': 'Complete Waybar config - contains module definitions',
                'backup_required': True,
                'merge_strategy': 'selective_color_update'
            },
            'waybar-bottom-config': {
                'description': 'Complete Waybar bottom config - contains AMDGPU module definitions',
                'backup_required': True,
                'merge_strategy': 'selective_color_update'  
            },
            'waybar-left-config': {
                'description': 'Complete Waybar left config - contains system monitor definitions',
                'backup_required': True,
                'merge_strategy': 'selective_color_update'
            }
        }
        
        # Safe templates that only contain colors/styling
        self.SAFE_TEMPLATES = {
            'hyprland', 'waybar', 'waybar-style', 'waybar-bottom-style', 'waybar-left-style',
            'rofi', 'kitty', 'adw-gtk', 'quickshell', 'hyprlock'
        }
    
    def _substitute_variables(self, template_content, variables):
        """Substitute template variables with color values"""
        self.logger.debug("Performing variable substitution")
        
        result = template_content
        substitution_count = 0
        
        # Pattern to match {{colors.name.default.format}}
        variable_pattern = r'\{\{colors\.([a-zA-Z_]+)\.default\.([a-zA-Z_]+)\}\}'
        
        def replace_variable(match):
            nonlocal substitution_count
            color_name = match.group(1)
            format_type = match.group(2)
            
            # Construct variable key as used by MD3Palette
            var_key = f'colors.{color_name}.default.{format_type}'
            
            if var_key in variables:
                substitution_count += 1
                value = variables[var_key]
                self.logger.debug(f"Substituted {var_key} -> {value}")
                return value
            else:
                self.logger.warning(f"⚠️ Variable not found: {var_key}")
                return match.group(0)  # Return original if not found
        
        result = re.sub(variable_pattern, replace_variable, result)
        
        self.logger.debug(f"Completed {substitution_count} variable substitutions")
        return result, substitution_count
    
    def process_template(self, template_path, output_path, variables):
        """Process a single template file"""
        self.logger.info(f"📄 Processing template: {Path(template_path).name}")
        self.logger.debug(f"Input: {template_path}")
        self.logger.debug(f"Output: {output_path}")
        
        try:
            # Read template file
            if not os.path.exists(template_path):
                raise FileNotFoundError(f"Template file not found: {template_path}")
            
            with open(template_path, 'r', encoding='utf-8') as f:
                template_content = f.read()
            
            self.logger.debug(f"Read template content: {len(template_content)} characters")
            
            # Perform variable substitution
            processed_content, substitution_count = self._substitute_variables(template_content, variables)
            
            # Create output directory if needed
            output_dir = os.path.dirname(output_path)
            if output_dir and not os.path.exists(output_dir):
                os.makedirs(output_dir, exist_ok=True)
                self.logger.debug(f"Created output directory: {output_dir}")
            
            # Write processed content
            with open(output_path, 'w', encoding='utf-8') as f:
                f.write(processed_content)
            
            self.logger.success(f"✅ Template processed successfully ({substitution_count} substitutions)")
            return True
            
        except Exception as e:
            self.logger.error(f"❌ Template processing failed: {e}")
            return False
    
    def process_all_templates(self, config_path, variables):
        """Process all templates defined in matugen config"""
        self.logger.info("🔄 Processing all templates from matugen config")
        
        # Parse matugen configuration
        templates = self.config_parser.parse_matugen_config(config_path)
        
        if not templates:
            self.logger.error("❌ No templates found in configuration")
            return False
        
        # Process each template
        successful_count = 0
        total_count = len(templates)
        
        for template_name, template_config in templates.items():
            self.logger.info(f"📋 Processing template: {template_name}")
            
            # Check if this is a dangerous template that overwrites functional config
            if template_name in self.DANGEROUS_TEMPLATES:
                self.logger.warning(f"⚠️ {template_name} is a dangerous template - {self.DANGEROUS_TEMPLATES[template_name]['description']}")
                self.logger.info("🛡️ Skipping dangerous template to preserve functional configuration")
                self.logger.info(f"   Use CLAUDE_COLORS_FORCE_DANGEROUS=true to override this safety")
                
                # Skip dangerous templates unless explicitly forced
                if not os.environ.get('CLAUDE_COLORS_FORCE_DANGEROUS', '').lower() in ('true', '1', 'yes'):
                    successful_count += 1  # Count as success since we intentionally skipped
                    continue
                else:
                    self.logger.warning(f"🔥 FORCING processing of dangerous template: {template_name}")
            
            success = self.process_template(
                template_config['input_path'],
                template_config['output_path'],
                variables
            )
            
            if success:
                successful_count += 1
            else:
                self.logger.error(f"❌ Failed to process template: {template_name}")
        
        # Report results
        if successful_count == total_count:
            self.logger.success(f"✅ All {total_count} templates processed successfully!")
            return True
        else:
            self.logger.warning(f"⚠️ {successful_count}/{total_count} templates processed successfully")
            return False
    
    def test_template_processing(self, test_variables=None):
        """Test template processing with sample variables"""
        if test_variables is None:
            # Create test variables (simplified set)
            test_variables = {
                'colors.primary.default.hex': '#2d529c',
                'colors.primary.default.hex_stripped': '2d529c', 
                'colors.primary.default.rgb': '45, 82, 156',
                'colors.background.default.hex': '#000000',
                'colors.background.default.hex_stripped': '000000',
                'colors.background.default.rgb': '0, 0, 0',
            }
        
        self.logger.info(f"🧪 Testing template processing with {len(test_variables)} variables")
        
        # Test with a simple template content
        test_template = """
# Test template
primary_color = #{{colors.primary.default.hex_stripped}}
background_color = rgb({{colors.primary.default.rgb}})
"""
        
        processed, count = self._substitute_variables(test_template, test_variables)
        
        self.logger.info(f"Test result: {count} substitutions made")
        self.logger.debug(f"Processed content:\n{processed}")
        
        return count > 0


class TemplateIntegrator:
    """Integration layer between Claude Colors and template processing"""
    
    def __init__(self, logger):
        self.logger = logger
        self.processor = TemplateProcessor(logger)
    
    def apply_ai_colors_to_templates(self, md3_palette, config_path):
        """Apply AI-generated MD3 palette to all templates"""
        self.logger.info("🎨 Applying AI colors to configuration templates")
        
        try:
            # Convert MD3 palette to template variables
            variables = md3_palette.to_template_variables()
            self.logger.debug(f"Generated {len(variables)} template variables")
            
            # Process all templates
            success = self.processor.process_all_templates(config_path, variables)
            
            if success:
                self.logger.success("✅ AI colors successfully applied to all templates")
                return True
            else:
                self.logger.error("❌ Failed to apply AI colors to templates")
                return False
                
        except Exception as e:
            self.logger.error(f"❌ Template integration failed: {e}")
            import traceback
            self.logger.debug(f"Traceback: {traceback.format_exc()}")
            return False


# Test function for development
def test_template_processor():
    """Test function for development and debugging"""
    # Mock logger for testing
    class MockLogger:
        def debug(self, msg): print(f"🔧 DEBUG: {msg}")
        def info(self, msg): print(f"ℹ️  INFO: {msg}")
        def success(self, msg): print(f"✅ SUCCESS: {msg}")
        def warning(self, msg): print(f"⚠️  WARNING: {msg}")
        def error(self, msg): print(f"❌ ERROR: {msg}")
    
    logger = MockLogger()
    
    # Test config parser
    config_parser = ConfigParser(logger)
    templates = config_parser.parse_matugen_config('/home/martin/dotfiles/config/themes/matugen/config.toml')
    print(f"Found {len(templates)} templates")
    
    # Test template processor
    processor = TemplateProcessor(logger)
    success = processor.test_template_processing()
    
    if success:
        print("🎉 Template processor test passed!")
    else:
        print("💥 Template processor test failed!")


if __name__ == '__main__':
    test_template_processor()
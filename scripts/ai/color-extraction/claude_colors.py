#!/usr/bin/env python3
"""
Claude Colors - AI-Powered Semantic Color Extraction
Independent color palette generation using Claude Code vision intelligence

Completely standalone system that generates Material Design 3 color palettes
from wallpapers using semantic image understanding and color theory.

Author: Claude Code AI Assistant
Created: 2025-08-10
License: MIT

IMPORTANT: This is an independent AI system with matugen fallback for safety during development.
"""

import sys
import os
import subprocess
import json
import time
from datetime import datetime
from pathlib import Path
import argparse


class DebugLogger:
    """Comprehensive debug logging system"""
    
    def __init__(self, debug_enabled=False):
        self.debug_enabled = debug_enabled
        self.log_file = None
        self.start_time = time.time()
        
        # Create debug log file if debug enabled
        if self.debug_enabled:
            log_dir = Path.home() / "dotfiles" / "logs"
            log_dir.mkdir(exist_ok=True)
            timestamp = datetime.now().strftime("%Y%m%d_%H%M%S")
            self.log_file = log_dir / f"claude_colors_debug_{timestamp}.log"
            self.info("=== Claude Colors Debug Session Started ===")
            self.info(f"Command: {' '.join(sys.argv)}")
    
    def _timestamp(self):
        elapsed = time.time() - self.start_time
        return f"[{elapsed:6.3f}s]"
    
    def _log(self, level, message):
        timestamp = self._timestamp()
        log_line = f"{timestamp} [{level}] {message}"
        
        if self.debug_enabled:
            print(f"🔧 {log_line}", file=sys.stderr)
            if self.log_file:
                with open(self.log_file, 'a') as f:
                    f.write(f"{log_line}\n")
    
    def debug(self, message):
        self._log("DEBUG", message)
    
    def info(self, message):
        self._log("INFO", message)
    
    def warning(self, message):
        self._log("WARN", message)
    
    def error(self, message):
        self._log("ERROR", message)
    
    def success(self, message):
        self._log("SUCCESS", message)


class MatugenFallback:
    """Safety fallback system using matugen (temporary during development)"""
    
    def __init__(self, logger):
        self.logger = logger
        self.matugen_path = self._find_matugen()
    
    def _find_matugen(self):
        """Find system matugen binary"""
        possible_paths = [
            "/usr/bin/matugen",
            "/usr/local/bin/matugen", 
            "/bin/matugen"
        ]
        
        for path in possible_paths:
            if os.path.exists(path) and os.access(path, os.X_OK):
                self.logger.debug(f"Found system matugen at: {path}")
                return path
        
        # Try which command
        try:
            result = subprocess.run(["which", "matugen"], 
                                  capture_output=True, text=True)
            if result.returncode == 0:
                path = result.stdout.strip()
                self.logger.debug(f"Found matugen via which: {path}")
                return path
        except Exception as e:
            self.logger.error(f"Error finding matugen: {e}")
        
        return None
    
    def is_available(self):
        """Check if matugen fallback is available"""
        return self.matugen_path is not None
    
    def execute(self, args):
        """Execute matugen with exact same arguments"""
        if not self.is_available():
            self.logger.error("Matugen fallback not available!")
            return 1
        
        self.logger.info("🔄 Falling back to system matugen")
        self.logger.debug(f"Executing: {self.matugen_path} {' '.join(args)}")
        
        try:
            # Execute matugen with exact same arguments
            result = subprocess.run([self.matugen_path] + args)
            exit_code = result.returncode
            
            if exit_code == 0:
                self.logger.success("✅ Matugen fallback completed successfully")
            else:
                self.logger.error(f"❌ Matugen fallback failed with exit code: {exit_code}")
            
            return exit_code
            
        except Exception as e:
            self.logger.error(f"❌ Matugen fallback execution failed: {e}")
            return 1


class ClaudeColors:
    """Main Claude Code AI-powered semantic color extraction system"""
    
    def __init__(self, debug=False):
        self.logger = DebugLogger(debug)
        self.fallback = MatugenFallback(self.logger)
        
        # Environment variable overrides
        if os.environ.get('CLAUDE_COLORS_DEBUG', '').lower() in ('true', '1', 'yes'):
            self.logger.debug_enabled = True
            self.logger.info("Debug mode enabled via CLAUDE_COLORS_DEBUG environment variable")
    
    def parse_arguments(self):
        """Parse command line arguments with matugen compatibility"""
        parser = argparse.ArgumentParser(
            description="Claude Colors - AI-powered semantic color extraction",
            formatter_class=argparse.RawDescriptionHelpFormatter,
            epilog="""
Claude Colors - Semantic Color Intelligence
===========================================

Independent AI-powered color palette generation using Claude Code vision.
Generates Material Design 3 compliant colors from semantic image understanding.

Environment Variables:
  CLAUDE_COLORS_DEBUG=true    Enable comprehensive debug logging
  CLAUDE_COLORS_FORCE=true    Force AI processing (skip matugen fallback)
  
Examples:
  %(prog)s image wallpaper.jpg
  %(prog)s image --config config.toml wallpaper.jpg
  %(prog)s --debug image wallpaper.jpg
            """
        )
        
        # Debug flag
        parser.add_argument('--debug', action='store_true',
                          help='Enable comprehensive debug logging')
        
        # Matugen compatibility flags
        parser.add_argument('--config', '-c', type=str,
                          help='Configuration file path (matugen compatible)')
        
        # Subcommand for image processing
        subparsers = parser.add_subparsers(dest='command', help='Available commands')
        
        # Image command (main matugen functionality)
        image_parser = subparsers.add_parser('image', help='Process image for color extraction')
        image_parser.add_argument('--config', '-c', type=str,
                                help='Configuration file path')
        image_parser.add_argument('image_path', type=str,
                                help='Path to wallpaper image')
        
        return parser.parse_args()
    
    def validate_inputs(self, args):
        """Validate input arguments and files"""
        self.logger.debug("Validating input arguments and files")
        
        if not args.command:
            self.logger.error("No command specified (expected 'image')")
            return False
        
        if args.command != 'image':
            self.logger.error(f"Unknown command: {args.command}")
            return False
        
        # Check image file exists
        if not os.path.exists(args.image_path):
            self.logger.error(f"Image file not found: {args.image_path}")
            return False
        
        # Check if image is readable
        if not os.access(args.image_path, os.R_OK):
            self.logger.error(f"Image file not readable: {args.image_path}")
            return False
        
        # Validate config file if specified
        if args.config:
            if not os.path.exists(args.config):
                self.logger.error(f"Config file not found: {args.config}")
                return False
        
        self.logger.success("✅ Input validation passed")
        return True
    
    def should_use_ai(self, args):
        """Determine if AI processing should be used"""
        # For now, always fallback to matugen during development
        # This ensures zero risk to existing workflow
        
        # Force AI mode (for testing)
        if os.environ.get('CLAUDE_COLORS_FORCE', '').lower() in ('true', '1', 'yes'):
            self.logger.info("🤖 Claude Colors AI processing FORCED via environment variable")
            return True
        
        # Default: use matugen fallback for safety
        self.logger.info("🔄 Using matugen fallback (AI processing disabled by default)")
        return False
    
    def process_image_ai(self, args):
        """AI-powered image processing using Claude Code vision with caching"""
        self.logger.info("🤖 Starting AI image processing")
        self.logger.debug(f"Image: {args.image_path}")
        self.logger.debug(f"Config: {args.config}")
        
        try:
            # Import required modules
            import sys
            from pathlib import Path
            core_path = Path(__file__).parent / "core"
            sys.path.insert(0, str(core_path))
            from vision_analyzer import ClaudeVisionAnalyzer
            from cache_manager import CacheManager
            from md3_generator import MD3Generator
            from template_processor import TemplateIntegrator
            
            # Initialize cache manager
            cache_manager = CacheManager(self.logger)
            
            # Check cache first
            cached_result = cache_manager.get_cached_analysis(args.image_path)
            if cached_result:
                self.logger.info("⚡ Using cached analysis (instant theming!)")
                # Use cached analysis and palette
                analysis_data = cached_result['analysis']
                palette_data = cached_result['palette']
                
                self.logger.info(f"   📂 Cached category: {analysis_data.get('category', 'unknown')}")
                self.logger.info(f"   🎭 Cached mood: {analysis_data.get('mood', 'unknown')}")
                self.logger.info(f"   🌡️ Cached temperature: {analysis_data.get('color_temperature', 'unknown')}")
                self.logger.info(f"   🎨 Cached colors: {', '.join(analysis_data.get('dominant_colors', [])[:3])}")
                
                # Apply cached palette to templates
                template_integrator = TemplateIntegrator(self.logger)
                config_path = args.config if args.config else "/home/martin/dotfiles/config/themes/matugen/config.toml"
                
                success = template_integrator.apply_ai_colors_to_templates(palette_data, config_path)
                if success:
                    self.logger.success("✅ Cached AI color processing completed successfully!")
                    self.logger.info("🎉 All configuration files updated with cached AI colors")
                    self._restart_applications(args.image_path)
                    return True
                else:
                    self.logger.error("❌ Template processing failed with cached data")
                    return False
            
            # No cache - perform fresh AI analysis
            self.logger.info("🔍 No cache found - performing fresh Claude Code vision analysis...")
            
            # Initialize vision analyzer
            analyzer = ClaudeVisionAnalyzer(self.logger)
            
            # Perform AI vision analysis
            analysis = analyzer.analyze_image(args.image_path)
            
            if not analysis.success:
                self.logger.error(f"❌ AI vision analysis failed: {analysis.error_message}")
                return False
            
            self.logger.success("✅ AI vision analysis completed successfully")
            self.logger.info(f"   📂 Detected category: {analysis.category}")
            self.logger.info(f"   🎭 Mood: {analysis.mood}")
            self.logger.info(f"   🌡️ Color temperature: {analysis.color_temperature}")
            self.logger.info(f"   🎨 Dominant colors: {', '.join(analysis.dominant_colors[:3])}")
            
            # Generate Material Design 3 palette from AI analysis
            self.logger.info("🎨 Generating Material Design 3 color palette...")
            md3_generator = MD3Generator(self.logger)
            
            try:
                palette = md3_generator.generate_palette(analysis.dominant_colors, mode="dark")
                self.logger.success("✅ MD3 palette generated successfully")
                
                # Apply colors to templates
                self.logger.info("📄 Processing configuration templates...")
                template_integrator = TemplateIntegrator(self.logger)
                
                # Use matugen config path if provided, otherwise use default
                config_path = args.config if args.config else "/home/martin/dotfiles/config/themes/matugen/config.toml"
                
                success = template_integrator.apply_ai_colors_to_templates(palette, config_path)
                
                if success:
                    self.logger.success("✅ AI color processing completed successfully!")
                    self.logger.info("🎉 All configuration files updated with AI-generated colors")
                    
                    # Store results in cache for future instant access
                    analysis_result = {
                        'category': analysis.category,
                        'mood': analysis.mood,
                        'dominant_colors': analysis.dominant_colors,
                        'color_temperature': analysis.color_temperature,
                        'contrast_level': analysis.contrast_level,
                        'subject_matter': analysis.subject_matter,
                        'atmosphere': analysis.atmosphere
                    }
                    cache_manager.store_analysis(args.image_path, analysis_result, palette)
                    
                    # Restart applications to apply new colors (use existing reload_apps.sh)
                    self.logger.info("🔄 Restarting applications to apply new theme...")
                    self._restart_applications(args.image_path)
                    
                    return True
                else:
                    self.logger.error("❌ Template processing failed")
                    return False
                    
            except Exception as e:
                self.logger.error(f"❌ MD3 color generation failed: {e}")
                import traceback
                self.logger.debug(f"Traceback: {traceback.format_exc()}")
                return False
            
        except ImportError as e:
            self.logger.error(f"❌ Failed to import vision analyzer: {e}")
            return False
        except Exception as e:
            self.logger.error(f"❌ Unexpected error in AI processing: {e}")
            import traceback
            self.logger.debug(f"Traceback: {traceback.format_exc()}")
            return False
    
    def _restart_applications(self, wallpaper_path):
        """Restart applications using existing reload_apps.sh script"""
        try:
            # Save wallpaper path to cache (same as wallpaper_manager.sh does)
            cache_dir = Path.home() / ".cache" / "wallpaper"
            cache_dir.mkdir(exist_ok=True)
            with open(cache_dir / "current_wallpaper", 'w') as f:
                f.write(str(wallpaper_path))
            
            # Use existing reload_apps.sh script
            reload_script = Path.home() / "dotfiles" / "scripts" / "theming" / "reload_apps.sh"
            
            if reload_script.exists():
                self.logger.debug(f"Using reload script: {reload_script}")
                result = subprocess.run([str(reload_script)], capture_output=True, text=True)
                
                if result.returncode == 0:
                    self.logger.success("✅ Applications restarted successfully")
                else:
                    self.logger.warning(f"⚠️ Reload script returned {result.returncode}: {result.stderr}")
            else:
                self.logger.warning("⚠️ reload_apps.sh not found, skipping application restart")
                
        except Exception as e:
            self.logger.error(f"❌ Failed to restart applications: {e}")
    
    def run(self):
        """Main execution function"""
        try:
            self.logger.info("🚀 Claude Colors starting")
            
            # Parse arguments
            args = self.parse_arguments()
            
            # Enable debug if requested
            if args.debug:
                self.logger.debug_enabled = True
                self.logger.info("Debug mode enabled via --debug flag")
            
            # Validate inputs
            if not self.validate_inputs(args):
                return 1
            
            # Check if fallback is available
            if not self.fallback.is_available():
                self.logger.error("❌ System matugen not found - cannot provide fallback!")
                self.logger.error("Please install matugen or set CLAUDE_COLORS_FORCE=true for AI-only mode")
                return 1
            
            # Determine processing method
            if self.should_use_ai(args):
                # Try AI processing
                if self.process_image_ai(args):
                    self.logger.success("✅ AI processing completed successfully")
                    return 0
                else:
                    self.logger.warning("⚠️ AI processing failed, falling back to matugen")
            
            # Fallback to matugen
            fallback_args = sys.argv[1:]  # Pass through all original arguments
            return self.fallback.execute(fallback_args)
            
        except KeyboardInterrupt:
            self.logger.info("🛑 Interrupted by user")
            return 130  # Standard exit code for SIGINT
        
        except Exception as e:
            self.logger.error(f"💥 Unexpected error: {e}")
            import traceback
            self.logger.debug(f"Traceback: {traceback.format_exc()}")
            
            # Try fallback on any error
            if self.fallback.is_available():
                self.logger.info("🔄 Attempting matugen fallback after error")
                fallback_args = sys.argv[1:]
                return self.fallback.execute(fallback_args)
            
            return 1


def main():
    """Entry point"""
    # Check for debug mode from environment or arguments
    debug_mode = (
        '--debug' in sys.argv or
        os.environ.get('CLAUDE_COLORS_DEBUG', '').lower() in ('true', '1', 'yes')
    )
    
    # Create and run Claude Colors
    claude_colors = ClaudeColors(debug=debug_mode)
    exit_code = claude_colors.run()
    
    if debug_mode:
        print(f"🔚 Claude Colors finished with exit code: {exit_code}", file=sys.stderr)
    
    sys.exit(exit_code)


if __name__ == '__main__':
    main()
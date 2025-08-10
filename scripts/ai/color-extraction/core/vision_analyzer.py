#!/usr/bin/env python3
"""
Claude Code Vision Analyzer
AI-powered semantic image analysis for color extraction

Uses Claude Code CLI to analyze wallpapers and understand their content,
mood, and visual characteristics for intelligent color palette generation.
"""

import subprocess
import json
import base64
from pathlib import Path
import time


class VisionAnalysis:
    """Container for vision analysis results"""
    
    def __init__(self):
        self.category = None        # space, nature, gaming, minimal, dark, abstract
        self.mood = None           # energetic, calm, mysterious, vibrant, etc.
        self.dominant_colors = []  # Primary colors identified by AI
        self.subject_matter = None # Main subjects in the image
        self.atmosphere = None     # Overall atmosphere/feeling
        self.color_temperature = None  # warm, cool, neutral
        self.contrast_level = None # high, medium, low
        self.analysis_text = None  # Raw AI analysis text
        self.success = False       # Whether analysis completed successfully
        self.error_message = None  # Error details if failed


class ClaudeVisionAnalyzer:
    """AI vision analysis using Claude Code CLI subprocess integration"""
    
    def __init__(self, logger):
        self.logger = logger
        
    def _check_claude_code_availability(self):
        """Check if Claude Code CLI is available"""
        try:
            # Test if claude command exists and is accessible
            result = subprocess.run(
                ['claude', '--version'], 
                capture_output=True, 
                text=True, 
                timeout=5
            )
            if result.returncode == 0:
                self.logger.debug(f"Claude Code CLI available: {result.stdout.strip()}")
                return True
            else:
                self.logger.error(f"Claude Code CLI check failed: {result.stderr}")
                return False
                
        except FileNotFoundError:
            self.logger.error("Claude Code CLI not found in PATH")
            return False
        except subprocess.TimeoutExpired:
            self.logger.error("Claude Code CLI check timed out")
            return False
        except Exception as e:
            self.logger.error(f"Error checking Claude Code CLI: {e}")
            return False
    
    def _create_vision_prompt(self):
        """Create a detailed prompt for AI vision analysis"""
        return """
Analyze this wallpaper image for semantic color extraction. Provide detailed analysis in the following JSON format:

{
    "category": "space|nature|gaming|minimal|dark|abstract",
    "mood": "description of overall mood/feeling",
    "dominant_colors": ["#hex1", "#hex2", "#hex3"],
    "subject_matter": "main subjects/elements in the image",
    "atmosphere": "overall atmosphere description",
    "color_temperature": "warm|cool|neutral",
    "contrast_level": "high|medium|low",
    "reasoning": "explanation of color choices and categorization"
}

Focus on:
1. **Category Detection**: Is this space/cosmic, nature/organic, gaming/tech, minimal/clean, dark/OLED, or abstract/artistic?
2. **Color Psychology**: What colors would best complement this image's mood and atmosphere?
3. **Dominant Colors**: What are the most prominent and important colors that define this image? Please provide actual hex codes.
4. **Visual Harmony**: What color palette would create the best visual harmony with this wallpaper?

Be specific about hex color codes when possible, and consider Material Design 3 color principles.
"""
    
    def _execute_claude_vision(self, image_path, prompt):
        """Execute Claude Code CLI with vision analysis"""
        try:
            self.logger.debug(f"Executing Claude Code vision analysis on: {image_path}")
            
            # Create a combined prompt that includes image reference and analysis request
            combined_prompt = f"I'm uploading an image file at path {image_path}. {prompt}"
            
            # Construct correct Claude Code CLI command
            cmd = ['claude', '--print', '--output-format', 'json', combined_prompt, image_path]
            
            self.logger.debug(f"Command: claude --print --output-format json [prompt] {image_path}")
            
            # Execute with timeout
            result = subprocess.run(
                cmd,
                capture_output=True,
                text=True,
                timeout=60  # 60 second timeout for AI analysis
            )
            
            self.logger.debug(f"Claude exit code: {result.returncode}")
            if result.stdout:
                self.logger.debug(f"Claude stdout (first 200 chars): {result.stdout[:200]}")
            if result.stderr:
                self.logger.debug(f"Claude stderr: {result.stderr}")
            
            if result.returncode == 0:
                self.logger.success("✅ Claude Code vision analysis completed")
                
                # Try to parse as JSON first
                try:
                    response_data = json.loads(result.stdout.strip())
                    # Handle different Claude response formats
                    if isinstance(response_data, dict):
                        if response_data.get('type') == 'result':
                            return response_data.get('result', '')
                        elif 'result' in response_data:
                            return response_data['result']
                        else:
                            # Assume the whole response is the result
                            return result.stdout.strip()
                    else:
                        return result.stdout.strip()
                except json.JSONDecodeError:
                    # Return raw output if not JSON
                    self.logger.debug("Response not JSON, returning raw output")
                    return result.stdout.strip()
            else:
                error_msg = f"Claude Code failed with exit code {result.returncode}: {result.stderr}"
                self.logger.error(error_msg)
                return None
                
        except subprocess.TimeoutExpired:
            error_msg = "Claude Code vision analysis timed out (60s limit)"
            self.logger.error(error_msg)
            return None
        except Exception as e:
            error_msg = f"Error executing Claude Code: {e}"
            self.logger.error(error_msg)
            return None
    
    def _parse_ai_response(self, response_text):
        """Parse AI response into structured analysis"""
        try:
            # Try to parse as JSON first
            if response_text.startswith('{') and response_text.endswith('}'):
                data = json.loads(response_text)
                self.logger.debug("Successfully parsed JSON response")
                return data
            
            # If not JSON, try to extract JSON from response
            import re
            json_match = re.search(r'\{.*\}', response_text, re.DOTALL)
            if json_match:
                json_str = json_match.group()
                data = json.loads(json_str)
                self.logger.debug("Successfully extracted JSON from response")
                return data
            
            # If no JSON found, create basic analysis from text
            self.logger.warning("No JSON found in response, creating basic analysis")
            return {
                "category": "abstract",  # Default fallback
                "mood": "neutral",
                "dominant_colors": ["#666666", "#888888", "#aaaaaa"],  # Neutral defaults
                "subject_matter": "unknown",
                "atmosphere": "neutral",
                "color_temperature": "neutral",
                "contrast_level": "medium",
                "reasoning": f"AI response parsing failed. Raw response: {response_text[:200]}..."
            }
            
        except json.JSONDecodeError as e:
            self.logger.error(f"JSON parsing failed: {e}")
            return None
        except Exception as e:
            self.logger.error(f"Error parsing AI response: {e}")
            return None
    
    def analyze_image(self, image_path):
        """Main method to analyze image and return structured results"""
        self.logger.info(f"🔍 Starting AI vision analysis of: {Path(image_path).name}")
        
        analysis = VisionAnalysis()
        start_time = time.time()
        
        try:
            # Validate image exists
            if not Path(image_path).exists():
                error_msg = f"Image file not found: {image_path}"
                self.logger.error(error_msg)
                analysis.error_message = error_msg
                return analysis
            
            # Check Claude Code availability
            if not self._check_claude_code_availability():
                error_msg = "Claude Code CLI not available"
                self.logger.error(error_msg)
                analysis.error_message = error_msg
                return analysis
            
            # Create analysis prompt
            prompt = self._create_vision_prompt()
            self.logger.debug("Created vision analysis prompt")
            
            # Execute Claude Code vision analysis
            response = self._execute_claude_vision(image_path, prompt)
            if not response:
                error_msg = "Claude Code vision analysis failed"
                analysis.error_message = error_msg
                return analysis
            
            # Parse AI response
            parsed_data = self._parse_ai_response(response)
            if not parsed_data:
                error_msg = "Failed to parse AI response"
                analysis.error_message = error_msg
                return analysis
            
            # Populate analysis results
            analysis.category = parsed_data.get('category', 'abstract')
            analysis.mood = parsed_data.get('mood', 'neutral')
            analysis.dominant_colors = parsed_data.get('dominant_colors', [])
            analysis.subject_matter = parsed_data.get('subject_matter', 'unknown')
            analysis.atmosphere = parsed_data.get('atmosphere', 'neutral')
            analysis.color_temperature = parsed_data.get('color_temperature', 'neutral')
            analysis.contrast_level = parsed_data.get('contrast_level', 'medium')
            analysis.analysis_text = response
            analysis.success = True
            
            elapsed_time = time.time() - start_time
            self.logger.success(f"✅ Vision analysis completed in {elapsed_time:.2f}s")
            self.logger.info(f"   📂 Category: {analysis.category}")
            self.logger.info(f"   🎭 Mood: {analysis.mood}")
            self.logger.info(f"   🎨 Colors: {', '.join(analysis.dominant_colors[:3])}")
            
            return analysis
            
        except Exception as e:
            error_msg = f"Unexpected error during vision analysis: {e}"
            self.logger.error(error_msg)
            analysis.error_message = error_msg
            return analysis
    
    def test_integration(self):
        """Test Claude Code CLI integration without processing images"""
        self.logger.info("🧪 Testing Claude Code CLI integration")
        
        if self._check_claude_code_availability():
            self.logger.success("✅ Claude Code CLI integration test passed")
            return True
        else:
            self.logger.error("❌ Claude Code CLI integration test failed")
            return False


# Test function for development
def test_vision_analyzer():
    """Test function for development and debugging"""
    from pathlib import Path
    import sys
    
    # Add parent directory to path for imports
    sys.path.append(str(Path(__file__).parent.parent))
    
    # Mock logger for testing
    class MockLogger:
        def debug(self, msg): print(f"🔧 DEBUG: {msg}")
        def info(self, msg): print(f"ℹ️  INFO: {msg}")
        def success(self, msg): print(f"✅ SUCCESS: {msg}")
        def warning(self, msg): print(f"⚠️  WARNING: {msg}")
        def error(self, msg): print(f"❌ ERROR: {msg}")
    
    logger = MockLogger()
    analyzer = ClaudeVisionAnalyzer(logger)
    
    # Test CLI integration
    analyzer.test_integration()


if __name__ == '__main__':
    test_vision_analyzer()
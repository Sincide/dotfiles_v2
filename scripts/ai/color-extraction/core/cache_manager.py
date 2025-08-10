#!/usr/bin/env python3
"""
Cache Manager for AI Color Analysis
Intelligent caching system for wallpaper analysis results

Provides instant theme switching for previously analyzed wallpapers
with cache invalidation based on file metadata.
"""

import os
import json
import hashlib
import time
from pathlib import Path
from typing import Dict, Optional, Tuple


class CacheManager:
    """Manages AI analysis result caching for instant theme switching"""
    
    def __init__(self, logger):
        self.logger = logger
        self.cache_dir = Path.home() / ".cache" / "claude_colors"
        self.cache_dir.mkdir(parents=True, exist_ok=True)
        self.logger.debug(f"Cache directory: {self.cache_dir}")
    
    def _get_file_metadata(self, image_path: str) -> Tuple[float, int]:
        """Get file modification time and size for cache key generation"""
        try:
            stat = os.stat(image_path)
            return stat.st_mtime, stat.st_size
        except OSError as e:
            self.logger.error(f"Failed to get file metadata for {image_path}: {e}")
            return 0.0, 0
    
    def _generate_cache_key(self, image_path: str, mtime: float, size: int) -> str:
        """Generate cache key from image path and metadata"""
        # Create a hash-based key to avoid filesystem issues with long paths
        path_hash = hashlib.md5(image_path.encode()).hexdigest()[:8]
        filename = Path(image_path).stem
        cache_key = f"{filename}_{path_hash}_{int(mtime)}_{size}"
        return cache_key
    
    def _get_cache_file_path(self, cache_key: str) -> Path:
        """Get cache file path for given cache key"""
        return self.cache_dir / f"{cache_key}.json"
    
    def is_cached(self, image_path: str) -> bool:
        """Check if image analysis is cached and valid"""
        try:
            mtime, size = self._get_file_metadata(image_path)
            cache_key = self._generate_cache_key(image_path, mtime, size)
            cache_file = self._get_cache_file_path(cache_key)
            
            if cache_file.exists():
                self.logger.debug(f"Cache hit: {cache_file}")
                return True
            else:
                self.logger.debug(f"Cache miss: {image_path}")
                return False
                
        except Exception as e:
            self.logger.error(f"Error checking cache for {image_path}: {e}")
            return False
    
    def get_cached_analysis(self, image_path: str) -> Optional[Dict]:
        """Retrieve cached analysis results if valid"""
        try:
            mtime, size = self._get_file_metadata(image_path)
            cache_key = self._generate_cache_key(image_path, mtime, size)
            cache_file = self._get_cache_file_path(cache_key)
            
            if not cache_file.exists():
                self.logger.debug(f"No cache file found: {cache_file}")
                return None
            
            with open(cache_file, 'r') as f:
                cached_data = json.load(f)
            
            # Validate cache data structure
            required_keys = ['analysis', 'palette', 'cache_info']
            if not all(key in cached_data for key in required_keys):
                self.logger.warning(f"Invalid cache data structure: {cache_file}")
                return None
            
            # Check cache age (optional - for debugging)
            cache_age = time.time() - cached_data['cache_info']['timestamp']
            self.logger.info(f"✅ Cache hit: {Path(image_path).name} (age: {cache_age:.1f}s)")
            
            return cached_data
            
        except Exception as e:
            self.logger.error(f"Error reading cache for {image_path}: {e}")
            return None
    
    def store_analysis(self, image_path: str, analysis_result: Dict, md3_palette: Dict) -> bool:
        """Store analysis results in cache"""
        try:
            mtime, size = self._get_file_metadata(image_path)
            cache_key = self._generate_cache_key(image_path, mtime, size)
            cache_file = self._get_cache_file_path(cache_key)
            
            cache_data = {
                'analysis': {
                    'category': analysis_result.get('category'),
                    'mood': analysis_result.get('mood'),
                    'dominant_colors': analysis_result.get('dominant_colors', []),
                    'color_temperature': analysis_result.get('color_temperature'),
                    'contrast_level': analysis_result.get('contrast_level'),
                    'subject_matter': analysis_result.get('subject_matter'),
                    'atmosphere': analysis_result.get('atmosphere')
                },
                'palette': md3_palette,
                'cache_info': {
                    'image_path': str(image_path),
                    'filename': Path(image_path).name,
                    'cache_key': cache_key,
                    'timestamp': time.time(),
                    'file_mtime': mtime,
                    'file_size': size,
                    'ai_analysis_version': '1.0'
                }
            }
            
            with open(cache_file, 'w') as f:
                json.dump(cache_data, f, indent=2)
            
            self.logger.success(f"💾 Cached analysis: {Path(image_path).name} → {cache_file.name}")
            return True
            
        except Exception as e:
            self.logger.error(f"Error storing cache for {image_path}: {e}")
            return False
    
    def get_cache_stats(self) -> Dict:
        """Get cache statistics for debugging"""
        try:
            cache_files = list(self.cache_dir.glob("*.json"))
            total_size = sum(f.stat().st_size for f in cache_files)
            
            stats = {
                'cache_dir': str(self.cache_dir),
                'cached_images': len(cache_files),
                'total_size_mb': total_size / (1024 * 1024),
                'cache_files': [f.name for f in cache_files]
            }
            
            self.logger.debug(f"Cache stats: {stats['cached_images']} images, {stats['total_size_mb']:.1f} MB")
            return stats
            
        except Exception as e:
            self.logger.error(f"Error getting cache stats: {e}")
            return {}
    
    def cleanup_cache(self, max_age_days: int = 30) -> int:
        """Clean up old cache entries"""
        try:
            cutoff_time = time.time() - (max_age_days * 24 * 60 * 60)
            removed_count = 0
            
            for cache_file in self.cache_dir.glob("*.json"):
                try:
                    if cache_file.stat().st_mtime < cutoff_time:
                        cache_file.unlink()
                        removed_count += 1
                        self.logger.debug(f"Removed old cache file: {cache_file}")
                except Exception as e:
                    self.logger.warning(f"Failed to remove {cache_file}: {e}")
            
            if removed_count > 0:
                self.logger.info(f"🧹 Cleaned up {removed_count} old cache entries")
            
            return removed_count
            
        except Exception as e:
            self.logger.error(f"Error during cache cleanup: {e}")
            return 0


def test_cache_manager():
    """Test function for development"""
    from pathlib import Path
    import sys
    
    # Mock logger for testing
    class MockLogger:
        def debug(self, msg): print(f"🔧 DEBUG: {msg}")
        def info(self, msg): print(f"ℹ️  INFO: {msg}")
        def success(self, msg): print(f"✅ SUCCESS: {msg}")
        def warning(self, msg): print(f"⚠️  WARNING: {msg}")
        def error(self, msg): print(f"❌ ERROR: {msg}")
    
    logger = MockLogger()
    cache_manager = CacheManager(logger)
    
    # Test with a sample image (if available)
    test_image = "/home/martin/dotfiles/assets/wallpapers/space/dark_space.jpg"
    if Path(test_image).exists():
        print(f"Testing cache with: {test_image}")
        print(f"Is cached: {cache_manager.is_cached(test_image)}")
        print(f"Cache stats: {cache_manager.get_cache_stats()}")
    else:
        print("No test image available")


if __name__ == '__main__':
    test_cache_manager()
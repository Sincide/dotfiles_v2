#!/usr/bin/env python3
"""
Smart Media Manager - Comprehensive media organization and subtitle management
Combines file organization and subtitle downloading/syncing in one intelligent system
"""

import os
import sys
import shutil
import subprocess
import argparse
import json
import logging
from pathlib import Path
from typing import List, Dict, Tuple, Optional
from dataclasses import dataclass
from datetime import datetime
import re
import hashlib

# Configure logging
logging.basicConfig(
    level=logging.INFO,
    format='%(asctime)s - %(levelname)s - %(message)s',
    handlers=[
        logging.FileHandler('/tmp/smart_media_manager.log'),
        logging.StreamHandler()
    ]
)
logger = logging.getLogger(__name__)

@dataclass
class MediaFile:
    """Represents a media file with metadata"""
    path: Path
    name: str
    extension: str
    size: int
    type: str  # 'movie', 'tv', 'audio', 'subtitle'
    is_embedded_subs: bool = False
    matched_subtitle: Optional[Path] = None
    clean_name: str = ""
    
    def __post_init__(self):
        if not self.clean_name:
            self.clean_name = self._clean_filename()
    
    def _clean_filename(self) -> str:
        """Clean filename for better matching"""
        name = self.name
        # Remove common release group tags and extra info
        patterns = [
            r' - [^-]+$',  # Remove last tag
            r' \([0-9]{4}\).*$',  # Remove year and everything after
            r' Part [0-9]+.*$',  # Remove part numbers
            r' - Horror.*$',  # Remove genre tags
            r' - [A-Za-z]+.*$',  # Remove other tags
            r' [0-9]{4}.*$',  # Remove year at end
            r' \[H264.*$',  # Remove codec info
            r' \[.*$',  # Remove brackets
            r' - Eng Rus Multi-Subs.*$',  # Remove subtitle info
        ]
        
        for pattern in patterns:
            name = re.sub(pattern, '', name)
        
        # Extract year if present
        year_match = re.search(r'\(([0-9]{4})\)', self.name)
        if year_match:
            year = year_match.group(1)
            return f"{name.strip()} ({year})"
        
        return name.strip()

class SmartMediaManager:
    """Main media management class"""
    
    def __init__(self, media_root: str = "/mnt/Media", interactive: bool = True):
        self.media_root = Path(media_root)
        self.interactive = interactive
        self.staging_dir = self.media_root / ".staging"
        self.movies_dir = self.media_root / "Movies"
        self.tv_dir = self.media_root / "TV Shows"
        self.unorganized_dir = self.media_root / "Unorganized"
        self.cache_file = Path.home() / ".cache" / "smart_media_manager.json"
        
        # Media file extensions
        self.video_extensions = {'.mkv', '.mp4', '.avi', '.mov', '.m4v', '.wmv', '.flv', '.webm', '.mpg', '.mpeg', '.ts', '.m2ts', '.mts'}
        self.audio_extensions = {'.flac', '.mp3', '.m4a', '.aac', '.ogg', '.wav'}
        self.subtitle_extensions = {'.srt', '.sub', '.ass', '.ssa', '.vtt'}
        self.junk_extensions = {'.nfo', '.sfv', '.txt', '.url', '.jpg', '.jpeg', '.png', '.gif', '.bmp', '.sample', '.rar', '.zip', '.par2', '.torrent', '.db', '.tmp', '.log', '.diz', '.1st', '.md5', '.sha1', '.crc', '.idx', '.htm', '.html'}
        
        # Ensure directories exist
        self._ensure_directories()
        self._load_cache()
    
    def _ensure_directories(self):
        """Create necessary directories"""
        for directory in [self.staging_dir, self.movies_dir, self.tv_dir, self.unorganized_dir]:
            directory.mkdir(exist_ok=True)
    
    def _load_cache(self):
        """Load processing cache"""
        if self.cache_file.exists():
            try:
                with open(self.cache_file, 'r') as f:
                    self.cache = json.load(f)
            except:
                self.cache = {}
        else:
            self.cache = {}
    
    def _save_cache(self):
        """Save processing cache"""
        self.cache_file.parent.mkdir(exist_ok=True)
        with open(self.cache_file, 'w') as f:
            json.dump(self.cache, f, indent=2)
    
    def _get_file_hash(self, file_path: Path) -> str:
        """Get file hash for caching"""
        try:
            stat = file_path.stat()
            return f"{file_path.name}_{stat.st_size}_{stat.st_mtime}"
        except:
            return str(file_path)
    
    def _is_already_processed(self, file_path: Path) -> bool:
        """Check if file has already been processed"""
        file_hash = self._get_file_hash(file_path)
        return file_hash in self.cache
    
    def _mark_as_processed(self, file_path: Path):
        """Mark file as processed"""
        file_hash = self._get_file_hash(file_path)
        self.cache[file_hash] = {
            'processed_at': datetime.now().isoformat(),
            'path': str(file_path)
        }
    
    def discover_files(self) -> List[MediaFile]:
        """Discover new media files in the media root"""
        logger.info("🔍 Discovering new media files...")
        
        media_files = []
        excluded_paths = {
            self.movies_dir, self.tv_dir, self.staging_dir, self.unorganized_dir
        }
        
        # Find all files in root and subdirectories (max 4 levels deep)
        for file_path in self.media_root.rglob("*"):
            # Calculate depth manually
            depth = len(file_path.relative_to(self.media_root).parts)
            if file_path.is_file() and depth <= 4:
                # Skip if in excluded directories
                if any(excluded_path in file_path.parents for excluded_path in excluded_paths):
                    continue
                
                # Skip if already processed
                if self._is_already_processed(file_path):
                    continue
                
                # Determine file type
                file_type = self._classify_file(file_path)
                if file_type:
                    media_file = MediaFile(
                        path=file_path,
                        name=file_path.stem,
                        extension=file_path.suffix.lower(),
                        size=file_path.stat().st_size,
                        type=file_type,
                        is_embedded_subs=self._check_embedded_subs(file_path)
                    )
                    media_files.append(media_file)
        
        logger.info(f"📁 Found {len(media_files)} new media files")
        return media_files
    
    def _classify_file(self, file_path: Path) -> Optional[str]:
        """Classify file type"""
        ext = file_path.suffix.lower()
        
        if ext in self.video_extensions:
            if file_path.stat().st_size > 150 * 1024 * 1024:  # 150MB
                return 'video'
        elif ext in self.audio_extensions:
            return 'audio'
        elif ext in self.subtitle_extensions:
            return 'subtitle'
        
        return None
    
    def _check_embedded_subs(self, file_path: Path) -> bool:
        """Check if video file has embedded subtitles"""
        if file_path.suffix.lower() not in self.video_extensions:
            return False
        
        try:
            if file_path.suffix.lower() == '.mkv':
                # Use mkvmerge to check for embedded subs
                result = subprocess.run(['mkvmerge', '-i', str(file_path)], 
                                      capture_output=True, text=True)
                return 'subtitles' in result.stdout
            elif file_path.suffix.lower() == '.mp4':
                # Use ffprobe to check for embedded subs
                result = subprocess.run(['ffprobe', '-v', 'quiet', '-select_streams', 's', 
                                       '-show_entries', 'stream=index', '-of', 'csv=p=0', str(file_path)], 
                                      capture_output=True, text=True)
                return bool(result.stdout.strip())
        except Exception as e:
            logger.warning(f"Could not check embedded subs for {file_path}: {e}")
        
        return False
    
    def _detect_media_type(self, media_file: MediaFile) -> str:
        """Detect if video is movie or TV show"""
        name = media_file.name.lower()
        
        # TV show patterns
        tv_patterns = [
            r's\d{1,2}e\d{1,2}',  # S01E01
            r'\d{1,2}x\d{1,2}',   # 1x01
            r'season[.\s_-]?\d+', # Season 1
            r'episode[.\s_-]?\d+', # Episode 1
            r'\.s\d{2}\.',        # .s01.
            r'\.e\d{2}\.'         # .e01.
        ]
        
        for pattern in tv_patterns:
            if re.search(pattern, name):
                return 'tv'
        
        return 'movie'
    
    def organize_files(self, media_files: List[MediaFile]) -> Dict[str, List[MediaFile]]:
        """Organize files by type and match subtitles"""
        logger.info("📂 Organizing files...")
        
        organized = {
            'movies': [],
            'tv_shows': [],
            'audio': [],
            'subtitles': []
        }
        
        # Separate files by type
        videos = [f for f in media_files if f.type == 'video']
        subtitles = [f for f in media_files if f.type == 'subtitle']
        audio = [f for f in media_files if f.type == 'audio']
        
        # Match subtitles to videos
        for video in videos:
            video.subtitle = self._find_matching_subtitle(video, subtitles)
            if video.subtitle:
                subtitles.remove(video.subtitle)
        
        # Classify videos as movies or TV shows
        for video in videos:
            if self._detect_media_type(video) == 'tv':
                organized['tv_shows'].append(video)
            else:
                organized['movies'].append(video)
        
        organized['audio'] = audio
        organized['subtitles'] = subtitles  # Unmatched subtitles
        
        logger.info(f"📊 Organization complete:")
        logger.info(f"  Movies: {len(organized['movies'])}")
        logger.info(f"  TV Shows: {len(organized['tv_shows'])}")
        logger.info(f"  Audio: {len(organized['audio'])}")
        logger.info(f"  Unmatched subtitles: {len(organized['subtitles'])}")
        
        return organized
    
    def _find_matching_subtitle(self, video: MediaFile, subtitles: List[MediaFile]) -> Optional[MediaFile]:
        """Find matching subtitle for video"""
        video_name = video.name.lower()
        video_clean = re.sub(r'[^a-z0-9]', '', video_name)
        
        for subtitle in subtitles:
            sub_name = subtitle.name.lower()
            sub_clean = re.sub(r'[^a-z0-9]', '', sub_name)
            
            # Multiple matching strategies
            if video_clean == sub_clean:
                return subtitle
            elif len(sub_clean) > 5 and sub_clean in video_clean:
                return subtitle
            elif len(video_clean) > 5 and video_clean in sub_clean:
                return subtitle
            elif self._common_prefix_length(video_clean, sub_clean) >= 10:
                return subtitle
        
        return None
    
    def _common_prefix_length(self, str1: str, str2: str) -> int:
        """Find common prefix length between two strings"""
        min_len = min(len(str1), len(str2))
        for i in range(min_len):
            if str1[i] != str2[i]:
                return i
        return min_len
    
    def run_filebot(self, files: List[MediaFile], media_type: str, dry_run: bool = False):
        """Run FileBot to organize files"""
        if not files:
            return
        
        logger.info(f"🤖 Running FileBot for {media_type}...")
        
        # Create Java temp directory
        java_tmpdir = Path("/tmp/filebot-{}".format(os.getenv('USER', 'user')))
        java_tmpdir.mkdir(exist_ok=True)
        
        # Prepare FileBot command
        if media_type == 'movies':
            format_str = "Movies/{n} ({y})/{n} ({y})"
            db = "TheMovieDB"
        elif media_type == 'tv_shows':
            format_str = "TV Shows/{n}/Season {s}/{n} - {s00e00} - {t}"
            db = "TheTVDB"
        else:
            format_str = "Music/{artist}/{album}/{artist} - {t}"
            db = "AudioDB"
        
        # Build command
        cmd = [
            'filebot', '-rename',
            '--output', str(self.media_root),
            '--action', 'test' if dry_run else 'move',
            '--conflict', 'auto',
            '--db', db,
            '-non-strict',
            '--format', format_str,
        ]
        # Add files as separate arguments
        for file in files:
            cmd.append(str(file.path))
        # Add --apply prune at the end
        cmd += ['--apply', 'prune']
        
        try:
            # Set Java temp directory environment variable
            env = os.environ.copy()
            env['JAVA_OPTS'] = f"-Djava.io.tmpdir={java_tmpdir}"
            
            logger.info(f"Running FileBot command: {' '.join(cmd)}")
            result = subprocess.run(cmd, capture_output=True, text=True, env=env)
            
            # Show full output for debugging
            logger.info(f"FileBot return code: {result.returncode}")
            if result.stdout:
                logger.info(f"FileBot stdout: {result.stdout}")
            if result.stderr:
                logger.info(f"FileBot stderr: {result.stderr}")
            
            # Filter out common warnings that don't indicate failure
            stderr_lines = result.stderr.split('\n')
            filtered_stderr = []
            for line in stderr_lines:
                if not any(warning in line.lower() for warning in [
                    'warning:', 'deprecated', 'unsafe', 'caffeine'
                ]):
                    filtered_stderr.append(line)
            
            filtered_stderr = '\n'.join(filtered_stderr).strip()
            
            if result.returncode == 0:
                logger.info(f"✅ FileBot completed successfully for {media_type}")
                # Show what files were processed
                if result.stdout:
                    logger.info(f"FileBot output: {result.stdout.strip()}")
                if not dry_run:
                    for file in files:
                        self._mark_as_processed(file.path)
            else:
                # Check if it's just a skip due to existing files
                if "SKIP" in result.stdout or "already exists" in result.stdout:
                    logger.info(f"⚠️  FileBot skipped some files for {media_type} (already exist)")
                    logger.info(f"FileBot output: {result.stdout.strip()}")
                    if not dry_run:
                        for file in files:
                            self._mark_as_processed(file.path)
                else:
                    logger.error(f"❌ FileBot failed for {media_type}")
                    if filtered_stderr:
                        logger.error(f"Error details: {filtered_stderr}")
                    # Log the command that was run for debugging
                    logger.debug(f"FileBot command: {' '.join(cmd)}")
        except Exception as e:
            logger.error(f"❌ Error running FileBot for {media_type}: {e}")
        
        # Clean up temp directory
        try:
            if java_tmpdir.exists():
                shutil.rmtree(java_tmpdir)
        except Exception as e:
            logger.warning(f"Could not clean up temp directory {java_tmpdir}: {e}")
    
    def download_subtitles(self, media_files: List[MediaFile], dry_run: bool = False):
        """Download subtitles for media files"""
        if not media_files:
            return
        
        logger.info("📝 Downloading subtitles...")
        
        for media_file in media_files:
            if media_file.type != 'video' or media_file.is_embedded_subs:
                continue
            
            # Check if subtitles already exist
            if self._check_subtitle_downloaded(media_file):
                logger.info(f"⏩ Skipping {media_file.name} (subtitles already exist)")
                continue
            
            logger.info(f"🔍 Downloading subtitles for: {media_file.name}")
            
            if not dry_run:
                self._download_subtitle_for_file(media_file)
    
    def _download_subtitle_for_file(self, media_file: MediaFile):
        """Download subtitle for a specific file"""
        try:
            # Change to file directory
            original_dir = os.getcwd()
            os.chdir(media_file.path.parent)
            
            # Try multiple approaches
            success = False
            
            # Method 1: Try with clean name
            if not success:
                logger.info("  Method 1: Using clean name...")
                result = subprocess.run(['subliminal', 'download', '-l', 'en', '-v', '-n', media_file.clean_name, media_file.path.name], 
                                      capture_output=True, text=True)
                if self._check_subtitle_downloaded(media_file):
                    success = True
            
            # Method 2: Try with original name
            if not success:
                logger.info("  Method 2: Using original name...")
                result = subprocess.run(['subliminal', 'download', '-l', 'en', '-v', media_file.path.name], 
                                      capture_output=True, text=True)
                if self._check_subtitle_downloaded(media_file):
                    success = True
            
            # Method 3: Try specific providers
            if not success:
                logger.info("  Method 3: Trying specific providers...")
                for provider in ['opensubtitles', 'opensubtitlescom', 'addic7ed']:
                    logger.info(f"    Trying provider: {provider}")
                    result = subprocess.run(['subliminal', 'download', '-l', 'en', '-p', provider, '-v', media_file.path.name], 
                                          capture_output=True, text=True)
                    if self._check_subtitle_downloaded(media_file):
                        success = True
                        break
            
            # Method 4: Try without language specification (let subliminal auto-detect)
            if not success:
                logger.info("  Method 4: Auto-detecting language...")
                result = subprocess.run(['subliminal', 'download', '-v', media_file.path.name], 
                                      capture_output=True, text=True)
                if self._check_subtitle_downloaded(media_file):
                    success = True
            
            os.chdir(original_dir)
            
            if success:
                logger.info(f"  ✅ Subtitles downloaded for {media_file.name}")
                self._sync_subtitles(media_file)
            else:
                logger.warning(f"  ⚠️  No subtitles found for {media_file.name}")
                logger.info(f"  💡 Try manually: cd '{media_file.path.parent}' && subliminal download -l en -v '{media_file.path.name}'")
                
        except Exception as e:
            logger.error(f"  ❌ Error downloading subtitles for {media_file.name}: {e}")
            os.chdir(original_dir)
    
    def _check_subtitle_downloaded(self, media_file: MediaFile) -> bool:
        """Check if subtitle was downloaded"""
        base_name = media_file.path.stem
        
        # Check for existing subtitle files
        for ext in self.subtitle_extensions:
            subtitle_path = media_file.path.parent / f"{base_name}.en{ext}"
            if subtitle_path.exists():
                return True
        
        # Also check for subtitles without language code
        for ext in self.subtitle_extensions:
            subtitle_path = media_file.path.parent / f"{base_name}{ext}"
            if subtitle_path.exists():
                return True
        
        return False
    
    def _sync_subtitles(self, media_file: MediaFile):
        """Sync downloaded subtitles with ffsubsync"""
        base_name = media_file.path.stem
        subtitle_path = None
        
        # Find subtitle file (check both with and without language code)
        for ext in self.subtitle_extensions:
            potential_path = media_file.path.parent / f"{base_name}.en{ext}"
            if potential_path.exists():
                subtitle_path = potential_path
                break
        
        # If not found with language code, try without
        if not subtitle_path:
            for ext in self.subtitle_extensions:
                potential_path = media_file.path.parent / f"{base_name}{ext}"
                if potential_path.exists():
                    subtitle_path = potential_path
                    break
        
        if not subtitle_path:
            logger.warning(f"  ⚠️  No subtitle file found for {media_file.name}")
            return
        
        try:
            logger.info(f"  🔄 Syncing subtitles for {media_file.name}")
            result = subprocess.run(['ffsubsync', str(media_file.path), '-i', str(subtitle_path), '--overwrite-input'], 
                                  capture_output=True, text=True)
            if result.returncode == 0:
                logger.info(f"  ✅ Subtitles synced for {media_file.name}")
            else:
                logger.warning(f"  ⚠️  Subtitle sync failed for {media_file.name}")
                logger.debug(f"  ffsubsync output: {result.stderr}")
        except Exception as e:
            logger.error(f"  ❌ Error syncing subtitles for {media_file.name}: {e}")
    
    def cleanup_junk_files(self, dry_run: bool = False):
        """Clean up junk files"""
        logger.info("🧹 Cleaning up junk files...")
        
        junk_count = 0
        excluded_paths = {self.movies_dir, self.tv_dir, self.staging_dir, self.unorganized_dir}
        
        for file_path in self.media_root.rglob("*"):
            # Calculate depth manually
            depth = len(file_path.relative_to(self.media_root).parts)
            if file_path.is_file() and depth <= 4:
                if any(excluded_path in file_path.parents for excluded_path in excluded_paths):
                    continue
                
                if file_path.suffix.lower() in self.junk_extensions:
                    if dry_run:
                        logger.info(f"Would delete: {file_path}")
                    else:
                        try:
                            file_path.unlink()
                            logger.debug(f"Deleted: {file_path}")
                        except Exception as e:
                            logger.warning(f"Could not delete {file_path}: {e}")
                    junk_count += 1
        
        logger.info(f"🗑️  Cleaned up {junk_count} junk files")
    
    def cleanup_empty_directories(self, dry_run: bool = False):
        """Clean up empty directories"""
        logger.info("📁 Cleaning up empty directories...")
        
        dir_count = 0
        excluded_paths = {self.movies_dir, self.tv_dir, self.staging_dir, self.unorganized_dir}
        
        # Multiple passes to handle nested empty directories
        for _ in range(5):
            empty_dirs = []
            for dir_path in self.media_root.rglob("*"):
                # Calculate depth manually
                depth = len(dir_path.relative_to(self.media_root).parts)
                if dir_path.is_dir() and depth <= 4:
                    if any(excluded_path in dir_path.parents for excluded_path in excluded_paths):
                        continue
                    
                    try:
                        if not any(dir_path.iterdir()):
                            empty_dirs.append(dir_path)
                    except:
                        continue
            
            if not empty_dirs:
                break
            
            for dir_path in empty_dirs:
                if dry_run:
                    logger.info(f"Would delete empty directory: {dir_path}")
                else:
                    try:
                        dir_path.rmdir()
                        logger.debug(f"Deleted empty directory: {dir_path}")
                    except Exception as e:
                        logger.warning(f"Could not delete {dir_path}: {e}")
                dir_count += 1
        
        logger.info(f"📁 Cleaned up {dir_count} empty directories")
    
    def interactive_mode(self):
        """Run in interactive mode"""
        print("🎬 Smart Media Manager - Interactive Mode")
        print("=" * 50)
        
        while True:
            print("\nOptions:")
            print("1. Discover and organize new files")
            print("2. Download subtitles for existing files")
            print("3. Clean up junk files")
            print("4. Clean up empty directories")
            print("5. Full workflow (organize + subtitles)")
            print("6. Preview mode (dry run)")
            print("0. Exit")
            
            choice = input("\nSelect option: ").strip()
            
            if choice == '1':
                self.run_organization_workflow()
            elif choice == '2':
                self.run_subtitle_workflow()
            elif choice == '3':
                self.cleanup_junk_files()
            elif choice == '4':
                self.cleanup_empty_directories()
            elif choice == '5':
                self.run_full_workflow()
            elif choice == '6':
                self.run_preview_mode()
            elif choice == '0':
                print("👋 Goodbye!")
                break
            else:
                print("❌ Invalid option")
    
    def run_organization_workflow(self, dry_run: bool = False):
        """Run the organization workflow"""
        logger.info("🚀 Starting organization workflow...")
        
        # Discover files
        media_files = self.discover_files()
        if not media_files:
            logger.info("No new files to process")
            return
        
        # Organize files
        organized = self.organize_files(media_files)
        
        # Run FileBot for each type
        self.run_filebot(organized['movies'], 'movies', dry_run)
        self.run_filebot(organized['tv_shows'], 'tv_shows', dry_run)
        self.run_filebot(organized['audio'], 'audio', dry_run)
        
        # Clean up
        if not dry_run:
            self.cleanup_junk_files()
            self.cleanup_empty_directories()
            self._save_cache()
        
        logger.info("✅ Organization workflow complete!")
    
    def run_subtitle_workflow(self, dry_run: bool = False):
        """Run the subtitle workflow"""
        logger.info("🚀 Starting subtitle workflow...")
        
        # Find all video files in organized directories
        video_files = []
        for video_dir in [self.movies_dir, self.tv_dir]:
            for video_path in video_dir.rglob("*"):
                if video_path.is_file() and video_path.suffix.lower() in self.video_extensions:
                    media_file = MediaFile(
                        path=video_path,
                        name=video_path.stem,
                        extension=video_path.suffix.lower(),
                        size=video_path.stat().st_size,
                        type='video',
                        is_embedded_subs=self._check_embedded_subs(video_path)
                    )
                    video_files.append(media_file)
        
        self.download_subtitles(video_files, dry_run)
        logger.info("✅ Subtitle workflow complete!")
    
    def run_full_workflow(self, dry_run: bool = False):
        """Run the complete workflow"""
        logger.info("🚀 Starting full workflow...")
        self.run_organization_workflow(dry_run)
        self.run_subtitle_workflow(dry_run)
        logger.info("✅ Full workflow complete!")
    
    def run_preview_mode(self):
        """Run in preview mode"""
        logger.info("👁️  Running in preview mode...")
        self.run_full_workflow(dry_run=True)

def main():
    parser = argparse.ArgumentParser(description="Smart Media Manager")
    parser.add_argument('--media-root', default='/mnt/Media', help='Media root directory')
    parser.add_argument('--organize', action='store_true', help='Run organization workflow')
    parser.add_argument('--subtitles', action='store_true', help='Run subtitle workflow')
    parser.add_argument('--full', action='store_true', help='Run full workflow')
    parser.add_argument('--preview', action='store_true', help='Run in preview mode')
    parser.add_argument('--cleanup', action='store_true', help='Clean up junk files and empty directories')
    parser.add_argument('--no-interactive', action='store_true', help='Disable interactive mode')
    
    args = parser.parse_args()
    
    # Initialize manager
    manager = SmartMediaManager(
        media_root=args.media_root,
        interactive=not args.no_interactive
    )
    
    # Run based on arguments
    if args.preview:
        manager.run_preview_mode()
    elif args.full:
        manager.run_full_workflow()
    elif args.organize:
        manager.run_organization_workflow()
    elif args.subtitles:
        manager.run_subtitle_workflow()
    elif args.cleanup:
        manager.cleanup_junk_files()
        manager.cleanup_empty_directories()
    else:
        # Interactive mode
        manager.interactive_mode()

if __name__ == "__main__":
    main() 
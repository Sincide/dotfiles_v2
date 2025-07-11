# Smart Media Manager

A comprehensive Python-based media organization and subtitle management system that replaces the separate Fish scripts with a single, intelligent, interactive solution.

## Features

### 🎯 **Smart File Processing**
- Only processes NEW files (uses caching to avoid reprocessing)
- Handles both individual files and download folders
- Excludes already organized content (`Movies/`, `TV Shows/`)
- Supports up to 4 levels of nested directories

### 🤖 **Intelligent Organization**
- Automatic movie vs TV show detection
- FileBot integration with non-strict matching
- Smart subtitle matching with multiple strategies
- Handles embedded subtitles detection

### 📝 **Advanced Subtitle Management**
- Multiple download methods (clean names, original names, specific providers)
- Automatic subtitle synchronization with ffsubsync
- Skips files with embedded subtitles
- Interactive subtitle download prompts

### 🧹 **Comprehensive Cleanup**
- Junk file removal (nfo, sfv, txt, etc.)
- Empty directory cleanup
- Multiple cleanup passes for nested structures

### 🎮 **Interactive Mode**
- Menu-driven interface
- Preview mode for safe testing
- Progress feedback and logging
- Flexible workflow options

## Installation

### Prerequisites
```bash
# Required packages
yay -S filebot subliminal-git python-ffsubsync mkvtoolnix-cli ffmpeg

# Python dependencies (if needed)
pip install pathlib dataclasses
```

### Setup
```bash
# Make executable
chmod +x ~/dotfiles/scripts/media/smart-media

# Add to PATH (optional)
ln -s ~/dotfiles/scripts/media/smart-media ~/.local/bin/smart-media
```

## Usage

### Interactive Mode (Recommended)
```bash
smart-media
```

### Command Line Options
```bash
# Organization only
smart-media --organize

# Subtitle download only
smart-media --subtitles

# Full workflow (organize + subtitles)
smart-media --full

# Preview mode (dry run)
smart-media --preview

# Cleanup only
smart-media --cleanup

# Non-interactive mode
smart-media --full --no-interactive

# Custom media directory
smart-media --media-root /path/to/media --full
```

## Workflow

### 1. **Drop New Files**
Place new media files in `/mnt/Media/` or in download folders:
```
/mnt/Media/
├── Movie Name (2024).mkv
├── Show Name S01E01/
│   ├── Show Name S01E01.mkv
│   └── Show Name S01E01.srt
└── Music Album/
    └── Artist - Song.mp3
```

### 2. **Run Smart Media Manager**
```bash
smart-media --full
```

### 3. **Automatic Processing**
- Files are organized into proper structure
- Subtitles are downloaded and synced
- Junk files are cleaned up
- Empty directories are removed

### 4. **Result**
```
/mnt/Media/
├── Movies/
│   └── Movie Name (2024)/
│       ├── Movie Name (2024).mkv
│       └── Movie Name (2024).en.srt
├── TV Shows/
│   └── Show Name/
│       └── Season 1/
│           ├── Show Name - S01E01 - Episode Title.mkv
│           └── Show Name - S01E01 - Episode Title.en.srt
└── Music/
    └── Artist/
        └── Album/
            └── Artist - Song.mp3
```

## Advantages Over Fish Scripts

### ✅ **Python Benefits**
- Better error handling and logging
- More complex data structures
- Easier to maintain and extend
- Better file operations

### ✅ **Intelligence**
- Smart caching prevents reprocessing
- Multiple subtitle matching strategies
- Interactive decision making
- Better progress feedback

### ✅ **Integration**
- Single script handles both organization and subtitles
- Consistent workflow
- Better error recovery
- Comprehensive logging

### ✅ **Flexibility**
- Multiple operation modes
- Interactive and batch processing
- Preview mode for testing
- Customizable paths and options

## Configuration

### Media Root
Default: `/mnt/Media`
Change with: `--media-root /path/to/media`

### Cache Location
Default: `~/.cache/smart_media_manager.json`
Stores processed file hashes to avoid reprocessing

### Logging
Logs are written to:
- Console output
- `/tmp/smart_media_manager.log`

## Troubleshooting

### Common Issues

**FileBot not found**
```bash
yay -S filebot
```

**Subliminal not found**
```bash
yay -S subliminal-git
```

**Permission errors**
```bash
# Check media directory permissions
ls -la /mnt/Media
# Fix if needed
sudo chown -R $USER:media /mnt/Media
```

**Subtitle download failures**
- Check internet connection
- Verify subliminal configuration
- Try different providers manually

### Debug Mode
```bash
# Enable debug logging
export PYTHONPATH=~/dotfiles/scripts/media
python3 -c "
import logging
logging.basicConfig(level=logging.DEBUG)
from smart_media_manager import SmartMediaManager
manager = SmartMediaManager()
manager.run_full_workflow()
"
```

## Migration from Fish Scripts

### Replace Old Commands
```bash
# Old
organize
autosubsyncall

# New
smart-media --full
```

### Preserve Settings
- Media root directory remains the same
- FileBot configurations are preserved
- Subliminal settings are maintained

### Benefits
- Faster processing (no reprocessing)
- Better error handling
- More informative output
- Interactive decision making
- Single command workflow

## Future Enhancements

- [ ] Web interface
- [ ] Database backend
- [ ] Multiple subtitle language support
- [ ] Media quality detection
- [ ] Duplicate file detection
- [ ] Backup and restore functionality
- [ ] Integration with media servers (Emby, Plex) 
#!/usr/bin/env fish

# Enhanced Media Organization Script with FileBot
# SECURITY NOTE: This script uses sudo for file operations - use with caution
# Fixed security issues: removed dangerous 666/777 permissions, removed hardcoded TV query

set dryrun 0
set debug 0
set preview 0

# Validate and parse command line arguments
function validate_arguments
    for arg in $argv
        switch $arg
            case "--dry-run"
                set dryrun 1
                debug_log "Dry run mode enabled"
            case "--debug"
                set debug 1
                debug_log "Debug mode enabled"
            case "--preview"
                set preview 1
                set dryrun 1  # Preview implies dry run
                debug_log "Preview mode enabled (includes dry run)"
            case "--help" "-h"
                echo "Enhanced Media Organization Script"
                echo ""
                echo "Usage: $argv[0] [OPTIONS]"
                echo ""
                echo "Options:"
                echo "  --dry-run    Test mode - FileBot tests but doesn't move files"
                echo "  --debug      Enable detailed debug logging"
                echo "  --preview    Show what would happen without making any changes"
                echo "  --help, -h   Show this help message"
                echo ""
                echo "Examples:"
                echo "  $argv[0] --preview              # See what would happen"
                echo "  $argv[0] --dry-run --debug      # Test run with debug info"
                echo "  $argv[0]                        # Normal execution"
                exit 0
            case "--*"
                echo "❌ Unknown option: $arg"
                echo "Use --help for usage information"
                exit 1
            case "*"
                echo "❌ Invalid argument: $arg"
                echo "Use --help for usage information"
                exit 1
        end
    end
end

# Parse and validate arguments
validate_arguments $argv

# Configuration - can be customized
set root_dir "/mnt/Media"
set tmp_dir "$root_dir/.staging"
set logfile "$HOME/filebot.log"

# Define logging functions first
function log
    echo (date "+%F %T")" – $argv" >> $logfile
end

function notify
    echo "💬 $argv"
    log "$argv"
end

function debug_log
    if test $debug -eq 1
        echo "🔍 DEBUG: $argv"
        log "DEBUG: $argv"
    end
end

function preview_log
    if test $preview -eq 1
        echo "👁️  PREVIEW: $argv"
        log "PREVIEW: $argv"
    end
end

function debug_section
    if test $debug -eq 1
        echo ""
        echo "🔍 === DEBUG SECTION: $argv ==="
        log "DEBUG SECTION: $argv"
    end
end

function preview_section
    if test $preview -eq 1
        echo ""
        echo "👁️  === PREVIEW: $argv ==="
        log "PREVIEW SECTION: $argv"
    end
end

# Configuration validation
function validate_config
    debug_log "Validating configuration..."
    
    # Validate root_dir is an absolute path
    if not string match -q "/*" "$root_dir"
        echo "❌ Error: root_dir must be an absolute path: $root_dir"
        return 1
    end
    
    # Validate tmp_dir is within root_dir or absolute
    if not string match -q "/*" "$tmp_dir"; and not string match -q "$root_dir/*" "$tmp_dir"
        echo "❌ Error: tmp_dir must be absolute or within root_dir: $tmp_dir"
        return 1
    end
    
    # Validate logfile directory exists or can be created
    set log_dir (dirname "$logfile")
    if not test -d "$log_dir"
        if not mkdir -p "$log_dir" 2>/dev/null
            echo "❌ Error: Cannot create log directory: $log_dir"
            return 1
        end
    end
    
    debug_log "Configuration validation completed"
    return 0
end

# Validate configuration
if not validate_config
    echo "❌ Configuration validation failed. Exiting."
    exit 1
end

# Show mode info at start
if test $preview -eq 1
    echo "👁️  PREVIEW MODE - No files will be moved or deleted"
    echo "👁️  This will show you exactly what would happen"
    echo ""
else if test $dryrun -eq 1
    echo "🧪 DRY RUN MODE - FileBot will test but not move files"
    echo ""
end

if test $debug -eq 1
    echo "🔍 DEBUG MODE ENABLED"
    echo "🔍 Root directory: $root_dir"
    echo "🔍 Staging directory: $tmp_dir"
    echo "🔍 Log file: $logfile"
    echo "🔍 Dry run: $dryrun"
    echo "🔍 Preview: $preview"
    echo ""
end

# Enhanced junk file patterns - more aggressive cleanup
set junk_extensions "*.nfo" "*.sfv" "*.txt" "*.url" "*.jpg" "*.jpeg" "*.png" "*.gif" "*.bmp" "*.sample*" "*.rar" "*.zip" "*.par2" "*.torrent" "*.db" "*.tmp" "*.log" "*.diz" "*.1st" "*.md5" "*.sha1" "*.crc" "*.idx" "*.sub" "*.htm" "*.html"

set junk_filenames "Thumbs.db" "desktop.ini" ".DS_Store" "folder.jpg" "poster.jpg" "fanart.jpg" "banner.jpg" "clearart.png" "disc.png" "logo.png"

# Ensure critical libs for FileBot
set missing_libs ""
if not test -e /usr/lib/libmediainfo.so -o -e /usr/lib64/libmediainfo.so -o -e /usr/lib/x86_64-linux-gnu/libmediainfo.so
    set missing_libs "$missing_libs libmediainfo"
end
if not command -v filebot >/dev/null
    echo "❌ FileBot not found in PATH"
    exit 1
end
if not test -e /usr/lib/libzen.so -o -e /usr/lib64/libzen.so -o -e /usr/lib/x86_64-linux-gnu/libzen.so
    set missing_libs "$missing_libs libzen"
end
if test -n "$missing_libs"
    echo "⚠️  Missing:$missing_libs. FileBot might fail. Run: yay -S$missing_libs"
end

debug_log "Dependency check completed. Missing libs: $missing_libs"

# Environment validation function
function validate_environment
    debug_log "Validating environment..."
    
    # Check if root directory exists and is accessible
    if not test -d "$root_dir"
        echo "❌ Error: Root directory does not exist: $root_dir"
        log "ERROR: Root directory does not exist: $root_dir"
        return 1
    end
    
    if not test -r "$root_dir"
        echo "❌ Error: Root directory is not readable: $root_dir"
        log "ERROR: Root directory is not readable: $root_dir"
        return 1
    end
    
    if not test -w "$root_dir"
        echo "❌ Error: Root directory is not writable: $root_dir"
        log "ERROR: Root directory is not writable: $root_dir"
        return 1
    end
    
    # Check available disk space (warn if less than 1GB)
    set available_space (df -k "$root_dir" | tail -1 | awk '{print $4}')
    if test -n "$available_space" && test $available_space -lt 1000000
        echo "⚠️  Warning: Low disk space in $root_dir ($available_space KB available)"
        log "WARNING: Low disk space in $root_dir ($available_space KB available)"
    end
    
    debug_log "Environment validation completed successfully"
    return 0
end

# Safe file move function with error handling
function safe_move_file
    set -l source "$argv[1]"
    set -l dest_dir "$argv[2]"
    
    if not test -f "$source"
        debug_log "❌ Error: Source file does not exist: $source"
        return 1
    end
    
    if not test -d "$dest_dir"
        debug_log "❌ Error: Destination directory does not exist: $dest_dir"
        return 1
    end
    
    set -l dest_file "$dest_dir/"(basename "$source")
    
    # Check if destination file already exists
    if test -f "$dest_file"
        debug_log "⚠️  Warning: Destination file already exists, skipping: $dest_file"
        return 2
    end
    
    # Try normal move first
    if mv "$source" "$dest_dir" 2>/dev/null
        debug_log "✅ Successfully moved: $source -> $dest_dir"
        return 0
    else
        debug_log "❌ Permission denied, trying with sudo: $source"
        if sudo mv "$source" "$dest_dir" 2>&1
            debug_log "✅ Successfully moved with sudo: $source -> $dest_dir"
            return 0
        else
            debug_log "❌ Failed to move even with sudo: $source"
            return 1
        end
    end
end

# Init
log "Enhanced media organization starting..."

# Validate environment before proceeding
if not validate_environment
    echo "❌ Environment validation failed. Exiting."
    exit 1
end
if test $preview -eq 0; and test $dryrun -eq 0
    mkdir -p $tmp_dir
    debug_log "Created staging directory: $tmp_dir"
else
    debug_log "Skipping staging directory creation (preview=$preview, dryrun=$dryrun)"
end

# Pre-process filenames for better FileBot matching
function preprocess_filenames
    if test $preview -eq 1; or test $dryrun -eq 1
        debug_log "DRY RUN: Would preprocess filenames for better matching"
        return 0
    end
    
    debug_log "Preprocessing filenames for better FileBot matching..."
    set processed_count 0
    
    # Find files that might need cleaning (in root and subdirectories, but not organized folders)
    set files_to_clean (find "$root_dir" -mindepth 1 -maxdepth 4 \( -name "*.mp4" -o -name "*.mkv" -o -name "*.avi" -o -name "*.mov" \) -not -path "$root_dir/Movies/*" -not -path "$root_dir/TV Shows/*" -not -path "$tmp_dir/*" -not -path "$root_dir/Unorganized/*" 2>/dev/null)
    
    for file in $files_to_clean
        set dir (dirname "$file")
        set old_name (basename "$file")
        set ext (string match -r '(\.[^.]*)$' "$old_name" | head -1)
        
        # Clean the filename
        set clean_name (clean_filename_for_filebot "$old_name")
        set new_name "$clean_name$ext"
        
        # Only rename if the name is significantly different and doesn't already exist
        if test "$old_name" != "$new_name" -a ! -f "$dir/$new_name" -a test (string length "$clean_name") -gt 5
            debug_log "Cleaning filename: $old_name -> $new_name"
            if mv "$file" "$dir/$new_name"
                set processed_count (math "$processed_count + 1")
            end
        end
    end
    
    if test $processed_count -gt 0
        notify "🧹 Preprocessed $processed_count filenames for better matching"
    end
end

# Preprocess filenames for better FileBot matching
preprocess_filenames

# Enhanced junk file cleanup function
function cleanup_junk_files
    set -l junk_count 0
    
    preview_section "JUNK FILE CLEANUP"
    
    # Find junk files by extension (in root and subdirectories, but not organized folders)
    debug_log "Searching for junk files by extension in root and subdirectories..."
    for pattern in $junk_extensions
        set found_files (find $root_dir -mindepth 1 -maxdepth 4 -iname "$pattern" \
            -not -path "$root_dir/Movies/*" -not -path "$root_dir/TV Shows/*" -not -path "$tmp_dir/*" -not -path "$root_dir/Unorganized/*" 2>/dev/null)
        
        for junk in $found_files
            if test $preview -eq 1; or test $dryrun -eq 1
                if test $preview -eq 1
                    preview_log "Would delete junk file: $junk"
                else
                    debug_log "DRY RUN: Would delete junk file: $junk"
                end
            else
                debug_log "Deleting junk file: $junk"
                # Try normal delete first, then sudo if needed
                if not rm -f "$junk" 2>&1
                    debug_log "Permission denied, trying with sudo: $junk"
                    if not sudo rm -f "$junk" 2>&1
                        debug_log "❌ Failed to delete even with sudo: $junk"
                    end
                end
            end
            set junk_count (math "$junk_count + 1")
        end
    end
    
    # Find junk files by exact filename (in root and subdirectories, but not organized folders)
    debug_log "Searching for junk files by filename..."
    for filename in $junk_filenames
        set found_files (find $root_dir -mindepth 1 -maxdepth 4 -name "$filename" \
            -not -path "$root_dir/Movies/*" -not -path "$root_dir/TV Shows/*" -not -path "$tmp_dir/*" -not -path "$root_dir/Unorganized/*" 2>/dev/null)
        
        for junk in $found_files
            if test $preview -eq 1; or test $dryrun -eq 1
                if test $preview -eq 1
                    preview_log "Would delete junk file: $junk"
                else
                    debug_log "DRY RUN: Would delete junk file: $junk"
                end
            else
                debug_log "Deleting junk file: $junk"
                # Try normal delete first, then sudo if needed
                if not rm -f "$junk" 2>&1
                    debug_log "Permission denied, trying with sudo: $junk"
                    if not sudo rm -f "$junk" 2>&1
                        debug_log "❌ Failed to delete even with sudo: $junk"
                    end
                end
            end
            set junk_count (math "$junk_count + 1")
        end
    end
    
    # Find small text files that are likely junk (under 10KB)
    debug_log "Searching for small text files (likely junk)..."
    set small_text_files (find $root_dir -mindepth 1 -maxdepth 4 \
        \( -iname "*.txt" -o -iname "*.nfo" -o -iname "*.diz" \) \
        -size -10k \
        -not -path "$root_dir/Movies/*" -not -path "$root_dir/TV Shows/*" -not -path "$tmp_dir/*" -not -path "$root_dir/Unorganized/*" 2>/dev/null)
    
    for small_file in $small_text_files
        if test $preview -eq 1; or test $dryrun -eq 1
            if test $preview -eq 1
                preview_log "Would delete small text file: $small_file"
            else
                debug_log "DRY RUN: Would delete small text file: $small_file"
            end
        else
            debug_log "Deleting small text file: $small_file"
            if not rm -f "$small_file" 2>&1
                debug_log "❌ Failed to delete small text file: $small_file"
            end
        end
        set junk_count (math "$junk_count + 1")
    end
    
    notify "🗑️  Found $junk_count junk files"
    echo $junk_count
end

# Enhanced directory cleanup function  
function cleanup_empty_directories
    set -l dir_count 0
    
    preview_section "DIRECTORY CLEANUP"
    
    # Multiple passes to handle nested empty directories
    for pass in (seq 1 5)
        debug_log "Directory cleanup pass $pass"
        
        set empty_dirs (find $root_dir -mindepth 1 -maxdepth 4 -type d -empty \
            -not -path "$root_dir/Movies" -not -path "$root_dir/TV Shows" -not -path "$tmp_dir" -not -path "$root_dir/Unorganized" 2>/dev/null)
        
        if test (count $empty_dirs) -eq 0
            debug_log "No more empty directories found in pass $pass"
            break
        end
        
        for empty_dir in $empty_dirs
            if test $preview -eq 1; or test $dryrun -eq 1
                if test $preview -eq 1
                    preview_log "Would delete empty directory: $empty_dir"
                else
                    debug_log "DRY RUN: Would delete empty directory: $empty_dir"
                end
            else
                debug_log "Deleting empty directory: $empty_dir"
                if not rmdir "$empty_dir" 2>&1
                    debug_log "❌ Failed to delete empty directory: $empty_dir"
                end
            end
            set dir_count (math "$dir_count + 1")
        end
    end
    
    notify "📁 Found $dir_count empty directories"
    echo $dir_count
end

# Enhanced filename cleaning function
function clean_filename_for_filebot
    set filename "$argv[1]"
    
    # Remove common release group tags and extra info
    set cleaned (echo "$filename" | sed -E 's/ - [^-]+$//' | sed -E 's/ \([0-9]{4}\).*$//' | sed -E 's/ Part [0-9]+.*$//' | sed -E 's/ - Horror.*$//' | sed -E 's/ - [A-Za-z]+.*$//' | sed -E 's/ [0-9]{4}.*$//' | sed -E 's/ \[H264.*$//' | sed -E 's/ \[.*$//' | sed -E 's/ - Eng Rus Multi-Subs.*$//')
    
    # Extract year if present
    set year (echo "$filename" | sed -nE 's/.*\(([0-9]{4})\).*/\1/p' | head -1)
    
    # Create clean filename
    if test -n "$year"
        echo "$cleaned ($year)"
    else
        echo "$cleaned"
    end
end

# Enhanced subtitle matching function
function match_subtitles_to_video
    set video_file "$argv[1]"
    set all_subtitles $argv[2..-1]
    
    set video_basename (basename "$video_file")
    set video_name_clean (string replace -r '\.[^.]*$' '' "$video_basename")
    set video_name_normalized (string lower (string replace -ra '[^a-z0-9]+' '' "$video_name_clean"))
    
    set matched_subtitles
    
    debug_log "Matching subtitles for: $video_basename"
    debug_log "  Normalized video name: $video_name_normalized"
    
    for subtitle in $all_subtitles
        set sub_basename (basename "$subtitle")
        set sub_name_clean (string replace -r '\.[^.]*$' '' "$sub_basename")
        set sub_name_normalized (string lower (string replace -ra '[^a-z0-9]+' '' "$sub_name_clean"))
        
        # Multiple matching strategies
        set matched 0
        
        # Strategy 1: Exact normalized match
        if test "$video_name_normalized" = "$sub_name_normalized"
            set matched 1
            debug_log "  ✅ Exact match: $sub_basename"
        end
        
        # Strategy 2: Video name contains subtitle name (>=70% of subtitle name)
        set sub_len (string length "$sub_name_normalized")
        if test $sub_len -gt 5; and test $matched -eq 0
            if string match -q "*$sub_name_normalized*" "$video_name_normalized"
                set matched 1
                debug_log "  ✅ Video contains subtitle name: $sub_basename"
            end
        end
        
        # Strategy 3: Subtitle name contains video name (>=70% of video name)  
        set video_len (string length "$video_name_normalized")
        if test $video_len -gt 5; and test $matched -eq 0
            if string match -q "*$video_name_normalized*" "$sub_name_normalized"
                set matched 1  
                debug_log "  ✅ Subtitle contains video name: $sub_basename"
            end
        end
        
        # Strategy 4: Common prefix (at least 10 characters)
        if test $matched -eq 0
            set common_len 0
            set min_len (math "min($video_len, $sub_len)")
            
            for i in (seq 1 $min_len)
                if test (string sub -s $i -l 1 "$video_name_normalized") = (string sub -s $i -l 1 "$sub_name_normalized")
                    set common_len $i
                else
                    break
                end
            end
            
            if test $common_len -ge 10
                set matched 1
                debug_log "  ✅ Common prefix ($common_len chars): $sub_basename"
            end
        end
        
        if test $matched -eq 1
            set matched_subtitles $matched_subtitles "$subtitle"
        else
            debug_log "  ❌ No match: $sub_basename"
        end
    end
    
    echo $matched_subtitles
end

# Run initial junk cleanup
set junk_files_found (cleanup_junk_files)

# Run directory cleanup after junk removal
set empty_dirs_found (cleanup_empty_directories)

# Find and move NEW media files from root and subdirectories (but not organized folders)
debug_section "SEARCHING FOR NEW MEDIA FILES"
set moved 0
set found_files

preview_section "MEDIA FILE DISCOVERY"

debug_log "Searching for NEW media files in root and subdirectories: $root_dir"
debug_log "Processing files in root and download folders (but not organized Movies/TV Shows)"
debug_log "Excluding paths: Movies/*, TV Shows/*, $tmp_dir/*, Unorganized/*"

# Find files in root and subdirectories (but exclude organized folders)
set all_found_files (find $root_dir -mindepth 1 -maxdepth 4 \
    \( \( -iname "*.mkv" -o -iname "*.mp4" -o -iname "*.avi" -o -iname "*.mov" \
       -o -iname "*.m4v" -o -iname "*.wmv" -o -iname "*.flv" -o -iname "*.webm" \
       -o -iname "*.mpg" -o -iname "*.mpeg" -o -iname "*.ts" -o -iname "*.m2ts" \
       -o -iname "*.mts" -o -iname "*.flac" -o -iname "*.mp3" \) -size +150M \) \
    -o \( -iname "*.srt" -o -iname "*.sub" -o -iname "*.ass" -o -iname "*.ssa" -o -iname "*.vtt" \) \
    -not -path "$root_dir/Movies/*" -not -path "$root_dir/TV Shows/*" -not -path "$tmp_dir/*" -not -path "$root_dir/Unorganized/*" 2>/dev/null)

# Process found files
for f in $all_found_files
    set found_files $found_files "$f"
    
    # Determine file type for logging
    if string match -rq '(?i)\.(srt|sub|ass|ssa|vtt)$' "$f"
        debug_log "Found subtitle file: $f"
        if test $preview -eq 1
            preview_log "Would move to staging: "(basename "$f")" [subtitle]"
        end
    else
        debug_log "Found large media file: $f"
        if test $preview -eq 1
            preview_log "Would move to staging: "(basename "$f")" [media]"
        end
    end
end

debug_log "Total files found: "(count $found_files)

if test $preview -eq 1; or test $dryrun -eq 1
    if test $preview -eq 1
        preview_section "STAGING OPERATIONS"
        for f in $found_files
            preview_log "Would move: $f -> $tmp_dir/"(basename "$f")
        end
    else
        debug_log "DRY RUN: Would move files to staging directory:"
        for f in $found_files
            debug_log "  DRY RUN: Would move: $f -> $tmp_dir/"(basename "$f")
        end
    end
else
    for f in $found_files
        debug_log "Moving: $f -> $tmp_dir"
        set move_result (safe_move_file "$f" "$tmp_dir")
        set move_status $status
        
        if test $move_status -eq 0
            set moved 1
        else if test $move_status -eq 2
            # File already exists, count as moved
            set moved 1
        else
            debug_log "❌ Failed to move file: $f"
        end
    end
end

if test (count $found_files) -eq 0
    notify "No new media files found. Nothing to process."
    debug_log "No files found, exiting"
    exit 0
end

if test $preview -eq 1; or test $dryrun -eq 1
    set moved 1  # Pretend we moved files for preview/dry run
end

debug_section "ANALYZING STAGING FILES"

# For preview and dry run mode, simulate staging files
if test $preview -eq 1; or test $dryrun -eq 1
    set staging_files $found_files
else
    set staging_files (find "$tmp_dir" -type f 2>/dev/null)
end

debug_log "Files in staging directory:"
for f in $staging_files
    debug_log "  - "(basename "$f")
end

# Enhanced file classification with better subtitle matching
set tv_files
set movie_files  
set audio_files
set all_subtitle_files

preview_section "FILE CLASSIFICATION"

# Collect all subtitle files first
for f in $staging_files
    if string match -rq '(?i)\.(srt|sub|ass|ssa|vtt)$' "$f"
        set all_subtitle_files $all_subtitle_files "$f"
        debug_log "Found subtitle file: "(basename "$f")
        if test $preview -eq 1
            preview_log "Subtitle file to process: "(basename "$f")
        end
    end
end

debug_log "Total subtitle files found: "(count $all_subtitle_files)

# Process video files and match subtitles
for f in $staging_files
    if string match -rq '(?i)\.(mkv|mp4|avi|mov|m4v|wmv|flv|webm|mpg|mpeg|ts|m2ts|mts)$' "$f"
        set filename (basename "$f")
        debug_log "Analyzing video file: $filename"
        
        # Enhanced TV show detection patterns
        if string match -rq '(?i).*(s\d{1,2}e\d{1,2}|\d{1,2}x\d{1,2}|season[.\s_-]?\d+|episode[.\s_-]?\d+|\.s\d{2}\.|\.e\d{2}\.)' "$filename"
            set tv_files $tv_files "$f"
            debug_log "  → Classified as TV SHOW: $filename"
            if test $preview -eq 1
                preview_log "TV Show: $filename"
            end
            
            # Find matching subtitles using enhanced matching
            set matched_subs (match_subtitles_to_video "$f" $all_subtitle_files)
            for sub in $matched_subs
                set tv_files $tv_files "$sub"
                debug_log "  → Matched subtitle: "(basename "$sub")
                if test $preview -eq 1
                    preview_log "  + Subtitle: "(basename "$sub")
                end
            end
        else
            set movie_files $movie_files "$f"
            debug_log "  → Classified as MOVIE: $filename"
            if test $preview -eq 1
                preview_log "Movie: $filename"
            end
            
            # Find matching subtitles using enhanced matching
            set matched_subs (match_subtitles_to_video "$f" $all_subtitle_files)
            for sub in $matched_subs
                set movie_files $movie_files "$sub"
                debug_log "  → Matched subtitle: "(basename "$sub")
                if test $preview -eq 1
                    preview_log "  + Subtitle: "(basename "$sub")
                end
            end
        end
    end
end

# Audio files (music)
for f in $staging_files
    if string match -rq '(?i)\.(flac|mp3|m4a|aac|ogg|wav)$' "$f"
        set audio_files $audio_files "$f"
        debug_log "Found audio file: "(basename "$f")
        if test $preview -eq 1
            preview_log "Audio file: "(basename "$f")
        end
    end
end

# Find unmatched subtitle files
set unmatched_subtitles
for sub in $all_subtitle_files
    set is_matched 0
    for matched in $tv_files $movie_files
        if test "$sub" = "$matched"
            set is_matched 1
            break
        end
    end
    if test $is_matched -eq 0
        set unmatched_subtitles $unmatched_subtitles "$sub"
    end
end

debug_log "Classification complete:"
debug_log "  TV Shows (including subtitles): "(count $tv_files)
debug_log "  Movies (including subtitles): "(count $movie_files)  
debug_log "  Audio: "(count $audio_files)
debug_log "  Unmatched subtitles: "(count $unmatched_subtitles)

if test $preview -eq 1
    preview_section "FILEBOT OPERATIONS"
    if test (count $unmatched_subtitles) -gt 0
        echo "👁️  Unmatched subtitles that will be processed separately:"
        for sub in $unmatched_subtitles
            preview_log "  Orphaned subtitle: "(basename "$sub")
        end
    end
    
    # Show what FileBot commands would be run
    if test (count $tv_files) -gt 0
        preview_log "Would run FileBot for TV Shows with "(count $tv_files)" files"
        preview_log "  Command: filebot -rename TV_FILES --db TheTVDB --format 'TV Shows/{n}/Season {s}/{n} - {s00e00} - {t}'"
    end
    
    if test (count $movie_files) -gt 0
        preview_log "Would run FileBot for Movies with "(count $movie_files)" files"
        preview_log "  Command: filebot -rename MOVIE_FILES --db TheMovieDB --format 'Movies/{n} ({y})/{n} ({y})'"
    end
    
    if test (count $audio_files) -gt 0
        preview_log "Would run FileBot for Audio with "(count $audio_files)" files"
        preview_log "  Command: filebot -rename AUDIO_FILES --db AudioDB --format 'Music/{artist}/{album}/{artist} - {t}'"
    end
    
    if test (count $unmatched_subtitles) -gt 0
        preview_log "Would process unmatched subtitles with FileBot"
    end
    
    preview_section "PERMISSION FIXING"
    preview_log "Would fix Emby permissions (644 for files, 755 for directories) - SECURE SETTINGS"
    
    preview_section "FINAL CLEANUP"
    preview_log "Would run final junk cleanup after FileBot processing"
    preview_log "Would remove empty directories"
    preview_log "Would clean up staging directory if empty"
    
    echo ""
    echo "👁️  === PREVIEW COMPLETE ==="
    echo "👁️  Run without --preview to execute these operations"
    echo "👁️  Add --debug for detailed logging during execution"
    echo ""
    exit 0
end

# Set action based on dry run
if test $dryrun -eq 1
    set action "test"
    debug_log "Using FileBot action: test (dry run)"
else
    set action "move"
    debug_log "Using FileBot action: move"
end

# Fix Java temp directory issues
set java_tmpdir "/tmp/filebot-$USER"
if not test -d "$java_tmpdir"
    mkdir -p "$java_tmpdir" 2>/dev/null
    debug_log "Created Java temp directory: $java_tmpdir"
end

# Process TV Shows with enhanced subtitle handling
if test (count $tv_files) -gt 0
    debug_section "PROCESSING TV SHOWS"
    notify "📺 Processing "(count $tv_files)" TV Show files..."
    
    debug_log "FileBot command for TV shows:"
    debug_log "  filebot -rename TV_FILES --output $root_dir --action $action --db TheTVDB --format 'TV Shows/{n}/Season {s}/{n} - {s00e00} - {t}'"
    
    env JAVA_OPTS="-Djava.io.tmpdir=$java_tmpdir" filebot -rename $tv_files \
        --output "$root_dir" \
        --action $action \
        --conflict auto \
        --db TheTVDB \
        -non-strict \
        --format "TV Shows/{n}/Season {s}/{n} - {s00e00} - {t}" \
        --log-file "$logfile" \
        --apply prune
    
    set tv_status $status
    debug_log "FileBot TV shows exit status: $tv_status"
    
    if test $tv_status -eq 0
        notify "✅ TV Shows processed successfully"
    else
        notify "⚠️  TV Shows processing had issues (status: $tv_status)"
    end
end

# Process Movies with enhanced subtitle handling
if test (count $movie_files) -gt 0
    debug_section "PROCESSING MOVIES"
    notify "🎬 Processing "(count $movie_files)" Movie files..."
    
    debug_log "FileBot command for movies:"
    debug_log "  filebot -rename MOVIE_FILES --output $root_dir --action $action --db TheMovieDB --format 'Movies/{n} ({y})/{n} ({y})'"
    
    env JAVA_OPTS="-Djava.io.tmpdir=$java_tmpdir" filebot -rename $movie_files \
        --output "$root_dir" \
        --action $action \
        --conflict auto \
        --db TheMovieDB \
        -non-strict \
        --format "Movies/{n} ({y})/{n} ({y})" \
        --log-file "$logfile" \
        --apply prune
    
    set movie_status $status
    debug_log "FileBot movies exit status: $movie_status"
    
    if test $movie_status -eq 0
        notify "✅ Movies processed successfully"
    else
        notify "⚠️  Movies processing had issues (status: $movie_status)"
    end
end

# Process Audio Files
if test (count $audio_files) -gt 0
    debug_section "PROCESSING AUDIO FILES"
    notify "🎵 Processing "(count $audio_files)" Audio files..."
    
    debug_log "FileBot command for audio:"
    debug_log "  filebot -rename AUDIO_FILES --output $root_dir --action $action --db AudioDB --format 'Music/{artist}/{album}/{artist} - {t}'"
    
    env JAVA_OPTS="-Djava.io.tmpdir=$java_tmpdir" filebot -rename $audio_files \
        --output "$root_dir" \
        --action $action \
        --conflict auto \
        --db AudioDB \
        --format "Music/{artist}/{album}/{artist} - {t}" \
        --log-file "$logfile" \
        --apply prune
    
    set audio_status $status
    debug_log "FileBot audio exit status: $audio_status"
    
    if test $audio_status -eq 0
        notify "✅ Audio files processed successfully"
    else
        notify "⚠️  Audio processing had issues (status: $audio_status)"
    end
end

# Process unmatched subtitle files - try both TV and Movie databases
if test (count $unmatched_subtitles) -gt 0
    debug_section "PROCESSING UNMATCHED SUBTITLES"
    notify "📝 Processing "(count $unmatched_subtitles)" unmatched subtitle files..."
    
    debug_log "Unmatched subtitles:"
    for sub in $unmatched_subtitles
        debug_log "  - "(basename "$sub")
    end
    
    # Try TV database first
    debug_log "Trying TV database for unmatched subtitles"
    env JAVA_OPTS="-Djava.io.tmpdir=$java_tmpdir" filebot -rename $unmatched_subtitles \
        --output "$root_dir" \
        --action $action \
        --conflict skip \
        --db TheTVDB \
        -non-strict \
        --format "TV Shows/{n}/Season {s}/{n} - {s00e00} - {t}" \
        --log-file "$logfile" \
        --apply prune
    
    set subtitle_tv_status $status
    debug_log "FileBot unmatched subtitles (TV) exit status: $subtitle_tv_status"
    
    # Check if any subtitles remain and try movie database
    if not test $action = "test"
        set remaining_subs (find "$tmp_dir" -name "*.srt" -o -name "*.sub" -o -name "*.ass" -o -name "*.ssa" -o -name "*.vtt" 2>/dev/null)
    else
        set remaining_subs $unmatched_subtitles  # In test mode, simulate remaining
    end
    
    if test (count $remaining_subs) -gt 0
        debug_log "Trying movie database for remaining subtitles"
        env JAVA_OPTS="-Djava.io.tmpdir=$java_tmpdir" filebot -rename $remaining_subs \
            --output "$root_dir" \
            --action $action \
            --conflict skip \
            --db TheMovieDB \
            -non-strict \
            --format "Movies/{n} ({y})/{n} ({y})" \
            --log-file "$logfile" \
            --apply prune
        
        set subtitle_movie_status $status
        debug_log "FileBot unmatched subtitles (Movie) exit status: $subtitle_movie_status"
    end
    
    notify "✅ Unmatched subtitles processed"
end

# Fix permissions for Emby compatibility
debug_section "FIXING PERMISSIONS"
notify "🔒 Fixing permissions for Emby compatibility..."

function fix_media_ownership
    if test $preview -eq 1; or test $dryrun -eq 1
        if test $preview -eq 1
            preview_log "Would fix ownership for media files in $root_dir"
        else
            debug_log "DRY RUN: Would fix ownership for media files in $root_dir"
        end
        return 0
    end
    
    debug_log "Fixing ownership for media files and directories..."
    # Change ownership to current user and media group (using sudo)
    set ownership_fixed (find "$root_dir" -type f \( \
        -name "*.mkv" -o -name "*.mp4" -o -name "*.avi" -o -name "*.mov" -o \
        -name "*.wmv" -o -name "*.flv" -o -name "*.webm" -o -name "*.m4v" -o \
        -name "*.mpg" -o -name "*.mpeg" -o -name "*.ts" -o -name "*.m2ts" -o \
        -name "*.mts" -o -name "*.srt" -o -name "*.sub" -o -name "*.ass" -o \
        -name "*.ssa" -o -name "*.vtt" -o -name "*.mp3" -o -name "*.flac" -o \
        -name "*.m4a" -o -name "*.aac" -o -name "*.ogg" -o -name "*.wav" \
    \) -exec sudo chown $USER:media {} \; -print | wc -l)
    
    set dir_ownership_fixed (find "$root_dir" -type d -exec sudo chown $USER:media {} \; -print | wc -l)
    
    notify "✅ Fixed ownership: $ownership_fixed files, $dir_ownership_fixed directories"
    debug_log "Media ownership fixed: $ownership_fixed files, $dir_ownership_fixed directories"
end

function fix_media_permissions
    if test $preview -eq 1; or test $dryrun -eq 1
        if test $preview -eq 1
            preview_log "Would fix permissions for media files in $root_dir (755 for dirs, 644 for files)"
        else
            debug_log "DRY RUN: Would fix permissions for media files in $root_dir (755 for dirs, 644 for files)"
        end
        return 0
    end
    
    debug_log "Setting 644 permissions for media files (owner read/write, group/others read)..."
    set media_files_fixed (find "$root_dir" -type f \( \
        -name "*.mkv" -o -name "*.mp4" -o -name "*.avi" -o -name "*.mov" -o \
        -name "*.wmv" -o -name "*.flv" -o -name "*.webm" -o -name "*.m4v" -o \
        -name "*.mpg" -o -name "*.mpeg" -o -name "*.ts" -o -name "*.m2ts" -o \
        -name "*.mts" -o -name "*.srt" -o -name "*.sub" -o -name "*.ass" -o \
        -name "*.ssa" -o -name "*.vtt" -o -name "*.mp3" -o -name "*.flac" -o \
        -name "*.m4a" -o -name "*.aac" -o -name "*.ogg" -o -name "*.wav" \
    \) -exec sudo chmod 644 {} \; -print | wc -l)
    
    debug_log "Setting 755 permissions for directories (owner read/write/execute, group/others read/execute)..."
    set dirs_fixed (find "$root_dir" -type d -exec sudo chmod 755 {} \; -print | wc -l)
    
    notify "✅ Fixed permissions: $media_files_fixed files (644), $dirs_fixed directories (755)"
    debug_log "Media permissions fixed: $media_files_fixed files (644), $dirs_fixed directories (755)"
end

fix_media_ownership
fix_media_permissions

# Final cleanup - run junk cleanup again after FileBot processing
debug_section "FINAL CLEANUP"
notify "🧹 Running final cleanup..."

cleanup_junk_files
cleanup_empty_directories

# Handle unmatched files in staging directory
function handle_unmatched_files
    if test $dryrun -eq 1
        debug_log "DRY RUN: Would check for unmatched files in staging"
        return 0
    end
    
    if not test -d "$tmp_dir"
        debug_log "No staging directory to check"
        return 0
    end
    
    set remaining_files (find "$tmp_dir" -mindepth 1 2>/dev/null)
    debug_log "Files remaining in staging: "(count $remaining_files)
    
    if test (count $remaining_files) -eq 0
        log "Cleaning up empty staging dir..."
        debug_log "Staging directory is empty, removing it"
        rm -rf "$tmp_dir"
        notify "✅ Staging directory cleaned"
        debug_log "Staging directory removed successfully"
        return 0
    end
    
    # Create Unorganized folder for unmatched files
    set unorganized_dir "$root_dir/Unorganized"
    if not test -d "$unorganized_dir"
        mkdir -p "$unorganized_dir"
        debug_log "Created unorganized directory: $unorganized_dir"
    end
    
    # Move unmatched files to Unorganized folder
    set moved_count 0
    for f in $remaining_files
        set filename (basename "$f")
        set dest "$unorganized_dir/$filename"
        
        # Handle filename conflicts
        if test -f "$dest"
            set name (string replace -r '(\.[^.]*)$' '' "$filename")
            set ext (string match -r '(\.[^.]*)$' "$filename" | head -1)
            set counter 1
            while test -f "$dest"
                set dest "$unorganized_dir/$name"_"$counter$ext"
                set counter (math "$counter + 1")
            end
        end
        
        debug_log "Moving unmatched file: $filename -> $dest"
        if mv "$f" "$dest"
            set moved_count (math "$moved_count + 1")
        else
            debug_log "❌ Failed to move: $filename"
        end
    end
    
    if test $moved_count -gt 0
        notify "📁 Moved $moved_count unmatched files to $unorganized_dir"
    end
    
    # Remove staging directory if now empty
    if test (count (find "$tmp_dir" -mindepth 1 2>/dev/null)) -eq 0
        rm -rf "$tmp_dir"
        notify "✅ Staging directory cleaned"
    else
        notify "⚠️  Some files could not be moved from staging"
    end
end

# Cleanup staging directory
handle_unmatched_files

debug_section "SCRIPT COMPLETION"

# Cleanup Java temp directory
if test -d "$java_tmpdir"; and test $dryrun -eq 0
    debug_log "Cleaning up Java temp directory: $java_tmpdir"
    rm -rf "$java_tmpdir" 2>/dev/null
end

notify "✅ Enhanced media organization complete!"
debug_log "Enhanced script execution completed" 
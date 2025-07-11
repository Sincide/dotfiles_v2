#!/usr/bin/env fish
set -x PYTHONWARNINGS "ignore"

function ensure_installed
    if not type -q $argv[1]
        echo -e "\e[33m[INSTALLING]\e[0m $argv[1] (package: $argv[2])"
        yay -S --noconfirm $argv[2]
    end
end

# Auto-install required tools
ensure_installed subliminal subliminal-git
ensure_installed ffsubsync python-ffsubsync
ensure_installed mkvmerge mkvtoolnix-cli
ensure_installed ffmpeg ffmpeg

echo "📁 Scanning: (pwd)"
find . -type f -iregex '.*\.\(mp4\|mkv\|avi\|webm\)' | while read -l vid
    set dir (dirname "$vid")
    set base (basename "$vid")
    set name (string replace -r '\.(mp4|mkv|avi|webm)$' '' -- "$base")
    set srt "$dir/$name.en.srt"
    set ass "$dir/$name.en.ass"
    set marker "$dir/.$name.synced"

    echo -e "\n▶️  Processing: $base"

    # Skip if already synced and nothing has changed
    if test -f "$marker" -a -f "$srt" -a "$marker" -nt "$srt" -a "$marker" -nt "$vid"
        echo "   💤 Already processed and up to date"
        continue
    end

    # Check embedded subs in mkv and mp4
    if string match -q "*.mkv" "$vid"
        set subcount (mkvmerge -i "$vid" | grep -c "subtitles")
        if test $subcount -gt 0 -a ! -f "$srt" -a ! -f "$ass"
            echo "   ⏩ Skipping $base (embedded subtitles found)"
            touch "$marker"
            continue
        end
    else if string match -q "*.mp4" "$vid"
        set subcount (ffprobe -v quiet -select_streams s -show_entries stream=index -of csv=p=0 "$vid" | wc -l)
        if test $subcount -gt 0 -a ! -f "$srt" -a ! -f "$ass"
            echo "   ⏩ Skipping $base (embedded subtitles found)"
            touch "$marker"
            continue
        end
    end

    # Download subs if neither .srt nor .ass exists
    if not test -f "$srt" && not test -f "$ass"
        echo "   🔍 Downloading subtitles..."
        echo "   📝 Trying to identify: $base"
        
        # Extract a cleaner name for subliminal (remove extra info)
        set clean_name (echo "$base" | sed -E 's/ - [^-]+$//' | sed -E 's/ \([0-9]{4}\).*$//' | sed -E 's/ Part [0-9]+.*$//' | sed -E 's/ - Horror.*$//' | sed -E 's/ - [A-Za-z]+.*$//' | sed -E 's/ [0-9]{4}.*$//')
        echo "   🧹 Clean name: $clean_name"
        
        # Change to video directory so subtitles are downloaded there
        pushd "$dir" > /dev/null
        
        # Try multiple approaches
        set success false
        
        # Method 1: Try with clean name
        if not $success
            echo "   🔍 Method 1: Using clean name..."
            subliminal download -l en -v -n "$clean_name" "$base"
            if test -f "$srt" || test -f "$ass"
                set success true
            end
        end
        
        # Method 2: Try with original name
        if not $success
            echo "   🔍 Method 2: Using original name..."
            subliminal download -l en -v "$base"
            if test -f "$srt" || test -f "$ass"
                set success true
            end
        end
        
        # Method 3: Try with specific providers
        if not $success
            echo "   🔍 Method 3: Trying specific providers..."
            for provider in opensubtitles opensubtitlescom addic7ed
                echo "   🔍 Trying provider: $provider"
                subliminal download -l en -p $provider -v "$base"
                if test -f "$srt" || test -f "$ass"
                    set success true
                    break
                end
            end
        end
        
        popd > /dev/null
        
        # Check if any subtitle files were created
        if test -f "$srt"
            echo "   ✅ Downloaded: $srt"
        else if test -f "$ass"
            echo "   ✅ Downloaded: $ass"
        else
            echo "   ⚠️  No subtitles found for: $base"
            echo "   💡 Try manually: cd '$dir' && subliminal download -l en -v '$base'"
            echo "   🔧 Possible issues:"
            echo "      - Movie not found in subtitle databases"
            echo "      - Filename doesn't match database entries"
            echo "      - Subtitle providers are down"
            echo "      - Movie metadata is missing or incorrect"
        end
    end

    # Convert .ass to .srt if needed
    if test -f "$ass"
        echo "   🔁 Converting .ass to .srt..."
        ffmpeg -i "$ass" "$srt" -y
        and rm "$ass"
    end

    # Sync .srt if it exists
    if test -f "$srt"
        echo "   🔄 Syncing with ffsubsync..."
        ffsubsync "$vid" -i "$srt" --overwrite-input
        and touch "$marker"
    else
        echo "   ❌ No subtitle file found for $base"
    end
end

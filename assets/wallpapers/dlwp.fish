#!/usr/bin/env fish
# dlwp.fish — fetch max 1 new ultrawide (evil/obscure vibe) per category

set -l root /home/martin/dotfiles/assets/wallpapers

# Ensure dirs
for d in abstract dark gaming minimal nature space
    mkdir -p "$root/$d"
end

# Install gallery-dl if missing (yay, no pip)
if not type -q gallery-dl
    if not type -q yay
        sudo pacman -S --needed base-devel git --noconfirm
        rm -rf /tmp/yay-bin
        git clone https://aur.archlinux.org/yay-bin.git /tmp/yay-bin
        pushd /tmp/yay-bin; makepkg -si --noconfirm; popd
    end
    yay -S --needed gallery-dl --noconfirm
end

# Common gallery-dl options:
# - flatten dirs
# - consistent filename
# - archive prevents duplicates across runs
set -l GDL_BASE_OPTS -o directory=[] -o filename='{id}_{width}x{height}.{extension}' -o archive="$root/.gallery-dl-archive.sqlite3"

# STRICT exact 5120x1440 toggle (uncomment to enforce exact size; fewer results)
# set -l STRICT --filter 'image.width==5120 and image.height==1440'

function _count_files
    set -l dir $argv[1]
    count (find "$dir" -maxdepth 1 -type f)
end

# Download at most ONE new file into $dir from a list of base URLs.
# Tries up to 6 randomized attempts (random URL from list, random page/seed).
function dl_one
    set -l dir $argv[1]
    set -l urls $argv[2..-1]

    set -l before (_count_files "$dir")
    for attempt in (seq 1 6)
        set -l base (random choice $urls)
        set -l page (random 1 10)
        set -l seed (random)
        set -l url "$base&page=$page&seed=$seed"
        gallery-dl -q $GDL_BASE_OPTS --range 1-1 -d "$dir" $STRICT $url
        set -l after (_count_files "$dir")
        if test $after -gt $before
            break
        end
    end
end

# Evil/obscure query presets (32:9; at-least 5120x1440; SFW)
# NOTE: each is a BASE; we append &page=&seed= at runtime.

# ABSTRACT
set -l ABS_URLS \
'https://wallhaven.cc/search?atleast=5120x1440&ratios=32x9&sorting=random&q=eldritch&categories=100&purity=100' \
'https://wallhaven.cc/search?atleast=5120x1440&ratios=32x9&sorting=random&q=glitchcore%20abstract&categories=100&purity=100' \
'https://wallhaven.cc/search?atleast=5120x1440&ratios=32x9&sorting=random&q=void%20black%20abstract&categories=100&purity=100'

# DARK
set -l DRK_URLS \
'https://wallhaven.cc/search?atleast=5120x1440&ratios=32x9&sorting=random&q=liminal%20space&categories=100&purity=100' \
'https://wallhaven.cc/search?atleast=5120x1440&ratios=32x9&sorting=random&q=backrooms&categories=100&purity=100' \
'https://wallhaven.cc/search?atleast=5120x1440&ratios=32x9&sorting=random&q=abandoned%20night&categories=100&purity=100'

# GAMING
set -l GAM_URLS \
'https://wallhaven.cc/search?atleast=5120x1440&ratios=32x9&sorting=random&q=doom%20eternal&categories=100&purity=100' \
'https://wallhaven.cc/search?atleast=5120x1440&ratios=32x9&sorting=random&q=bloodborne&categories=100&purity=100' \
'https://wallhaven.cc/search?atleast=5120x1440&ratios=32x9&sorting=random&q=dark%20souls&categories=100&purity=100' \
'https://wallhaven.cc/search?atleast=5120x1440&ratios=32x9&sorting=random&q=scorn%20game&categories=100&purity=100' \
'https://wallhaven.cc/search?atleast=5120x1440&ratios=32x9&sorting=random&q=berserk&categories=100&purity=100'

# MINIMAL
set -l MIN_URLS \
'https://wallhaven.cc/search?atleast=5120x1440&ratios=32x9&sorting=random&q=occult%20symbol%20minimal&categories=100&purity=100' \
'https://wallhaven.cc/search?atleast=5120x1440&ratios=32x9&sorting=random&q=sigil%20minimal%20black&categories=100&purity=100' \
'https://wallhaven.cc/search?atleast=5120x1440&ratios=32x9&sorting=random&q=rune%20minimal%20dark&categories=100&purity=100'

# NATURE
set -l NAT_URLS \
'https://wallhaven.cc/search?atleast=5120x1440&ratios=32x9&sorting=random&q=dead%20forest%20fog&categories=100&purity=100' \
'https://wallhaven.cc/search?atleast=5120x1440&ratios=32x9&sorting=random&q=storm%20lightning%20night&categories=100&purity=100' \
'https://wallhaven.cc/search?atleast=5120x1440&ratios=32x9&sorting=random&q=marsh%20fog%20night&categories=100&purity=100'

# SPACE
set -l SPC_URLS \
'https://wallhaven.cc/search?atleast=5120x1440&ratios=32x9&sorting=random&q=dark%20nebula&categories=100&purity=100' \
'https://wallhaven.cc/search?atleast=5120x1440&ratios=32x9&sorting=random&q=cosmic%20horror%20space&categories=100&purity=100' \
'https://wallhaven.cc/search?atleast=5120x1440&ratios=32x9&sorting=random&q=black%20hole%20accretion%20disk&categories=100&purity=100'

# One-per-category
dl_one "$root/abstract" $ABS_URLS
dl_one "$root/dark"     $DRK_URLS
dl_one "$root/gaming"   $GAM_URLS
dl_one "$root/minimal"  $MIN_URLS
dl_one "$root/nature"   $NAT_URLS
dl_one "$root/space"    $SPC_URLS

echo "Done — max 1 new wallpaper per category saved under $root/{abstract,dark,gaming,minimal,nature,space}"

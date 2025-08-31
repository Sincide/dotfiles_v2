# Clean Fish Configuration - All-in-One
# No plugins - just essential settings and functions

# Use macchina as greeting
function fish_greeting
    macchina
end

# =============================================================================
# DOTFILES & AI SHORTCUTS
# =============================================================================

# Dotfiles management
alias dot='$HOME/dotfiles/scripts/git/ai-commit.sh'
alias dots='$HOME/dotfiles/scripts/git/ai-commit.sh sync'
alias dotps='$HOME/dotfiles/scripts/git/ai-commit.sh pull-sync'
alias dotst='$HOME/dotfiles/scripts/git/ai-commit.sh status'
alias dotd='$HOME/dotfiles/scripts/git/ai-commit.sh diff'

# AI shortcuts
alias ai='$HOME/dotfiles/scripts/ai/ai-health.fish'
alias ai-quick='$HOME/dotfiles/scripts/ai/ai-health.fish quick'
alias ai-gpu='$HOME/dotfiles/scripts/ai/ai-health.fish gpu'
alias ai-models='$HOME/dotfiles/scripts/ai/ai-health.fish models'

# Ollama shortcuts
alias ollama-start='ollama serve'
alias ollama-models='ollama list'
alias llama='ollama run llama3.2:3b'
alias coder='ollama run qwen2.5-coder:14b'

# =============================================================================
# SYSTEM & FILE MANAGEMENT
# =============================================================================

# Enhanced file listing (using eza)
alias ll='eza -l --all --header --git --icons --group-directories-first'
alias la='eza -A'
alias l='eza -CF'

# System utilities
alias cls='clear'
alias ff='macchina'
alias grep='grep --color=auto'
alias df='df -h'
alias du='du -h'
alias free='free -h'
alias ps='ps aux'
alias top='htop'
alias mkdir='mkdir -pv'
alias mv='mv -i'
alias cp='cp -i'
alias rm='rm -i'

# Navigation shortcuts
alias ..='cd ..'
alias ...='cd ../..'
alias ....='cd ../../..'

# =============================================================================
# GIT SHORTCUTS
# =============================================================================

alias g='git'
alias gs='git status'
alias ga='git add'
alias gc='git commit'
alias gp='git push'
alias gl='git log --oneline'

# =============================================================================
# SYSTEM MONITORING & MANAGEMENT
# =============================================================================

# System information
function sysinfo
    system-monitor all
end

# System logs
function logs
    journalctl -f $argv
end

# Network ports
function ports
    netstat -tuln $argv
end

# =============================================================================
# THEMING & MEDIA
# =============================================================================

# Theming shortcuts
alias theme='~/dotfiles/scripts/theming/dynamic_theme_switcher.sh'
alias wall='swww img'

# Media organization shortcuts
alias organize='~/dotfiles/scripts/media/organize_media_enhanced.fish'
alias organize-preview='~/dotfiles/scripts/media/organize_media_enhanced.fish --preview'
alias organize-debug='~/dotfiles/scripts/media/organize_media_enhanced.fish --debug'
alias autosubsyncall='~/dotfiles/scripts/media/subdlsync.fish'

# =============================================================================
# SPECIALIZED SHORTCUTS
# =============================================================================

# Quiz shortcuts
alias clquiz='cd /mnt/Stuff/AI_creations/clquiz && ./cybersec-quiz'

# =============================================================================
# UTILITY FUNCTIONS
# =============================================================================

# Create directory and cd into it
function mkcd
    mkdir -p $argv[1]; and cd $argv[1]
end

# Comprehensive file extraction function
function extract
    if test -f $argv[1]
        switch $argv[1]
            case '*.tar.bz2'
                tar xjf $argv[1]
            case '*.tar.gz'
                tar xzf $argv[1]
            case '*.bz2'
                bunzip2 $argv[1]
            case '*.rar'
                unrar x $argv[1]
            case '*.gz'
                gunzip $argv[1]
            case '*.tar'
                tar xf $argv[1]
            case '*.tbz2'
                tar xjf $argv[1]
            case '*.tgz'
                tar xzf $argv[1]
            case '*.zip'
                unzip $argv[1]
            case '*.Z'
                uncompress $argv[1]
            case '*.7z'
                7z x $argv[1]
            case '*'
                echo "'$argv[1]' cannot be extracted via extract()"
        end
    else
        echo "'$argv[1]' is not a valid file"
    end
end

# =============================================================================
# PATH CONFIGURATION
# =============================================================================

# Add npm global bin to PATH for user-installed npm packages
if not contains $HOME/.npm-global/bin $fish_user_paths
    set -U fish_user_paths $HOME/.npm-global/bin $fish_user_paths
end

# Local bin directories
set -gx PATH $HOME/.local/bin $PATH
fish_add_path $HOME/.local/bin

# =============================================================================
# PROMPT CONFIGURATION
# =============================================================================

# Evil Space prompt (recreated without plugins)
function fish_prompt
    set -l last_status $status
    set -l cwd (prompt_pwd)
    set -l host_name (command -v hostname >/dev/null && hostname || echo "archlinux")
    
    # Git branch info
    set -l git_branch ""
    if git rev-parse --is-inside-work-tree >/dev/null 2>&1
        set git_branch (git branch --show-current 2>/dev/null)
        if test -n "$git_branch"
            # Check for changes
            if not git diff --quiet 2>/dev/null; or not git diff --cached --quiet 2>/dev/null
                set git_branch "($git_branch*)"
            else
                set git_branch "($git_branch)"
            end
        end
    end
    
    # Build prompt
    echo -n "🌌 $host_name $cwd"
    if test -n "$git_branch"
        echo -n " $git_branch"
    end
    
    if test $last_status -eq 0
        echo -n " ❯ "
    else
        echo -n " ✗ ❯ "
    end
end

function fish_right_prompt
end

set -gx PATH $HOME/.local/bin $PATH
fish_add_path $HOME/.local/bin

# Added by codex installer: ensure npm global bin is first in PATH
set -gx PATH $HOME/.npm-global/bin $PATH

# Add npm global bin to PATH for user-installed npm packages
if not contains $HOME/.npm-global/bin $fish_user_paths
    set -U fish_user_paths $HOME/.npm-global/bin $fish_user_paths
end 
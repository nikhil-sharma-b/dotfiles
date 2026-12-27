function theme --description "Sync terminal tools with the theme selected in Rex"
    theme-sync
    or return

    set -l theme_env "$HOME/.config/theme-sync/generated/fish.fish"
    test -r "$theme_env"; and source "$theme_env"
end

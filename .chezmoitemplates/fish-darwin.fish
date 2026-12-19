if status is-interactive
    # Commands to run in interactive sessions can go here
end

# ── Abbreviations (expand inline, visible in history) ──────────────
abbr -a c clear
abbr -a q exit
abbr -a lg lazygit
abbr -a x exit
abbr -a sv "sudo nvim"
abbr -a fm yazi
abbr -a zz "cd -"
abbr -a s "kitten ssh"
abbr -a j just
abbr -a ta "tmux a -t"
abbr -a tn "tmux new -t"
abbr -a tl "tmux ls"

# ── Aliases ────────────────────────────────────────────────────────
alias vim="nvim"
alias cat="bat --style=numbers --paging=never"
alias claude="$HOME/.local/bin/claude"
alias cc="$HOME/.local/bin/claude --dangerously-skip-permissions --plugin-dir ~/.claude/plugins/codex-commit"
alias co="codex --dangerously-bypass-approvals-and-sandbox"
alias oc="opencode"

# ── Environment Variables ──────────────────────────────────────────
set -gx EDITOR nvim
set -gx VISUAL nvim
set -gx GIT_EDITOR nvim
set -gx GPG_TTY (tty)
set fish_greeting ""

# Terminal tool theme generated from the selected Ghostty theme.
set -l theme_env "$HOME/.config/theme-sync/generated/fish.fish"
if test -r "$theme_env"
    source "$theme_env"
else
    set -gx FZF_DEFAULT_OPTS "--height=20 --reverse --bind 'change:first' --multi"
end

# Bun
set -gx BUN_INSTALL "$HOME/.bun"

# ── PATH ───────────────────────────────────────────────────────────
# Homebrew (must be early)
fish_add_path /opt/homebrew/bin

# User tools
fish_add_path $HOME/.local/bin
fish_add_path $BUN_INSTALL/bin
fish_add_path $HOME/Library/Python/3.9/bin
fish_add_path $HOME/.console-ninja/.bin
fish_add_path $HOME/.lmstudio/bin
fish_add_path /Applications/Windsurf.app/Contents/Resources/app/bin
fish_add_path $HOME/.cargo/bin
fish_add_path $HOME/scripts
fish_add_path $HOME/.local/bin
fish_add_path /usr/local/bin

# ── Key Bindings (vi mode) ────────────────────────────────────────
set -g fish_key_bindings fish_vi_key_bindings
set -g fish_vi_force_cursor 1

# Cursor shapes (emulates vim)
set fish_cursor_default block
set fish_cursor_insert line
set fish_cursor_replace_one underscore
set fish_cursor_replace underscore
set fish_cursor_external line
set fish_cursor_visual block

# Custom bindings
bind --mode insert \cf forward-char
bind --mode insert \cy forward-char
bind --mode default --mode insert \cp history-search-backward
bind --mode default --mode insert \cn history-search-forward

# ── Initializations ───────────────────────────────────────────────
# fnm (Node version manager)
if type -q fnm
    fnm env --use-on-cd --shell fish | source
    # Ensure tools from the active fnm Node install (like codex) are available.
    if not type -q codex
        fnm use default >/dev/null 2>&1
    end
end

# zoxide (smart cd)
if type -q zoxide
    zoxide init --cmd cd fish | source
end

# atuin (shell history, takes Ctrl+R from fzf.fish)
if status is-interactive; and type -q atuin
    atuin init fish | source

    # Ctrl+T: own theme, and emacs keys so Esc closes the picker (in vi mode, Esc switches to
    # normal mode, which draws a white selection bar). Otherwise the same as _atuin_ai_resume.
    function _atuin_threads_picker
        set -l picked (ATUIN_SHELL=fish ATUIN_QUERY=(commandline -b) ATUIN_THEME__NAME=threads \
            atuin threads resume --shell-widget --keymap-mode=emacs 3>&1 1>&2 2>&3 3>&- | string collect)
        set -l picker_status $pipestatus[1]
        set picked (string trim -- $picked | string collect)

        if test "$picker_status" -ne 0
            test -n "$picked"; and printf '%s\n' "$picked" >&2
        else if string match --quiet '__atuin_accept__:*' "$picked"
            commandline -r (string replace "__atuin_accept__:" "" -- "$picked" | string collect)
            commandline -f repaint execute
            return
        else if test -n "$picked"
            commandline -r "$picked"
        end
        commandline -f repaint
    end
    bind --mode default ctrl-t _atuin_threads_picker
    bind --mode insert ctrl-t _atuin_threads_picker
end

# Starship prompt
if type -q starship
    starship init fish | source
end

# langflow uv env
if test -e "$HOME/.langflow/uv/env.fish"
    source "$HOME/.langflow/uv/env.fish"
end

# bun completions
if test -e "$HOME/.bun/_bun.fish"
    source "$HOME/.bun/_bun.fish"
end

# ── Functions ──────────────────────────────────────────────────────

# yazi file manager with cwd sync
function yy
    if not type -q yazi
        return 1
    end
    set -l tmp (mktemp -t yazi-cwd.XXXXXX)
    yazi --cwd-file="$tmp" $argv
    set -l cwd (cat -- "$tmp")
    if test -n "$cwd" -a "$cwd" != "$PWD"
        cd -- "$cwd"
    end
    rm -f -- "$tmp"
end

# Kanata keyboard remapper
function kn -d "Start kanata keyboard remapper"
    sudo pkill -9 kanata-bin 2>/dev/null
    sudo /Applications/Kanata.app/Contents/MacOS/kanata-bin -c ~/.config/kanata/config.kbd &>/dev/null &
    disown
    echo "Kanata started"
end

function knx -d "Stop kanata keyboard remapper"
    sudo pkill -9 kanata-bin 2>/dev/null; and echo "Kanata stopped"; or echo "Kanata not running"
end

# Git worktree add with env symlinks
function gwta -d "git worktree add + symlink envs from bare repo"
    if test (count $argv) -lt 1
        echo "Usage: gwta <path> [branch]"
        return 1
    end

    git worktree add $argv
    or return 1

    set -l wt_path $argv[1]

    # Find the bare repo's git dir
    set -l git_common (git -C $wt_path rev-parse --git-common-dir 2>/dev/null)
    if test -z "$git_common"
        return 0
    end

    set -l envs_dir "$git_common/envs"
    if not test -d "$envs_dir"
        echo "No envs dir found at $envs_dir — skipping symlinks"
        return 0
    end

    for f in $envs_dir/*
        set -l fname (basename $f)
        ln -sf $f $wt_path/$fname
        echo "Linked $fname"
    end
end

# Added by OrbStack: command-line tools and integration
# This won't be added again if you remove it.
source ~/.orbstack/shell/init2.fish 2>/dev/null || :

# opencode
fish_add_path $HOME/.opencode/bin


# Added by Antigravity CLI installer
set -gx PATH "/Users/nikhilsharma/.local/bin" $PATH

# Pi
fish_add_path "/Users/nikhilsharma/.local/share/fnm/node-versions/v24.20.0/installation/bin"

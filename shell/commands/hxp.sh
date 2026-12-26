# hxp: open Helix in a centred column that stays centred when you resize.
#
# Setup:   add this line to ~/.bashrc or ~/.zshrc
#              source ~/.config/helix/hxp.sh
# Usage:   hxp [any normal hx arguments]
# Width:   HXP_WIDTH=100 hxp file.md        (default 90)
#
# Needs tmux. Uses a private tmux server, so your own tmux setup is not touched.
hxp() (
    command -v tmux >/dev/null || { echo "hxp: please install tmux" >&2; exit 1; }
    if command -v hx >/dev/null; then editor=hx
    elif command -v helix >/dev/null; then editor=helix
    else echo "hxp: hx not found" >&2; exit 1
    fi

    config=${XDG_CONFIG_HOME:-$HOME/.config}/helix/prose-config.toml
    [ -f "$config" ] && set -- --config "$config" "$@"

    colour=()
    case ${COLORTERM-} in
        truecolor|24bit) colour=(set -as terminal-features ',*:RGB' \;) ;;
    esac

    # If inside tmux, name the outer window "hxp" and restore it on exit.
    # rename-window turns off automatic-rename; unsetting it turns it back on.
    if [ -n "${TMUX-}" ] && [ -n "${TMUX_PANE-}" ]; then
        outer_tmux=$TMUX outer_pane=$TMUX_PANE
        tmux rename-window -t "$outer_pane" hxp 2>/dev/null
        trap 'TMUX=$outer_tmux tmux set -wu -t "$outer_pane" automatic-rename 2>/dev/null' EXIT
    fi

    unset TMUX    # allow running inside another tmux
    export HXP_WIDTH="${HXP_WIDTH:-90}"
    export HXP_SOCK="hxp-$(sh -c 'echo $PPID')"

    # tmux runs this at the start and after every resize.
    # Panes: %0 = Helix, %1 = blank left, %2 = blank right
    export HXP_LAYOUT='
        t() { tmux -L "$HXP_SOCK" "$@"; }
        total=$(t display -p -t %0 "#{window_width}")
        zoomed=$(t display -p -t %0 "#{window_zoomed_flag}")
        side=$(( (total - HXP_WIDTH - 2) / 2 ))    # 2 = the hidden borders
        if [ "$side" -lt 1 ]; then                 # too narrow: fill the window
            [ "$zoomed" = 1 ] || t resize-pane -Z -t %0
        else
            [ "$zoomed" = 0 ] || t resize-pane -Z -t %0
            t resize-pane -t %1 -x "$side"
            t resize-pane -t %0 -x "$HXP_WIDTH"
        fi
    '
    layout='sh -c "$HXP_LAYOUT"'

    tmux -L "$HXP_SOCK" -f /dev/null start-server \; \
        set -g status off \; set -g prefix None \; set -sg escape-time 0 \; \
        set -g focus-events on \; set -s set-clipboard on \; \
        set -g default-terminal tmux-256color \; "${colour[@]}" \
        set -g pane-border-style hidden \; set -g pane-active-border-style hidden \; \
        set-hook -g pane-exited kill-session \; \
        set-hook -g client-resized "run-shell '$layout'" \; \
        new-session -c "$PWD" "$editor" "$@" \; \
        split-window -hbd -l 1 -t %0 '' \; split-window -hd -l 1 -t %0 '' \; \
        run-shell "$layout"
)

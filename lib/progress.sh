#!/usr/bin/env bash
#===============================================================================
# progress.sh - Progress tracking, status bar, and progress display
#===============================================================================

[[ -n "${_CL_PROGRESS_LOADED:-}" ]] && return 0
_CL_PROGRESS_LOADED=1

#-------------------------------------------------------------------------------
# Show progress bar
#-------------------------------------------------------------------------------
show_progress_bar() {
    local current=$1 total=$2 width=${3:-50} label=${4:-"Progress"}

    [[ "$SHOW_PROGRESS" != true ]] && return

    local percentage=$((current * 100 / total))
    local filled=$((current * width / total))
    local empty=$((width - filled))

    printf "\r${BLUE}[${label}]${NC} "
    printf "["
    printf "%${filled}s" | tr ' ' '#'
    printf "%${empty}s" | tr ' ' '-'
    printf "] %3d%% (%d/%d)" "$percentage" "$current" "$total"
}

#-------------------------------------------------------------------------------
# Terminal status line (bottom bar)
# Only shown if terminal supports it
#-------------------------------------------------------------------------------
show_status_line() {
    [[ "$SHOW_PROGRESS" != true ]] && return
    [[ ! -t 1 ]] && return

    local cols
    cols=$(tput cols 2>/dev/null || echo 80)
    local elapsed=$((SECONDS - TOTAL_TIME))
    local time_str
    time_str=$(format_time $elapsed)

    local progress_str=""
    if [[ $AUTO_ROUNDS -gt 0 ]]; then
        progress_str=" ${CURRENT_ITER}/${AUTO_ROUNDS}"
    else
        progress_str=" #${CURRENT_ITER}"
    fi

    local status="[${ENGINE}] ${ITERATION_MODEL##*/} | Iter${progress_str} | ${time_str} | OK:${SUCCESS_COUNT} ERR:${FAIL_COUNT}"

    # Truncate if too long
    if [[ ${#status} -gt $((cols - 2)) ]]; then
        status="${status:0:$((cols - 5))}..."
    fi

    # Save cursor, move to bottom, print, restore
    printf "\033[s\033[${LINES:-24};0H\033[7m%-${cols}s\033[0m\033[u" "$status"
}

#!/usr/bin/env bash
#===============================================================================
# logging.sh - Logging, colored output, and status writing
#===============================================================================

[[ -n "${_CL_LOGGING_LOADED:-}" ]] && return 0
_CL_LOGGING_LOADED=1

#-------------------------------------------------------------------------------
# Event log (append to events.log in run directory)
#-------------------------------------------------------------------------------
log_event() {
    local level="$1"
    local message="$2"
    local timestamp
    timestamp=$(date '+%Y-%m-%d %H:%M:%S')
    if [[ -n "${RUN_DIR:-}" && -d "${RUN_DIR:-}" ]]; then
        echo "[${timestamp}] [${level}] ${message}" >> "${RUN_DIR}/events.log"
    fi
}

#-------------------------------------------------------------------------------
# Colored terminal output
#-------------------------------------------------------------------------------
print_header() {
    echo -e "${CYAN}${BOLD}════════════════════════════════════════════════════════════════${NC}"
    echo -e "${CYAN}${BOLD}  $1${NC}"
    echo -e "${CYAN}${BOLD}════════════════════════════════════════════════════════════════${NC}"
}

print_info()    { echo -e "${BLUE}[INFO]${NC} $1"; }
print_success() { echo -e "${GREEN}[OK]${NC} $1"; }
print_warn()    { echo -e "${YELLOW}[WARN]${NC} $1"; }
print_error()   { echo -e "${RED}[ERROR]${NC} $1"; }
print_debug()   { [[ "${CL_DEBUG:-}" == "true" ]] && echo -e "${DIM}[DEBUG] $1${NC}"; }

#-------------------------------------------------------------------------------
# Text processing
#-------------------------------------------------------------------------------
strip_ansi() {
    sed 's/\x1b\[[0-9;]*m//g' | sed 's/\[0m//g'
}

#-------------------------------------------------------------------------------
# Time formatting
#-------------------------------------------------------------------------------
format_time() {
    local seconds=$1
    local minutes=$((seconds / 60))
    local hours=$((minutes / 60))
    minutes=$((minutes % 60))
    seconds=$((seconds % 60))
    if [[ $hours -gt 0 ]]; then
        printf "%02d:%02d:%02d" "$hours" "$minutes" "$seconds"
    else
        printf "%02d:%02d" "$minutes" "$seconds"
    fi
}

#-------------------------------------------------------------------------------
# File utilities
#-------------------------------------------------------------------------------
file_size_bytes() {
    local file="$1"
    if [[ ! -f "$file" ]]; then
        echo 0
        return
    fi
    stat -c%s "$file" 2>/dev/null || wc -c < "$file" 2>/dev/null || echo 0
}

#-------------------------------------------------------------------------------
# Status JSON writer (for dashboard and resume)
#-------------------------------------------------------------------------------
write_status_json() {
    local iter_file="${1:-}"
    [[ -z "${RUN_DIR:-}" ]] && return

    local last_summary=""
    if [[ -n "$iter_file" && -f "$iter_file" ]]; then
        last_summary=$(grep -A 5 "本轮做了什么" "$iter_file" 2>/dev/null | tail -n +2 | head -3 | tr '\n' ' ' | sed 's/"/\\"/g')
    fi

    local completion_pct=0
    if [[ $AUTO_ROUNDS -gt 0 && $CURRENT_ITER -gt 0 ]]; then
        completion_pct=$((CURRENT_ITER * 100 / AUTO_ROUNDS))
    fi

    cat > "${RUN_DIR}/status.json" <<EOJSON
{
  "run_id": "${RUN_ID}",
  "version": "${CL_VERSION}",
  "engine": "${ENGINE}",
  "current_iter": ${CURRENT_ITER},
  "total_rounds": ${AUTO_ROUNDS},
  "completion_pct": ${completion_pct},
  "workdir": "${WORKDIR}",
  "iteration_model": "${ITERATION_MODEL}",
  "review_model": "${REVIEW_MODEL}",
  "last_update": "$(date -Iseconds)",
  "last_summary": "${last_summary}",
  "success_count": ${SUCCESS_COUNT},
  "fail_count": ${FAIL_COUNT},
  "consecutive_fails": ${CONSECUTIVE_FAILS},
  "total_time_seconds": $((SECONDS - TOTAL_TIME)),
  "continuous": ${CONTINUOUS_MODE},
  "dashboard_port": ${DASHBOARD_PORT},
  "status": "running"
}
EOJSON
}

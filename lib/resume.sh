#!/usr/bin/env bash
#===============================================================================
# resume.sh - Run resume management
#===============================================================================

[[ -n "${_CL_RESUME_LOADED:-}" ]] && return 0
_CL_RESUME_LOADED=1

#-------------------------------------------------------------------------------
# Get latest run directory
#-------------------------------------------------------------------------------
get_latest_run_dir() {
    if [[ ! -d "$RUNS_DIR" ]]; then
        return 1
    fi
    local latest
    latest=$(find "$RUNS_DIR" -mindepth 1 -maxdepth 1 -type d 2>/dev/null | sort -r | head -n 1)
    [[ -z "$latest" ]] && return 1
    echo "$latest"
}

#-------------------------------------------------------------------------------
# Resume from a previous run
#-------------------------------------------------------------------------------
resume_from_run() {
    local run_id="$1"

    if [[ "$run_id" == "__LATEST__" ]]; then
        run_id=$(get_latest_run_dir || true)
        if [[ -z "$run_id" ]]; then
            print_error "No previous run found to resume"
            exit 1
        fi
    fi

    # Find run directory
    if [[ -d "$run_id" ]]; then
        RUN_DIR="$run_id"
    elif [[ -d "${RUNS_DIR}/${run_id}" ]]; then
        RUN_DIR="${RUNS_DIR}/${run_id}"
    else
        print_error "Run directory not found: $run_id"
        exit 1
    fi

    RUN_ID="$(basename "$RUN_DIR")"

    # Restore from config
    local config_file="${RUN_DIR}/config.json"
    if [[ -f "$config_file" ]]; then
        print_info "Restoring settings from config..."
        load_config_file "$config_file"
    fi

    # Restore from status
    local status_file="${RUN_DIR}/status.json"
    if [[ -f "$status_file" ]] && command -v jq &>/dev/null; then
        CURRENT_ITER=$(jq -r '.current_iter // 0' "$status_file")
        SUCCESS_COUNT=$(jq -r '.success_count // 0' "$status_file")
        FAIL_COUNT=$(jq -r '.fail_count // 0' "$status_file")
        local saved_time
        saved_time=$(jq -r '.total_time_seconds // 0' "$status_file")
        [[ "$saved_time" =~ ^[0-9]+$ ]] && TOTAL_TIME=$((SECONDS - saved_time))

        # Restore engine if saved
        local saved_engine
        saved_engine=$(jq -r '.engine // empty' "$status_file")
        [[ -n "$saved_engine" ]] && ENGINE="$saved_engine"

        print_info "Restored to iteration ${CURRENT_ITER}"
    else
        print_warn "Cannot restore full state (jq missing or no status file)"
        CURRENT_ITER=0
    fi

    # Restore requirements
    if [[ -f "${RUN_DIR}/req.txt" ]]; then
        REQ=$(cat "${RUN_DIR}/req.txt")
    fi

    print_success "Run resumed: ${RUN_ID}"
    print_info "Engine: ${ENGINE} | Iteration: ${CURRENT_ITER} | Workdir: ${WORKDIR}"
    RESUMED_MODE=true
}

#-------------------------------------------------------------------------------
# Initialize new run directory
#-------------------------------------------------------------------------------
init_run_directory() {
    local timestamp
    timestamp=$(date '+%Y%m%d_%H%M%S')
    local random_str
    random_str=$(head /dev/urandom | tr -dc 'a-z0-9' | head -c 4)
    RUN_ID="${timestamp}_${random_str}"
    RUN_DIR="${RUNS_DIR}/${RUN_ID}"

    mkdir -p "$RUN_DIR"

    log_event "INIT" "Session started"
    log_event "INIT" "RUN_ID: ${RUN_ID}"
    log_event "INIT" "ENGINE: ${ENGINE}"
    log_event "INIT" "WORKDIR: ${WORKDIR}"
    log_event "INIT" "ITERATION_MODEL: ${ITERATION_MODEL}"
    log_event "INIT" "REVIEW_MODEL: ${REVIEW_MODEL}"

    echo "$REQ" > "${RUN_DIR}/req.txt"

    print_header "Session Initialized"
    print_info "Run ID: $RUN_ID"
    print_info "Run dir: $RUN_DIR"
    print_info "Engine: $ENGINE"
}

#-------------------------------------------------------------------------------
# Graceful shutdown
#-------------------------------------------------------------------------------
cleanup_and_exit() {
    echo ""
    print_warn "Saving state before exit..."

    # Update status to stopped
    if [[ -n "${RUN_DIR:-}" && -d "${RUN_DIR:-}" ]]; then
        write_status_json "" 2>/dev/null || true
        # Overwrite status field
        if command -v jq &>/dev/null && [[ -f "${RUN_DIR}/status.json" ]]; then
            local tmp
            tmp=$(jq '.status = "stopped"' "${RUN_DIR}/status.json")
            echo "$tmp" > "${RUN_DIR}/status.json"
        fi
        log_event "EXIT" "User exit at iteration ${CURRENT_ITER}"
    fi

    # Stop dashboard
    if [[ -n "${DASHBOARD_PID:-}" ]]; then
        kill "$DASHBOARD_PID" 2>/dev/null || true
        print_info "Dashboard stopped"
    fi

    print_info "State saved to: ${RUN_DIR:-unknown}"
    exit 0
}

sigint_handler() {
    echo ""
    echo -e "${YELLOW}Exit? [y/N] (5s timeout = continue)${NC}"
    read -t 5 -r confirm
    if [[ "$confirm" =~ ^[Yy]$ ]]; then
        cleanup_and_exit
    else
        print_info "Continuing..."
    fi
}

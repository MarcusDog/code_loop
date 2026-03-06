#!/usr/bin/env bash
#===============================================================================
# feedback.sh - User feedback collection (terminal + web API injection)
#===============================================================================

[[ -n "${_CL_FEEDBACK_LOADED:-}" ]] && return 0
_CL_FEEDBACK_LOADED=1

#-------------------------------------------------------------------------------
# Wait between iterations and collect feedback
#-------------------------------------------------------------------------------
wait_with_feedback() {
    local wait_seconds=$1
    local feedback_file=$2
    local iter_num=$3

    # Auto/continuous mode: skip wait
    if [[ "$AUTO_RUN" == true ]]; then
        print_info "Auto mode: skipping wait"
        # Check web feedback queue
        _check_web_feedback "$feedback_file" "$iter_num"
        return 1
    fi

    local temp_feedback="${RUN_DIR}/.feedback_temp_${iter_num}.txt"
    : > "$temp_feedback"

    echo ""
    echo -e "${CYAN}Commands:${NC}"
    echo -e "  ${YELLOW}go|skip${NC}    - Next iteration immediately"
    echo -e "  ${YELLOW}last${NC}       - Show last iteration summary"
    echo -e "  ${YELLOW}list${NC}       - Show recent iterations"
    echo -e "  ${YELLOW}engine${NC}     - Switch engine"
    echo -e "  ${YELLOW}model${NC}      - Switch model"
    echo -e "  ${YELLOW}[text]${NC}     - Enter feedback (type END to finish)"
    echo -e "  ${YELLOW}[empty]${NC}    - Auto-countdown ${wait_seconds}s"
    echo ""

    local countdown=$wait_seconds

    while [[ $countdown -gt 0 ]]; do
        # Show countdown
        if [[ "$SHOW_PROGRESS" == true ]]; then
            local progress=$((wait_seconds - countdown))
            local pct=$((progress * 100 / wait_seconds))
            local bar_len=30
            local filled=$((progress * bar_len / wait_seconds))
            local empty=$((bar_len - filled))
            printf "\r${BLUE}[Wait]${NC} ["
            printf "%${filled}s" | tr ' ' '#'
            printf "%${empty}s" | tr ' ' '-'
            printf "] %3d%% | go/last/list/engine/model" "$pct"
        fi

        if IFS= read -t 1 -r line 2>/dev/null; then
            echo -ne "\r\033[K"
            local cmd
            cmd=$(echo "$line" | tr -d '[:space:]' | tr '[:upper:]' '[:lower:]')

            case "$cmd" in
                go|skip|next|继续)
                    print_info "Skipping to next iteration"
                    break
                    ;;
                last|summary|摘要)
                    _show_iteration_summary $((CURRENT_ITER))
                    ;;
                list|history|历史)
                    _list_recent_iterations 5
                    ;;
                engine|引擎)
                    echo -n "New engine name: "
                    read -r new_eng
                    engine_switch "$new_eng" 2>/dev/null || true
                    ;;
                model|模型)
                    echo -n "New model name: "
                    read -r new_mod
                    ITERATION_MODEL="$new_mod"
                    MODEL="$new_mod"
                    print_info "Iteration model set to: $new_mod"
                    ;;
                "")
                    ;;
                *)
                    echo -e "${GREEN}Receiving feedback... (type END to finish)${NC}"
                    local fb="$line"$'\n'
                    while IFS= read -r line; do
                        [[ "$line" == "END" ]] && break
                        fb+="${line}"$'\n'
                    done
                    if [[ -n "$fb" ]]; then
                        echo "$fb" >> "$temp_feedback"
                        print_success "Feedback received ($(echo "$fb" | wc -c) bytes)"
                    fi
                    ;;
            esac
        fi

        ((countdown--))
    done

    echo ""

    # Check web feedback
    _check_web_feedback "$temp_feedback" "$iter_num"

    # Save feedback if any
    if [[ -s "$temp_feedback" ]]; then
        {
            echo "# Iteration ${iter_num} User Feedback"
            echo "Time: $(date '+%Y-%m-%d %H:%M:%S')"
            echo "---"
            echo ""
            cat "$temp_feedback"
        } > "$feedback_file"
        log_event "FEEDBACK" "Feedback received for iteration ${iter_num}"
        rm -f "$temp_feedback"
        return 0
    else
        rm -f "$temp_feedback"
        return 1
    fi
}

#-------------------------------------------------------------------------------
# Check web dashboard feedback queue
#-------------------------------------------------------------------------------
_check_web_feedback() {
    local target_file="$1"
    local iter_num="$2"
    local web_fb="${RUN_DIR}/.web_feedback.txt"

    if [[ -f "$web_fb" && -s "$web_fb" ]]; then
        print_info "Web feedback detected, incorporating..."
        cat "$web_fb" >> "$target_file"
        : > "$web_fb"
        log_event "FEEDBACK" "Web feedback injected for iteration ${iter_num}"
    fi
}

#-------------------------------------------------------------------------------
# Show iteration summary
#-------------------------------------------------------------------------------
_show_iteration_summary() {
    local iter=$1
    local iter_file="${RUN_DIR}/iter_$(printf "%03d" $iter).md"

    if [[ -f "$iter_file" ]]; then
        echo -e "${CYAN}=== Iteration ${iter} Summary ===${NC}"
        grep -A 20 "Changes Made\|本轮做了什么" "$iter_file" 2>/dev/null | head -15 || echo "Cannot read summary"
    else
        echo -e "${YELLOW}Iteration ${iter} file not found${NC}"
    fi
}

#-------------------------------------------------------------------------------
# List recent iterations
#-------------------------------------------------------------------------------
_list_recent_iterations() {
    local count=${1:-5}
    echo -e "${CYAN}Recent ${count} iterations:${NC}"
    for ((i=CURRENT_ITER; i>=1 && i>=CURRENT_ITER-count+1; i--)); do
        local iter_file="${RUN_DIR}/iter_$(printf "%03d" $i).md"
        if [[ -f "$iter_file" ]]; then
            echo -e "  ${GREEN}+${NC} Round ${i} ($(stat -c %y "$iter_file" 2>/dev/null | cut -d'.' -f1))"
        else
            echo -e "  ${RED}-${NC} Round ${i} (missing)"
        fi
    done
}

#-------------------------------------------------------------------------------
# Show runtime stats
#-------------------------------------------------------------------------------
show_stats() {
    local elapsed=$((SECONDS - ITER_START_TIME))
    local total_elapsed=$((SECONDS - TOTAL_TIME))

    echo -e "${CYAN}=== Stats ===${NC}"
    echo -e "  Total time: $(format_time $total_elapsed) | Engine: ${ENGINE}"
    if [[ $CURRENT_ITER -gt 0 ]]; then
        local avg=$((total_elapsed / CURRENT_ITER))
        echo -e "  Iteration: ${CURRENT_ITER} | This round: $(format_time $elapsed) | Avg: $(format_time $avg)"
        echo -e "  Success: ${SUCCESS_COUNT} | Fail: ${FAIL_COUNT}"
        if [[ $AUTO_ROUNDS -gt 0 ]]; then
            echo -e "  Progress: ${CURRENT_ITER}/${AUTO_ROUNDS} ($((CURRENT_ITER * 100 / AUTO_ROUNDS))%)"
        fi
    fi
    echo ""
}

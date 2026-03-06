#!/usr/bin/env bash
#===============================================================================
# models.sh - Model connection testing, switching, timeout execution, retries
#===============================================================================

[[ -n "${_CL_MODELS_LOADED:-}" ]] && return 0
_CL_MODELS_LOADED=1

#-------------------------------------------------------------------------------
# Test model connection via engine adapter
#-------------------------------------------------------------------------------
check_model_connection() {
    local model="$1"
    local timeout_val=120  # NVIDIA LLM 首次调用可能慢（实测约 25s）

    # 清理模型名（去除不可见字符）
    local model_clean
    model_clean=$(printf '%s' "$model" | LC_ALL=C tr -cd '[:print:]')
    if [[ "$model_clean" != "$model" ]]; then
        print_warn "模型名包含不可见字符，已自动清理: '$model' → '$model_clean'"
        model="$model_clean"
    fi

    print_info "Testing model connection: $model (via ${ENGINE})"
    local test_output
    test_output=$(timeout "$timeout_val" bash -c \
        "$(declare -f engine_test_model); engine_test_model $(printf '%q' "$model")" 2>&1)
    local rc=$?
    if [[ $rc -eq 0 ]]; then
        print_success "Model connection OK: $model"
        return 0
    else
        print_error "Model connection failed: $model (exit=$rc)"
        # 显示具体错误而非静默失败
        if [[ -n "$test_output" ]]; then
            echo "$test_output" | grep -v '^$' | head -8 | while IFS= read -r line; do
                echo -e "  ${RED}>${NC} $line"
            done
        fi
        return 1
    fi
}

#-------------------------------------------------------------------------------
# Switch model (iteration or review)
#-------------------------------------------------------------------------------
switch_model() {
    local current_model="$1"
    local backup_model="$2"
    local model_type="$3"

    print_warn "Switching ${model_type} model..."
    print_info "Current: $current_model -> Backup: $backup_model"

    if check_model_connection "$backup_model"; then
        if [[ "$model_type" == "iteration" ]]; then
            ITERATION_MODEL="$backup_model"
            MODEL="$backup_model"
        else
            REVIEW_MODEL="$backup_model"
        fi
        print_success "Switched to backup model: $backup_model"
        log_event "MODEL_SWITCH" "${model_type} model: ${current_model} -> ${backup_model}"
        return 0
    else
        print_error "Backup model also unreachable: $backup_model"
        return 1
    fi
}

#-------------------------------------------------------------------------------
# Run engine with timeout and liveness monitoring
#-------------------------------------------------------------------------------
run_with_timeout() {
    local model="$1"
    local model_type="$2"
    local output_file="$3"
    local task_message="$4"
    shift 4
    local args=("$@")
    local timeout=$TIMEOUT_SECONDS

    print_info "Executing (timeout ${timeout}s): ${ENGINE} model=${model} ..."
    : > "$output_file"

    # Collect attachment summary for dump
    local attachment_summary=""
    local i=0
    while [[ $i -lt ${#args[@]} ]]; do
        if [[ "${args[$i]}" == "-f" && $((i+1)) -lt ${#args[@]} ]]; then
            attachment_summary+="${args[$((i+1))]}"$'\n'
            ((i+=2))
        else
            ((i++))
        fi
    done

    # Run via engine adapter in background
    engine_run "$model" "$output_file" "$task_message" "${args[@]}" &
    local cmd_pid=$!
    local start_time=$SECONDS
    local last_active_time=$SECONDS
    local last_file_size=0
    local last_cpu_ticks=0
    local next_heartbeat=$((SECONDS + 60))

    while kill -0 "$cmd_pid" 2>/dev/null; do
        sleep "$STALL_CHECK_INTERVAL"
        local now=$SECONDS
        local elapsed=$((now - start_time))
        local file_size
        file_size=$(file_size_bytes "$output_file")
        local cpu_ticks
        cpu_ticks=$(get_process_cpu_ticks "$cmd_pid")
        local has_activity=false

        if [[ "$file_size" =~ ^[0-9]+$ ]] && [[ "$cpu_ticks" =~ ^[0-9]+$ ]]; then
            if (( file_size > last_file_size )) || (( cpu_ticks > last_cpu_ticks )); then
                has_activity=true
            fi
        fi

        # 也检测工作目录文件变化（opencode 可能直接写文件而不输出到 stdout）
        if [[ "$has_activity" == false && -d "${WORKDIR:-}" ]]; then
            local wdir_recent
            wdir_recent=$(find "$WORKDIR" -type f -newer "$output_file" -not -path '*/\.*' 2>/dev/null | wc -l)
            [[ $wdir_recent -gt 0 ]] && has_activity=true
        fi

        [[ "$has_activity" == true ]] && last_active_time=$now

        local idle_seconds=$((now - last_active_time))
        last_file_size=$file_size
        last_cpu_ticks=$cpu_ticks

        # Heartbeat
        if (( now >= next_heartbeat )); then
            print_info "Running: elapsed=${elapsed}s idle=${idle_seconds}s output=${file_size}B"
            # Write status for dashboard
            write_status_json "" 2>/dev/null || true
            next_heartbeat=$((now + 60))
        fi

        # Hard timeout
        if (( elapsed >= timeout )); then
            print_error "Timeout (${timeout}s) - killing process"
            local dump_path=""
            local cmd_preview="engine_run ${model} [${#args[@]} args]"
            dump_path=$(create_stall_dump "timeout" "$model_type" "$model" "$cmd_pid" \
                "$output_file" "$task_message" "$elapsed" "$idle_seconds" \
                "$file_size" "$cpu_ticks" "$cmd_preview" "$attachment_summary")
            [[ -n "$dump_path" ]] && print_warn "Dump saved: $dump_path"
            terminate_process_tree "$cmd_pid"
            wait "$cmd_pid" 2>/dev/null || true
            return 124
        fi

        # Soft stall detection
        if (( elapsed >= STALL_MIN_RUNTIME && idle_seconds >= STALL_IDLE_SECONDS )); then
            print_error "Stall detected: ${idle_seconds}s with no activity"
            local dump_path=""
            local cmd_preview="engine_run ${model} [${#args[@]} args]"
            dump_path=$(create_stall_dump "stall" "$model_type" "$model" "$cmd_pid" \
                "$output_file" "$task_message" "$elapsed" "$idle_seconds" \
                "$file_size" "$cpu_ticks" "$cmd_preview" "$attachment_summary")
            [[ -n "$dump_path" ]] && print_warn "Dump saved: $dump_path"
            terminate_process_tree "$cmd_pid"
            wait "$cmd_pid" 2>/dev/null || true
            return 125
        fi
    done

    wait "$cmd_pid"
    return $?
}

#-------------------------------------------------------------------------------
# Run with retries and automatic model switching
#-------------------------------------------------------------------------------
run_model_with_retries() {
    local model="$1"
    local backup_model="$2"
    local model_type="$3"
    local output_file="$4"
    local task_message="$5"
    shift 5
    local args=("$@")

    local retry=0
    local exit_code=1
    local active_model="$model"

    while [[ $retry -lt $MAX_STALL_RETRIES ]]; do
        print_info "Task: ${model_type} (attempt $((retry+1))/${MAX_STALL_RETRIES})..."
        run_with_timeout "$active_model" "$model_type" "$output_file" "$task_message" "${args[@]}"
        exit_code=$?

        # 成功条件: exit_code=0 且 (输出文件非空 OR 工作目录有文件被修改)
        local workdir_has_changes=false
        if [[ -d "${WORKDIR:-}" ]]; then
            local recent_changes
            recent_changes=$(find "$WORKDIR" -type f -newer "$output_file" -not -path '*/\.*' 2>/dev/null | wc -l)
            [[ $recent_changes -gt 0 ]] && workdir_has_changes=true
        fi

        if [[ $exit_code -eq 0 ]] && { [[ -s "$output_file" ]] || [[ "$workdir_has_changes" == true ]]; }; then
            MODEL="$active_model"
            CONSECUTIVE_FAILS=0
            return 0
        fi

        ((retry++))
        if [[ $exit_code -eq 124 || $exit_code -eq 125 ]]; then
            log_event "STALL" "${model_type} stall/timeout (exit=${exit_code}, attempt ${retry}/${MAX_STALL_RETRIES})"
        else
            log_event "ERROR" "${model_type} failed (exit=${exit_code}, attempt ${retry}/${MAX_STALL_RETRIES})"
        fi

        if [[ $retry -lt $MAX_STALL_RETRIES ]]; then
            if ! check_model_connection "$active_model"; then
                print_warn "Model unreachable, trying backup..."
                if [[ -n "$backup_model" && "$active_model" != "$backup_model" ]]; then
                    local switch_type="iteration"
                    [[ "$model_type" == "review" ]] && switch_type="review"
                    if switch_model "$active_model" "$backup_model" "$switch_type"; then
                        active_model="$backup_model"
                    fi
                fi
            fi
            print_info "Retrying in ${RETRY_DELAY}s..."
            sleep "$RETRY_DELAY"
        fi
    done

    ((CONSECUTIVE_FAILS++))
    print_error "${model_type} failed after ${MAX_STALL_RETRIES} attempts"
    return $exit_code
}

#-------------------------------------------------------------------------------
# Execute iteration with recovery
#-------------------------------------------------------------------------------
execute_iteration_with_recovery() {
    local iter_num="$1"
    local model="$2"
    local iter_prompt_content="$3"
    shift 3
    local file_args=("$@")
    local output_file="${RUN_DIR}/iter_${iter_num}_raw.txt"
    local prompt_file="${RUN_DIR}/.iter_prompt_temp.md"

    echo "$iter_prompt_content" > "$prompt_file"
    file_args+=(-f "$prompt_file")

    # Check for pending feedback and inject
    if [[ -n "${FEEDBACK_QUEUE:-}" && -f "${FEEDBACK_QUEUE:-}" && -s "${FEEDBACK_QUEUE:-}" ]]; then
        local fb_file="${RUN_DIR}/.feedback_inject.md"
        {
            echo "## User Feedback (injected)"
            cat "$FEEDBACK_QUEUE"
        } > "$fb_file"
        file_args+=(-f "$fb_file")
        : > "$FEEDBACK_QUEUE"
        print_info "Injected pending feedback into this iteration"
    fi

    if run_model_with_retries "$model" "$ITERATION_MODEL_BACKUP" "iteration" "$output_file" \
        "Read attachments and execute this iteration's optimization task. Make changes directly in the working directory." "${file_args[@]}"; then
        LAST_OUTPUT_FILE="$output_file"
        print_success "Iteration ${CURRENT_ITER} completed"
        return 0
    fi

    log_event "ERROR" "Iteration ${CURRENT_ITER} ultimately failed"
    return 1
}

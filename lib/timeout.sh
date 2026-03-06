#!/usr/bin/env bash
#===============================================================================
# timeout.sh - Stall detection, process management, diagnostic dumps
#===============================================================================

[[ -n "${_CL_TIMEOUT_LOADED:-}" ]] && return 0
_CL_TIMEOUT_LOADED=1

#-------------------------------------------------------------------------------
# Process CPU ticks (Linux /proc)
#-------------------------------------------------------------------------------
get_process_cpu_ticks() {
    local pid="$1"
    local total=0

    # 读取该进程的 CPU ticks
    local stat_file="/proc/${pid}/stat"
    if [[ -r "$stat_file" ]]; then
        local ticks
        ticks=$(awk '{print $14+$15}' "$stat_file" 2>/dev/null || echo 0)
        total=$((total + ticks))
    fi

    # 递归统计所有子孙进程的 CPU ticks（检测 opencode/子进程的 API 调用活动）
    local child_pid
    for child_pid in $(pgrep -P "$pid" 2>/dev/null); do
        local child_stat="/proc/${child_pid}/stat"
        if [[ -r "$child_stat" ]]; then
            local child_ticks
            child_ticks=$(awk '{print $14+$15}' "$child_stat" 2>/dev/null || echo 0)
            total=$((total + child_ticks))
        fi
        # 一层孙进程
        local grandchild_pid
        for grandchild_pid in $(pgrep -P "$child_pid" 2>/dev/null); do
            local gc_stat="/proc/${grandchild_pid}/stat"
            if [[ -r "$gc_stat" ]]; then
                local gc_ticks
                gc_ticks=$(awk '{print $14+$15}' "$gc_stat" 2>/dev/null || echo 0)
                total=$((total + gc_ticks))
            fi
        done
    done

    echo "$total"
}

#-------------------------------------------------------------------------------
# Terminate process tree gracefully then forcefully
#-------------------------------------------------------------------------------
terminate_process_tree() {
    local pid="$1"
    pkill -TERM -P "$pid" 2>/dev/null || true
    kill -TERM "$pid" 2>/dev/null || true
    sleep 2
    pkill -KILL -P "$pid" 2>/dev/null || true
    kill -KILL "$pid" 2>/dev/null || true
}

#-------------------------------------------------------------------------------
# Create diagnostic dump on stall/timeout
#-------------------------------------------------------------------------------
create_stall_dump() {
    local reason="$1" model_type="$2" model="$3" pid="$4"
    local output_file="$5" task_message="$6" elapsed="$7" idle_seconds="$8"
    local file_size="$9" cpu_ticks="${10}" command_preview="${11}" attachment_summary="${12}"

    if [[ -z "${RUN_DIR:-}" || ! -d "$RUN_DIR" ]]; then
        echo ""
        return 0
    fi

    local dumps_dir="${RUN_DIR}/dumps"
    mkdir -p "$dumps_dir"
    local dump_id
    dump_id="$(date '+%Y%m%d_%H%M%S')_${model_type}_iter$(printf "%03d" "${CURRENT_ITER:-0}")_${reason}"
    local dump_dir="${dumps_dir}/${dump_id}"
    mkdir -p "$dump_dir"

    # Summary
    {
        echo "# Stall Dump"
        echo "generated_at: $(date '+%Y-%m-%d %H:%M:%S')"
        echo "reason: ${reason}"
        echo "engine: ${ENGINE}"
        echo "run_id: ${RUN_ID}"
        echo "current_iter: ${CURRENT_ITER}"
        echo "model_type: ${model_type}"
        echo "model: ${model}"
        echo "pid: ${pid}"
        echo "elapsed_seconds: ${elapsed}"
        echo "idle_seconds: ${idle_seconds}"
        echo "output_size_bytes: ${file_size}"
        echo "cpu_ticks: ${cpu_ticks}"
        echo "workdir: ${WORKDIR}"
    } > "${dump_dir}/summary.txt"

    # Command context
    {
        echo "command: ${command_preview}"
        echo ""
        echo "task_message:"
        if [[ "${DUMP_INCLUDE_TASK_MESSAGE}" == "true" ]]; then
            echo "${task_message}"
        else
            echo "[redacted]"
        fi
        echo ""
        echo "attachments:"
        echo "${attachment_summary}"
    } > "${dump_dir}/command_context.txt"

    # Output tail
    if [[ -f "$output_file" ]]; then
        tail -n "$DUMP_TAIL_LINES" "$output_file" > "${dump_dir}/output_tail_raw.log" 2>/dev/null || true
        tail -n "$DUMP_TAIL_LINES" "$output_file" 2>/dev/null | strip_ansi > "${dump_dir}/output_tail_clean.log" || true
    fi

    # System snapshot
    {
        echo "date: $(date '+%Y-%m-%d %H:%M:%S')"
        echo "uptime:"; uptime 2>/dev/null || true
        echo ""; echo "loadavg:"; cat /proc/loadavg 2>/dev/null || true
        echo ""; echo "memory:"; free -h 2>/dev/null || true
        echo ""; echo "disk:"; df -h "${WORKDIR:-/}" 2>/dev/null || true
    } > "${dump_dir}/system_snapshot.txt"

    # Process info
    ps -o pid,ppid,stat,pcpu,pmem,etime,command -p "$pid" > "${dump_dir}/process_ps.txt" 2>/dev/null || true
    pgrep -P "$pid" > "${dump_dir}/child_pids.txt" 2>/dev/null || true
    if [[ -s "${dump_dir}/child_pids.txt" ]]; then
        xargs -r ps -o pid,ppid,stat,pcpu,pmem,etime,command -p < "${dump_dir}/child_pids.txt" \
            > "${dump_dir}/child_process_ps.txt" 2>/dev/null || true
    fi
    if command -v pstree >/dev/null 2>&1; then
        pstree -ap "$pid" > "${dump_dir}/process_tree.txt" 2>/dev/null || true
    fi

    log_event "DUMP" "Stall dump: ${dump_dir} (reason=${reason}, engine=${ENGINE})"
    echo "$dump_dir"
}

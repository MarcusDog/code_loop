#!/usr/bin/env bash
#===============================================================================
# engines/opencode.sh - opencode CLI adapter
#
# Interface functions:
#   engine_name()        - Return engine name
#   engine_check()       - Check if CLI is installed
#   engine_test_model()  - Test model connection
#   engine_run()         - Execute task
#   engine_list_models() - List available models (optional)
#===============================================================================

engine_name() {
    echo "opencode"
}

engine_check() {
    command -v opencode &>/dev/null
}

engine_test_model() {
    local model="$1"
    local output
    # Step 1: 快速检查模型是否在可用列表（纯文本精确匹配，避免 unicode 隐藏字符问题）
    local model_clean
    model_clean=$(printf '%s' "$model" | LC_ALL=C tr -cd '[:print:]')
    local found=false
    while IFS= read -r line; do
        local line_clean
        line_clean=$(printf '%s' "$line" | LC_ALL=C tr -cd '[:print:]')
        if [[ "$line_clean" == "$model_clean" ]]; then
            found=true
            break
        fi
    done < <(opencode models 2>/dev/null)

    if [[ "$found" != true ]]; then
        echo "Model not found: '$model' (check for typos or invalid provider prefix)" >&2
        echo "Run: opencode models | grep <keyword>" >&2
        return 1
    fi

    # Step 2: 实际调用测试 (90s 超时，NVIDIA 模型首次响应可能慢)
    output=$(timeout 90 opencode run -m "$model" "Reply with the single word: PONG" 2>&1)
    local rc=$?
    if [[ $rc -ne 0 ]]; then
        echo "Model call failed (exit=$rc): $model" >&2
        # 显示错误的关键行
        echo "$output" | grep -i "error\|Error\|fail" | head -5 >&2
        return 1
    fi
    # 检查是否有实质性输出（不只是 ANSI 转义码）
    local text_output
    text_output=$(echo "$output" | sed 's/\x1b\[[0-9;]*m//g' | grep -v '^[[:space:]]*$' | tail -5)
    if [[ -z "$text_output" ]]; then
        echo "Model returned empty response: $model" >&2
        return 1
    fi
    return 0
}

engine_run() {
    local model="$1"
    local output_file="$2"
    local task_message="$3"
    shift 3
    local args=("$@")

    # opencode 需要 PTY（伪终端）才能将 TUI 输出写入文件
    # 使用 Python pty 模块在 PTY 环境中运行 opencode 并捕获输出
    if command -v python3 &>/dev/null; then
        python3 - "$model" "$output_file" "$task_message" "${args[@]}" <<'PYEOF'
import sys, os, pty, select, subprocess

model       = sys.argv[1]
output_file = sys.argv[2]
task_msg    = sys.argv[3]
extra_args  = sys.argv[4:]

cmd = ["opencode", "run", "-m", model] + extra_args + ["--", task_msg]

master_fd, slave_fd = pty.openpty()

# Large terminal size so long lines aren't wrapped
try:
    import fcntl, termios, struct
    fcntl.ioctl(slave_fd, termios.TIOCSWINSZ,
                struct.pack('HHHH', 50, 220, 0, 0))
except Exception:
    pass

proc = subprocess.Popen(
    cmd,
    stdin=slave_fd,
    stdout=slave_fd,
    stderr=slave_fd,
    close_fds=True,
    preexec_fn=os.setsid,
)
os.close(slave_fd)

# Stream PTY output directly to file (enables stall detection via file size growth)
try:
    with open(output_file, 'wb', buffering=0) as out_f:
        while True:
            r, _, _ = select.select([master_fd], [], [], 1.0)
            if r:
                try:
                    data = os.read(master_fd, 4096)
                    if not data:
                        break
                    out_f.write(data)
                except OSError:
                    break
            else:
                # Timeout on select: check if process finished
                if proc.poll() is not None:
                    # Drain any remaining output
                    try:
                        while True:
                            r2, _, _ = select.select([master_fd], [], [], 0.1)
                            if not r2:
                                break
                            data = os.read(master_fd, 4096)
                            if not data:
                                break
                            out_f.write(data)
                    except OSError:
                        pass
                    break
except KeyboardInterrupt:
    proc.terminate()
finally:
    try:
        os.close(master_fd)
    except OSError:
        pass

proc.wait()
sys.exit(proc.returncode)
PYEOF
        return $?
    else
        # Fallback: script command for PTY emulation
        local script_file="${output_file%.txt}_script.txt"
        script -q -e -c "opencode run -m $(printf '%q' "$model") ${args[*]} -- $(printf '%q' "$task_message")" "$script_file" 2>&1
        local rc=$?
        # script adds binary control chars; strip and save
        sed 's/\x1b\[[0-9;]*[mGKHF]//g; s/\r//g' "$script_file" > "$output_file" 2>/dev/null
        rm -f "$script_file"
        return $rc
    fi
}

engine_list_models() {
    # Show live model list from opencode
    local models
    models=$(opencode models 2>/dev/null) || { echo "(failed to fetch models)"; return 1; }

    echo ""
    echo "=== 免费模型 (无需 API Key) ==="
    echo "$models" | grep "^opencode/"
    echo ""
    echo "=== Nvidia 模型 (需要 NVIDIA_API_KEY) ==="
    echo "$models" | grep "^nvidia/" | grep -i "kimi\|glm\|minimax\|deepseek" | head -15
    echo ""
    echo "=== Antigravity/Claude 模型 (需要 Antigravity_API_KEY) ==="
    echo "$models" | grep "^antigravity/" | head -10
    echo ""
    echo "常用推荐:"
    echo "  opencode/minimax-m2.5-free  (免费，无需 Key)"
    echo "  nvidia/moonshotai/kimi-k2.5  (需要 NVIDIA_API_KEY)"
    echo "  nvidia/moonshotai/kimi-k2-instruct  (需要 NVIDIA_API_KEY)"
    echo "  nvidia/z-ai/glm5  (需要 NVIDIA_API_KEY)"
    echo "  nvidia/minimaxai/minimax-m2.1  (需要 NVIDIA_API_KEY)"
    echo "  antigravity/claude-opus-4-6-thinking  (需要 Antigravity_API_KEY)"
    echo ""
    echo "  运行 'opencode models' 查看完整列表"
}

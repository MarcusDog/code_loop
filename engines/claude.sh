#!/usr/bin/env bash
#===============================================================================
# engines/claude.sh - Claude Code CLI adapter
#
# Uses `claude -p` (print/pipe mode) for non-interactive execution.
# Supports model selection via --model flag.
#
# Interface functions:
#   engine_name()        - Return engine name
#   engine_check()       - Check if CLI is installed
#   engine_test_model()  - Test model connection
#   engine_run()         - Execute task
#   engine_list_models() - List available models
#===============================================================================

engine_name() {
    echo "claude"
}

engine_check() {
    command -v claude &>/dev/null
}

engine_test_model() {
    local model="$1"
    # Map short names to model IDs
    local model_id
    model_id=$(_claude_resolve_model "$model")

    timeout 30 claude -p --model "$model_id" "Reply with just the word OK" &>/dev/null
}

engine_run() {
    local model="$1"
    local output_file="$2"
    local task_message="$3"
    shift 3
    local args=("$@")

    local model_id
    model_id=$(_claude_resolve_model "$model")

    # Build the full prompt: task message + attached file contents
    local full_prompt="$task_message"

    # Process -f file arguments: read each file and append to prompt
    local i=0
    while [[ $i -lt ${#args[@]} ]]; do
        if [[ "${args[$i]}" == "-f" && $((i+1)) -lt ${#args[@]} ]]; then
            local fpath="${args[$((i+1))]}"
            if [[ -f "$fpath" ]]; then
                full_prompt+=$'\n\n'"--- Attached file: $(basename "$fpath") ---"$'\n'
                full_prompt+=$(cat "$fpath")
                full_prompt+=$'\n'"--- End of $(basename "$fpath") ---"
            fi
            ((i+=2))
        else
            ((i++))
        fi
    done

    # Run claude in pipe mode with working directory
    local claude_args=(
        -p
        --model "$model_id"
        --max-turns "${CLAUDE_MAX_TURNS:-50}"
    )

    # Add working directory if set
    if [[ -n "${WORKDIR:-}" && -d "${WORKDIR:-}" ]]; then
        claude_args+=(--directory "$WORKDIR")
    fi

    # Execute
    echo "$full_prompt" | claude "${claude_args[@]}" > "$output_file" 2>&1
}

engine_list_models() {
    echo "Available Claude models:"
    echo "  sonnet          (claude-sonnet-4-6, recommended for coding)"
    echo "  opus            (claude-opus-4-6, deepest reasoning)"
    echo "  haiku           (claude-haiku-4-5, fast and light)"
    echo "  claude-sonnet-4-6   (explicit model ID)"
    echo "  claude-opus-4-6     (explicit model ID)"
}

#-------------------------------------------------------------------------------
# Internal: resolve short model names to full IDs
#-------------------------------------------------------------------------------
_claude_resolve_model() {
    local model="$1"
    case "$model" in
        sonnet|Sonnet)          echo "claude-sonnet-4-6" ;;
        opus|Opus)              echo "claude-opus-4-6" ;;
        haiku|Haiku)            echo "claude-haiku-4-5" ;;
        claude-sonnet-4-6)      echo "claude-sonnet-4-6" ;;
        claude-opus-4-6)        echo "claude-opus-4-6" ;;
        claude-haiku-4-5*)      echo "$model" ;;
        *)                      echo "$model" ;;
    esac
}

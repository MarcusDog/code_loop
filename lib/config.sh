#!/usr/bin/env bash
#===============================================================================
# config.sh - Configuration management: defaults, CLI parsing, JSON loading
#===============================================================================

[[ -n "${_CL_CONFIG_LOADED:-}" ]] && return 0
_CL_CONFIG_LOADED=1

#-------------------------------------------------------------------------------
# Version
#-------------------------------------------------------------------------------
CL_VERSION="2.0.0"

#-------------------------------------------------------------------------------
# Directory configuration
#-------------------------------------------------------------------------------
CL_ROOT_DIR="${CL_ROOT_DIR:-$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)}"
CL_LIB_DIR="${CL_ROOT_DIR}/lib"
CL_ENGINES_DIR="${CL_ROOT_DIR}/engines"
CL_CONFIGS_DIR="${CL_ROOT_DIR}/configs"
RUNS_DIR="${CL_RUNS_DIR:-${CL_ROOT_DIR}/runs}"

#-------------------------------------------------------------------------------
# Engine configuration
#-------------------------------------------------------------------------------
ENGINE="opencode"                       # Default engine: opencode|claude|<custom>
ENGINE_ADAPTER=""                       # Resolved adapter file path (runtime)

#-------------------------------------------------------------------------------
# Loop configuration
#-------------------------------------------------------------------------------
REVIEW_INTERVAL=3                       # Trigger review every N iterations
WAIT_SECONDS=60                         # Wait time between iterations (seconds)
MAX_RETRIES=3                           # Retry count on failure
RETRY_DELAY=5                           # Delay between retries (seconds)
CONTINUOUS_MODE=false                   # No-pause continuous mode

#-------------------------------------------------------------------------------
# Runtime flags (overridable via CLI)
#-------------------------------------------------------------------------------
AUTO_RUN=false                          # Auto mode (no user input)
AUTO_ROUNDS=0                           # Auto rounds (0 = unlimited)
SHOW_PROGRESS=true                      # Show progress bar
CONFIG_FILE=""                          # Config file path
RESUME_FROM=""                          # Resume from run ID
SKIP_SPEC=false                         # Skip SPEC phase
SKIP_ARCH=false                         # Skip architecture phase
DASHBOARD_ENABLED=false                 # Launch web dashboard
DASHBOARD_PORT=8765                     # Dashboard port
TEST_CONNECTION=false                   # Just test model connection and exit

#-------------------------------------------------------------------------------
# Model configuration
#-------------------------------------------------------------------------------
# 默认使用 NVIDIA kimi-k2.5（如有 NVIDIA_API_KEY），否则用免费模型
# 可用 NVIDIA 模型：nvidia/moonshotai/kimi-k2.5 | nvidia/meta/llama-3.3-70b-instruct
#                   nvidia/deepseek-ai/deepseek-v3.1 | nvidia/minimaxai/minimax-m2.1
#                   nvidia/z-ai/glm5 | nvidia/qwen/qwen2.5-coder-32b-instruct
# 免费模型（无需 Key）：opencode/minimax-m2.5-free
ITERATION_MODEL="nvidia/moonshotai/kimi-k2.5"
REVIEW_MODEL="nvidia/moonshotai/kimi-k2.5"
ITERATION_MODEL_BACKUP="nvidia/meta/llama-3.3-70b-instruct"
REVIEW_MODEL_BACKUP="nvidia/deepseek-ai/deepseek-v3.1"

# Claude engine specific models
CLAUDE_MODEL="sonnet"                   # Default claude model
CLAUDE_MAX_TURNS=50                     # Max turns per claude invocation

#-------------------------------------------------------------------------------
# Timeout and stall detection
#-------------------------------------------------------------------------------
TIMEOUT_SECONDS="${TIMEOUT_SECONDS:-1200}"
MAX_STALL_RETRIES="${MAX_STALL_RETRIES:-3}"
STALL_CHECK_INTERVAL="${STALL_CHECK_INTERVAL:-15}"
STALL_IDLE_SECONDS="${STALL_IDLE_SECONDS:-600}"    # 10分钟无活动才算 stall（NVIDIA 模型响应慢）
STALL_MIN_RUNTIME="${STALL_MIN_RUNTIME:-120}"      # 至少运行 2 分钟才检测 stall
DUMP_TAIL_LINES="${DUMP_TAIL_LINES:-200}"
DUMP_INCLUDE_TASK_MESSAGE="${DUMP_INCLUDE_TASK_MESSAGE:-true}"

#-------------------------------------------------------------------------------
# Context control
#-------------------------------------------------------------------------------
CONTEXT_SPEC_LINES=80
CONTEXT_ARCH_LINES=120
CONTEXT_ITER_LINES=120
CONTEXT_REVIEW_LINES=80
FULL_CONTEXT_INTERVAL=6

#-------------------------------------------------------------------------------
# Continuous mode: dead loop detection
#-------------------------------------------------------------------------------
SIMILARITY_THRESHOLD=80                 # Trigger strategy change if >80% similar
MAX_CONSECUTIVE_FAILURES=3              # Switch engine/model after N consecutive fails

#-------------------------------------------------------------------------------
# Colors
#-------------------------------------------------------------------------------
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
CYAN='\033[0;36m'
MAGENTA='\033[0;35m'
BOLD='\033[1m'
DIM='\033[2m'
NC='\033[0m'

#-------------------------------------------------------------------------------
# Runtime variables (populated at runtime)
#-------------------------------------------------------------------------------
RUN_ID=""
RUN_DIR=""
WORKDIR=""
REQ=""
MODEL=""
CURRENT_ITER=0
ITER_START_TIME=""
TOTAL_TIME=0
SUCCESS_COUNT=0
FAIL_COUNT=0
CONSECUTIVE_FAILS=0
RESUMED_MODE=false
LAST_OUTPUT_FILE=""
FEEDBACK_QUEUE=""                       # File path for pending feedback
DASHBOARD_PID=""                        # Dashboard server PID
IMPORT_SPEC_FILE=""                     # Import spec from file (--import-spec)

#-------------------------------------------------------------------------------
# CLI argument parsing
#-------------------------------------------------------------------------------
parse_arguments() {
    while [[ $# -gt 0 ]]; do
        case $1 in
            -w|--workdir)       WORKDIR="$2"; shift 2 ;;
            -r|--req)           REQ="$2"; shift 2 ;;
            -e|--engine)        ENGINE="$2"; shift 2 ;;
            -m|--model)         MODEL="$2"; ITERATION_MODEL="$2"; shift 2 ;;
            --iteration-model)  ITERATION_MODEL="$2"; shift 2 ;;
            --review-model)     REVIEW_MODEL="$2"; shift 2 ;;
            --claude-model)     CLAUDE_MODEL="$2"; shift 2 ;;
            --claude-max-turns) CLAUDE_MAX_TURNS="$2"; shift 2 ;;
            -a|--auto)          AUTO_RUN=true; shift ;;
            -n|--rounds)        AUTO_ROUNDS="$2"; shift 2 ;;
            -s|--skip-spec)     SKIP_SPEC=true; shift ;;
            --skip-arch)        SKIP_ARCH=true; shift ;;
            --continuous)       CONTINUOUS_MODE=true; AUTO_RUN=true; shift ;;
            --dashboard)        DASHBOARD_ENABLED=true; shift ;;
            --dashboard-port)   DASHBOARD_PORT="$2"; shift 2 ;;
            --test-connection)  TEST_CONNECTION=true; shift ;;
            -c|--config)        CONFIG_FILE="$2"; shift 2 ;;
            -R|--resume)        RESUME_FROM="$2"; shift 2 ;;
            --resume-latest)    RESUME_FROM="__LATEST__"; shift ;;
            -t|--wait)          WAIT_SECONDS="$2"; shift 2 ;;
            --no-progress)      SHOW_PROGRESS=false; shift ;;
            --timeout)          TIMEOUT_SECONDS="$2"; shift 2 ;;
            --similarity-threshold) SIMILARITY_THRESHOLD="$2"; shift 2 ;;
            --import-spec)      IMPORT_SPEC_FILE="$2"; SKIP_SPEC=true; shift 2 ;;
            -h|--help)          print_usage; exit 0 ;;
            -V|--version)       echo "code-loop v${CL_VERSION}"; exit 0 ;;
            *)
                echo "Unknown option: $1" >&2
                print_usage >&2
                exit 1
                ;;
        esac
    done
}

#-------------------------------------------------------------------------------
# JSON config loading
#-------------------------------------------------------------------------------
load_config_file() {
    local config_file="$1"

    if [[ ! -f "$config_file" ]]; then
        echo "Config file not found: $config_file" >&2
        exit 1
    fi

    if ! command -v jq &>/dev/null; then
        echo "jq is required to parse JSON config files" >&2
        return 1
    fi

    # Only load values not already set via CLI
    [[ -z "$WORKDIR" ]] && WORKDIR=$(jq -r '.workdir // empty' "$config_file")
    [[ -z "$REQ" ]] && REQ=$(jq -r '.req // empty' "$config_file")
    [[ "$ENGINE" == "opencode" ]] && {
        local cfg_engine
        cfg_engine=$(jq -r '.engine // empty' "$config_file")
        [[ -n "$cfg_engine" ]] && ENGINE="$cfg_engine"
    }
    [[ "$AUTO_RUN" == false ]] && AUTO_RUN=$(jq -r '.auto // false' "$config_file")
    [[ "$AUTO_ROUNDS" == "0" ]] && AUTO_ROUNDS=$(jq -r '.rounds // 0' "$config_file")
    [[ "$WAIT_SECONDS" == "60" ]] && WAIT_SECONDS=$(jq -r '.wait_seconds // 60' "$config_file")
    [[ "$SKIP_ARCH" == false ]] && SKIP_ARCH=$(jq -r '.skip_arch // false' "$config_file")
    [[ "$SKIP_SPEC" == false ]] && SKIP_SPEC=$(jq -r '.skip_spec // false' "$config_file")
    [[ "$CONTINUOUS_MODE" == false ]] && CONTINUOUS_MODE=$(jq -r '.continuous // false' "$config_file")
    [[ "$DASHBOARD_ENABLED" == false ]] && DASHBOARD_ENABLED=$(jq -r '.dashboard // false' "$config_file")

    local v
    v=$(jq -r '.iteration_model // empty' "$config_file"); [[ -n "$v" ]] && ITERATION_MODEL="$v"
    v=$(jq -r '.review_model // empty' "$config_file"); [[ -n "$v" ]] && REVIEW_MODEL="$v"
    v=$(jq -r '.claude_model // empty' "$config_file"); [[ -n "$v" ]] && CLAUDE_MODEL="$v"
    v=$(jq -r '.timeout_seconds // empty' "$config_file"); [[ -n "$v" ]] && TIMEOUT_SECONDS="$v"
    v=$(jq -r '.dashboard_port // empty' "$config_file"); [[ -n "$v" ]] && DASHBOARD_PORT="$v"

    return 0
}

#-------------------------------------------------------------------------------
# Save config to run directory
#-------------------------------------------------------------------------------
save_config_file() {
    local config_file="${RUN_DIR}/config.json"

    cat > "$config_file" <<EOJSON
{
  "version": "${CL_VERSION}",
  "workdir": "${WORKDIR}",
  "req_file": "req.txt",
  "engine": "${ENGINE}",
  "iteration_model": "${ITERATION_MODEL}",
  "review_model": "${REVIEW_MODEL}",
  "claude_model": "${CLAUDE_MODEL}",
  "auto": ${AUTO_RUN},
  "rounds": ${AUTO_ROUNDS},
  "wait_seconds": ${WAIT_SECONDS},
  "review_interval": ${REVIEW_INTERVAL},
  "continuous": ${CONTINUOUS_MODE},
  "dashboard": ${DASHBOARD_ENABLED},
  "dashboard_port": ${DASHBOARD_PORT},
  "skip_arch": ${SKIP_ARCH},
  "skip_spec": ${SKIP_SPEC},
  "timeout_seconds": ${TIMEOUT_SECONDS},
  "created_at": "$(date -Iseconds)",
  "run_id": "${RUN_ID}"
}
EOJSON
}

#-------------------------------------------------------------------------------
# Usage / help
#-------------------------------------------------------------------------------
print_usage() {
    cat <<EOF
code-loop v${CL_VERSION} - Multi-Engine Continuous Optimization System

USAGE:
    code-loop [OPTIONS]

ENGINES:
    opencode    Use opencode CLI (default)
    claude      Use Claude Code CLI (claude -p)
    <custom>    Load custom adapter from engines/<name>.sh

OPTIONS:
    -w, --workdir PATH          Working directory (required)
    -r, --req TEXT|FILE         Requirements (text or file path, required)
    -e, --engine ENGINE         Engine: opencode|claude|<custom> (default: opencode)
    -m, --model MODEL           Set iteration model
    --iteration-model MODEL     Set iteration model
    --review-model MODEL        Set review model
    --claude-model MODEL        Claude model: opus|sonnet|haiku (default: sonnet)
    --claude-max-turns N        Max turns per claude call (default: 50)
    -a, --auto                  Auto mode (no user prompts)
    -n, --rounds N              Run N iterations then stop (0 = unlimited)
    --continuous                No-pause continuous mode (implies --auto)
    --dashboard                 Launch web dashboard on port 8765
    --dashboard-port PORT       Dashboard port (default: 8765)
    --test-connection           Test engine/model connection and exit
    -s, --skip-spec             Skip SPEC gating phase
    --skip-arch                 Skip architecture analysis phase
    -c, --config FILE           Load settings from JSON config
    -R, --resume ID             Resume from run ID
    --resume-latest             Resume most recent run
    -t, --wait SECONDS          Wait time between iterations (default: 60)
    --timeout SECONDS           Command timeout (default: 1200)
    --no-progress               Disable progress bar
    -V, --version               Show version
    -h, --help                  Show this help

EXAMPLES:
    # Test engine connection
    code-loop -e claude --test-connection
    code-loop -e opencode -m nvidia/moonshotai/kimi-k2.5 --test-connection

    # Run with Claude engine, continuous mode, web dashboard
    code-loop -w ./myproject -r "optimize code" -e claude --continuous --dashboard

    # Run with opencode, 10 rounds
    code-loop -w ./myproject -r requirements.txt -e opencode -a -n 10

    # Use config file
    code-loop -c configs/example.json

    # Resume latest run
    code-loop --resume-latest

CONFIG FILE FORMAT (JSON):
    {
      "workdir": "/path/to/project",
      "req": "optimization goals",
      "engine": "claude",
      "iteration_model": "sonnet",
      "review_model": "opus",
      "auto": true,
      "rounds": 10,
      "continuous": true,
      "dashboard": true
    }
EOF
}

#!/usr/bin/env bash
#===============================================================================
# context.sh - Context building: compact/full context bundles, state snapshots
#===============================================================================

[[ -n "${_CL_CONTEXT_LOADED:-}" ]] && return 0
_CL_CONTEXT_LOADED=1

#-------------------------------------------------------------------------------
# Append truncated file head to output
#-------------------------------------------------------------------------------
append_file_head() {
    local output_file="$1" title="$2" source_file="$3" max_lines="$4"

    if [[ -f "$source_file" ]]; then
        {
            echo ""
            echo "## ${title}"
            sed -n "1,${max_lines}p" "$source_file"
        } >> "$output_file"
    fi
}

#-------------------------------------------------------------------------------
# Build compact context bundle for an iteration
#-------------------------------------------------------------------------------
build_iteration_context_bundle() {
    local iter_num="$1"
    local latest_review="$2"
    local context_file="${RUN_DIR}/context_${iter_num}.md"
    local prev_iter_file=""

    if [[ $CURRENT_ITER -gt 1 ]]; then
        local prev_iter_num
        prev_iter_num=$(printf "%03d" $((CURRENT_ITER - 1)))
        prev_iter_file="${RUN_DIR}/iter_${prev_iter_num}.md"
    fi

    cat > "$context_file" <<EOF
# Compact Context (Iteration ${CURRENT_ITER})

## Project Path
${WORKDIR}

## Engine
${ENGINE}

## Original Goal
$(sed -n '1,40p' "${RUN_DIR}/req.txt" 2>/dev/null)
EOF

    append_file_head "$context_file" "SPEC (truncated)" "${RUN_DIR}/spec.md" "$CONTEXT_SPEC_LINES"
    append_file_head "$context_file" "Architecture (truncated)" "${RUN_DIR}/architecture.md" "$CONTEXT_ARCH_LINES"
    append_file_head "$context_file" "Previous Iteration Summary (truncated)" "$prev_iter_file" "$CONTEXT_ITER_LINES"
    append_file_head "$context_file" "Latest Review (truncated)" "$latest_review" "$CONTEXT_REVIEW_LINES"
    append_file_head "$context_file" "Project State Snapshot" "${RUN_DIR}/project_state.md" 120

    echo "$context_file"
}

#-------------------------------------------------------------------------------
# Update project state snapshot
#-------------------------------------------------------------------------------
update_project_state() {
    local iter_file="$1"
    local latest_review="$2"
    local state_file="${RUN_DIR}/project_state.md"
    local review_excerpt="None"

    if [[ -n "$latest_review" && -f "$latest_review" ]]; then
        review_excerpt=$(sed -n '1,100p' "$latest_review" 2>/dev/null | strip_ansi)
    fi

    cat > "$state_file" <<EOF
# Project State Snapshot
Updated: $(date '+%Y-%m-%d %H:%M:%S')
Engine: ${ENGINE}
Iteration: ${CURRENT_ITER}
Success: ${SUCCESS_COUNT} | Fail: ${FAIL_COUNT}

## Latest Iteration Summary (truncated)
$(sed -n '1,120p' "$iter_file" 2>/dev/null | strip_ansi)

## Latest Review Summary (truncated)
${review_excerpt}
EOF
}

#-------------------------------------------------------------------------------
# Compute workdir file change similarity between two iterations
# Compares md5 checksums of files in WORKDIR before/after
# Returns percentage 0-100 (100 = identical, no changes made)
#-------------------------------------------------------------------------------
compute_similarity() {
    local file1="$1" file2="$2"
    # file1/file2 are raw CLI output files; we try workdir snapshot first

    # Try to compare workdir checksums stored per iteration
    local iter1_snap iter2_snap
    # Derive iteration numbers from file names (iter_001_raw.txt → 1)
    local n1 n2
    n1=$(basename "$file1" _raw.txt | sed 's/iter_//' | sed 's/^0*//')
    n2=$(basename "$file2" _raw.txt | sed 's/iter_//' | sed 's/^0*//')

    if [[ -n "$n1" && -n "$n2" && -d "${WORKDIR:-}" ]]; then
        local snap1="${RUN_DIR}/workdir_snap_$(printf '%03d' "$n1").txt"
        local snap2="${RUN_DIR}/workdir_snap_$(printf '%03d' "$n2").txt"
        # Snapshots created by save_workdir_snapshot after each iteration
        if [[ -f "$snap1" && -f "$snap2" ]]; then
            local common union
            common=$(comm -12 <(sort "$snap1") <(sort "$snap2") | wc -l)
            union=$(sort -u "$snap1" "$snap2" | wc -l)
            if [[ $union -eq 0 ]]; then
                echo 0
            else
                echo $((common * 100 / union))
            fi
            return
        fi
    fi

    # Fallback: compare CLI output files, but strip ANSI and common boilerplate
    if [[ ! -f "$file1" || ! -f "$file2" ]]; then
        echo 0
        return
    fi

    # Strip ANSI codes, blank lines, and timestamps before comparing
    local clean1 clean2
    clean1=$(sed 's/\x1b\[[0-9;]*[mGKHF]//g; /^[[:space:]]*$/d; /^[0-9]\{4\}-[0-9]/d' "$file1" | sort -u)
    clean2=$(sed 's/\x1b\[[0-9;]*[mGKHF]//g; /^[[:space:]]*$/d; /^[0-9]\{4\}-[0-9]/d' "$file2" | sort -u)

    local common union
    common=$(comm -12 <(echo "$clean1") <(echo "$clean2") | wc -l)
    union=$(sort -u <(echo "$clean1") <(echo "$clean2") | wc -l)

    if [[ $union -eq 0 ]]; then
        echo 0
    else
        echo $((common * 100 / union))
    fi
}

#-------------------------------------------------------------------------------
# Save workdir file checksums snapshot for deadloop detection
#-------------------------------------------------------------------------------
save_workdir_snapshot() {
    local iter_num="$1"
    local snap_file="${RUN_DIR}/workdir_snap_${iter_num}.txt"
    if [[ -d "${WORKDIR:-}" ]]; then
        find "$WORKDIR" -type f \
            -not -path '*/\.*' \
            -not -path '*/node_modules/*' \
            -not -path '*/__pycache__/*' \
            -not -path '*/venv/*' \
            -not -path '*/target/*' \
            2>/dev/null \
            -exec md5sum {} \; 2>/dev/null | sort > "$snap_file"
    fi
}

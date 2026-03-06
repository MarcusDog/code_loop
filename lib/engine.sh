#!/usr/bin/env bash
#===============================================================================
# engine.sh - Engine adapter management: load, switch, validate
#===============================================================================

[[ -n "${_CL_ENGINE_LOADED:-}" ]] && return 0
_CL_ENGINE_LOADED=1

#-------------------------------------------------------------------------------
# Load engine adapter
#   Sets ENGINE_ADAPTER and sources the adapter file
#-------------------------------------------------------------------------------
engine_load() {
    local name="${1:-$ENGINE}"
    local adapter_file="${CL_ENGINES_DIR}/${name}.sh"

    if [[ ! -f "$adapter_file" ]]; then
        print_error "Engine adapter not found: ${adapter_file}"
        print_info "Available engines:"
        for f in "${CL_ENGINES_DIR}"/*.sh; do
            [[ -f "$f" ]] && echo "  - $(basename "$f" .sh)"
        done
        return 1
    fi

    # shellcheck source=/dev/null
    source "$adapter_file"
    ENGINE_ADAPTER="$adapter_file"
    ENGINE="$name"

    print_info "Loaded engine: $(engine_name)"
    return 0
}

#-------------------------------------------------------------------------------
# Check engine prerequisites
#-------------------------------------------------------------------------------
engine_validate() {
    if ! type -t engine_name &>/dev/null; then
        print_error "Engine adapter missing required function: engine_name"
        return 1
    fi
    if ! type -t engine_check &>/dev/null; then
        print_error "Engine adapter missing required function: engine_check"
        return 1
    fi
    if ! type -t engine_run &>/dev/null; then
        print_error "Engine adapter missing required function: engine_run"
        return 1
    fi

    if ! engine_check; then
        print_error "Engine '$(engine_name)' CLI is not installed or not in PATH"
        return 1
    fi

    print_success "Engine '$(engine_name)' is available"
    return 0
}

#-------------------------------------------------------------------------------
# List available engines
#-------------------------------------------------------------------------------
engine_list() {
    echo "Available engines:"
    for f in "${CL_ENGINES_DIR}"/*.sh; do
        [[ -f "$f" ]] || continue
        local name
        name=$(basename "$f" .sh)
        [[ "$name" == "template" ]] && continue
        local marker=""
        [[ "$name" == "$ENGINE" ]] && marker=" (active)"
        echo "  - ${name}${marker}"
    done
}

#-------------------------------------------------------------------------------
# Switch engine at runtime
#-------------------------------------------------------------------------------
engine_switch() {
    local new_engine="$1"
    local old_engine="$ENGINE"

    print_info "Switching engine: ${old_engine} -> ${new_engine}"
    if engine_load "$new_engine" && engine_validate; then
        log_event "ENGINE_SWITCH" "Switched from ${old_engine} to ${new_engine}"
        print_success "Engine switched to: $(engine_name)"
        return 0
    else
        print_error "Failed to switch to engine: ${new_engine}"
        # Try to restore old engine
        engine_load "$old_engine" 2>/dev/null
        return 1
    fi
}

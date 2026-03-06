#!/usr/bin/env bash
#===============================================================================
# engines/template.sh - Custom engine adapter template
#
# Copy this file and implement all functions to add a new engine.
# Place the new file in engines/<name>.sh and use: code-loop -e <name>
#
# Required functions:
#   engine_name()        - Return human-readable engine name
#   engine_check()       - Return 0 if CLI tool is installed
#   engine_test_model()  - Return 0 if model connection works
#   engine_run()         - Execute a task and write output to file
#
# Optional functions:
#   engine_list_models() - Print available models
#===============================================================================

engine_name() {
    echo "my-custom-engine"
}

engine_check() {
    # Check if your CLI tool is available
    # Example: command -v my-cli &>/dev/null
    return 1
}

engine_test_model() {
    local model="$1"
    # Test if model can respond
    # Example: timeout 15 my-cli test --model "$model" &>/dev/null
    return 1
}

engine_run() {
    local model="$1"
    local output_file="$2"
    local task_message="$3"
    shift 3
    local args=("$@")

    # Process file arguments (-f <path>) from args array
    # Build your command and write output to $output_file
    #
    # Example:
    #   my-cli run --model "$model" "$task_message" > "$output_file" 2>&1

    echo "ERROR: template engine not implemented" > "$output_file"
    return 1
}

engine_list_models() {
    echo "No models configured for template engine"
    echo "Please implement this function in your custom adapter"
}

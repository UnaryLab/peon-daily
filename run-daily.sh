#!/bin/bash

cd "$(dirname "${BASH_SOURCE[0]}")" || exit 1
claude_bin="$(command -v claude || printf '%s\n' "$HOME/.local/bin/claude")"

report="reports/$(date +%F).md"
if [[ -f "$report" ]]; then
    exit 0
fi

{
    printf '\n=== %s ===\n' "$(date '+%Y-%m-%d %H:%M:%S %Z')"
    "$claude_bin" -p "$(cat prompt.md)" \
        --allowedTools "WebSearch,WebFetch,Edit(reports/**)"
} >> logs/run.log 2>&1
exit $?

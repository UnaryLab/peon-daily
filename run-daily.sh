#!/bin/bash

cd "$(dirname "${BASH_SOURCE[0]}")" || exit 1
claude_bin="$(command -v claude || printf '%s\n' "$HOME/.local/bin/claude")"

report="reports/$(date +%F).md"
if [[ -f "$report" ]]; then
    exit 0
fi

# Billing: api_key (gitignored; line 1 API key, line 2 workspace ID) switches claude to API billing.
# If the key fails a preflight call, or the file is missing, the run uses the subscription login.
auth=subscription
if [[ -r api_key ]]; then
    export ANTHROPIC_API_KEY="$(sed -n 1p api_key)"
    export ANTHROPIC_CUSTOM_HEADERS="anthropic-workspace-id: $(sed -n 2p api_key)"
    if "$claude_bin" -p "reply with exactly: ok" >/dev/null 2>&1; then
        auth=api
    else
        unset ANTHROPIC_API_KEY ANTHROPIC_CUSTOM_HEADERS
    fi
fi

{
    printf '\n=== %s (auth: %s) ===\n' "$(date '+%Y-%m-%d %H:%M:%S %Z')" "$auth"
    "$claude_bin" -p "$(cat prompt.md)" \
        --allowedTools "WebSearch,WebFetch,Edit(reports/**)"
} >> logs/run.log 2>&1
exit $?

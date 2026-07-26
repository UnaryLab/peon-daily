#!/bin/bash
set -euo pipefail

repo_root="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
label="com.diwu.peon-daily"
install_service=false
force=false
bin_dir=""

usage() {
    cat <<'EOF'
Usage: ./install.sh [--service] [--force] [BIN_DIR]

Install peon-daily into BIN_DIR (default: $HOME/.local/bin).

Options:
  --service  Install and load the daily LaunchAgent
  --force    Replace an existing LaunchAgent plist
  -h, --help Show this help
EOF
}

while (($# > 0)); do
    case "$1" in
        --service)
            install_service=true
            ;;
        --force)
            force=true
            ;;
        -h | --help)
            usage
            exit 0
            ;;
        -*)
            printf 'ERROR: unknown option: %s\n' "$1" >&2
            usage >&2
            exit 2
            ;;
        *)
            if [[ -n "$bin_dir" ]]; then
                printf 'ERROR: unexpected argument: %s\n' "$1" >&2
                usage >&2
                exit 2
            fi
            bin_dir="$1"
            ;;
    esac
    shift
done

if [[ -z "$bin_dir" ]]; then
    bin_dir="$HOME/.local/bin"
fi

if [[ "$(uname -s)" != "Darwin" ]]; then
    printf 'ERROR: automatic service installation requires macOS launchd.\n' >&2
    printf 'Run manually: %s/run-daily.sh\n' "$repo_root" >&2
    printf 'Or schedule that command for 08:00 with your system service manager.\n' >&2
    exit 1
fi

if ! command -v claude >/dev/null 2>&1 && [[ ! -x "$HOME/.local/bin/claude" ]]; then
    printf 'ERROR: claude CLI not found. Install Claude Code, then rerun ./install.sh.\n' >&2
    exit 1
fi

mkdir -p "$bin_dir"
bin_dir="$(cd "$bin_dir" && pwd)"
command_path="$bin_dir/peon-daily"
ln -sfn "$repo_root/peon-daily" "$command_path"
printf 'Installed command: %s -> %s/peon-daily\n' "$command_path" "$repo_root"

case ":$PATH:" in
    *":$bin_dir:"*) ;;
    *) printf 'WARNING: %s is not on PATH.\n' "$bin_dir" >&2 ;;
esac

if [[ "$install_service" == true ]]; then
    launch_agents="$HOME/Library/LaunchAgents"
    plist_path="$launch_agents/$label.plist"

    if [[ -e "$plist_path" ]] && ! grep -Fq "$repo_root" "$plist_path"; then
        if [[ "$force" != true ]]; then
            printf 'ERROR: %s belongs to another checkout. Use --force to replace it.\n' "$plist_path" >&2
            exit 1
        fi
    fi

    mkdir -p "$launch_agents" "$repo_root/logs"
    plist="$(<"$repo_root/$label.plist.template")"
    plist="${plist//__REPO__/$repo_root}"
    plist="${plist//__HOME__/$HOME}"
    printf '%s\n' "$plist" > "$plist_path"

    launchctl bootout "gui/$UID/$label" >/dev/null 2>&1 || true
    launchctl bootstrap "gui/$UID" "$plist_path"
    printf 'Installed service: %s (daily at 08:00)\n' "$label"
fi

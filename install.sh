#!/bin/bash
set -euo pipefail

repo_root="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
label="com.unarylab.peon-daily"
unit="peon-daily"
install_service=false
force=false
bin_dir=""

usage() {
    cat <<'EOF'
Usage: ./install.sh [--service] [--force] [BIN_DIR]

Install peon-daily into BIN_DIR (default: $HOME/.local/bin).

Options:
  --service  Install and load the daily service (launchd on macOS, systemd user timer on Linux)
  --force    Replace an existing service that belongs to another checkout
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

if [[ "$install_service" == true ]] && [[ "$(uname -s)" == "Darwin" ]]; then
    launch_agents="$HOME/Library/LaunchAgents"
    plist_path="$launch_agents/$label.plist"

    plist_program="        <string>$repo_root/run-daily.sh</string>"

    if [[ -e "$plist_path" || -L "$plist_path" ]] && ! grep -Fqx "$plist_program" "$plist_path"; then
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
elif [[ "$install_service" == true ]]; then
    if ! command -v systemctl >/dev/null 2>&1; then
        printf 'ERROR: systemctl not found. Add a cron entry instead: 0 8 * * * %s/run-daily.sh\n' "$repo_root" >&2
        exit 1
    fi

    if [[ "$repo_root" == *[[:space:]]* || "$repo_root" == *%* ]]; then
        printf 'ERROR: systemd units cannot use this repo path: %s (no spaces or %% allowed). Move the repo and rerun.\n' "$repo_root" >&2
        exit 1
    fi

    unit_dir="${XDG_CONFIG_HOME:-$HOME/.config}/systemd/user"
    service_path="$unit_dir/$unit.service"
    timer_path="$unit_dir/$unit.timer"
    exec_start="ExecStart=$repo_root/run-daily.sh"

    if [[ -e "$service_path" || -L "$service_path" ]] && ! grep -Fqx "$exec_start" "$service_path"; then
        if [[ "$force" != true ]]; then
            printf 'ERROR: %s belongs to another checkout. Use --force to replace it.\n' "$service_path" >&2
            exit 1
        fi
    fi

    mkdir -p "$unit_dir" "$repo_root/logs"
    cat > "$service_path" <<EOF
[Unit]
Description=Peon Daily report

[Service]
Type=oneshot
Environment=PATH=%h/.local/bin:/usr/local/bin:/usr/bin:/bin:/usr/sbin:/sbin
$exec_start
EOF
    cat > "$timer_path" <<EOF
[Unit]
Description=Peon Daily report at 08:00

[Timer]
OnCalendar=*-*-* 08:00:00
Persistent=true

[Install]
WantedBy=timers.target
EOF

    systemctl --user daemon-reload
    systemctl --user enable --now "$unit.timer"
    printf 'Installed service: %s.timer (daily at 08:00)\n' "$unit"
fi

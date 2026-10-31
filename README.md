# Peon Daily

Peon Daily searches the last 24 hours of AI developments and writes a concise daily briefing.
Reports are saved locally by date for quick review.

## Requirements

- macOS or Linux
- Claude Code CLI
- On Linux, the service needs `systemctl --user` (a user D-Bus session); run `loginctl enable-linger $USER` for the timer to run while you are logged out

## Installation

Install the `peon-daily` command:

```sh
./install.sh
```

Optionally install and load the service for a daily run at 08:00:

```sh
./install.sh --service
```

The service is a launchd LaunchAgent on macOS and a systemd user timer on Linux.

## Quick start

```sh
peon-daily run
peon-daily status
peon-daily logs
```

Reports are written to `reports/YYYY-MM-DD.md`.

## API billing (optional)

Create `api_key` in the repo root (gitignored): line 1 the Anthropic API key, line 2 the workspace ID (`wrkspc_...`, needed for organization-scoped keys). Each run then bills the API instead of the Claude subscription. If the file is missing or the key fails a preflight call, the run falls back to the subscription login; the log header shows which was used.

## Uninstall

```sh
peon-daily uninstall
```

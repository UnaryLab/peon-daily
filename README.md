# Peon Daily

Peon Daily searches the last 24-48 hours of AI developments and writes a concise daily briefing.
Reports are saved locally by date for quick review.

## Requirements

- macOS
- Claude Code CLI

## Installation

Install the `peon-daily` command:

```sh
./install.sh
```

Optionally install and load the LaunchAgent for a daily run at 08:00:

```sh
./install.sh --service
```

## Quick start

```sh
peon-daily run
peon-daily status
peon-daily logs
```

Reports are written to `reports/YYYY-MM-DD.md`.

## Uninstall

```sh
peon-daily uninstall
```

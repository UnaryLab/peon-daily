# Peon Daily

Daily AI-news briefing via headless Claude Code. `peon-daily` (CLI) -> `run-daily.sh` -> `claude -p prompt.md`, reports land in `reports/YYYY-MM-DD.md`, logs in `logs/run.log`.

## Cross-platform requirement

Every feature must work on both macOS and Linux.

- Scheduling: launchd (LaunchAgent plist) on macOS, systemd user timer or cron on Linux. Any code that touches the service (install, uninstall, status) must branch on `uname -s` and handle both; never assume `launchctl` exists.
- Shell scripts: bash, POSIX-friendly. Avoid macOS-only tools and flags (e.g. BSD vs GNU `date`/`sed`/`stat` differences); test that constructs work with both BSD and GNU userlands.
- Paths: no hardcoded `~/Library/...` outside macOS-only branches; Linux equivalents go under `~/.config/systemd/user/` or crontab.
- New features start cross-platform; do not add a macOS-only code path without a matching Linux path.

Known macOS-only spots to keep in mind when editing (each needs a Linux branch if touched): `install.sh` (`--service`, and it currently exits on non-Darwin), `peon-daily` (`status`, `uninstall` use `launchctl`), `com.unarylab.peon-daily.plist.template`.

## Conventions

- Reports and logs stay untracked local state; keep `reports/` and `logs/` out of feature logic assumptions beyond the existing layout.
- Docs (README) state current behavior only.

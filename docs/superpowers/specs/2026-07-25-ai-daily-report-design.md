# ai-daily-report - design spec (2026-07-25, approved)

Daily launchd job that runs headless Claude Code; Claude web-searches for new AI usage from the last 24-48 hours and writes `reports/YYYY-MM-DD.md` in this repo.

## Files

```
prompt.md                        # daily research prompt
run-daily.sh                     # runner script (executable)
com.diwu.ai-daily-report.plist   # launchd agent definition
reports/                         # output, one markdown file per day
logs/run.log                     # appended stdout/stderr of each run
```

## prompt.md

Instructs Claude to:

- Search the web for developments from the last 24-48 hours in eight categories:
  1. New applications & products
  2. Research breakthroughs
  3. Developer tooling & workflows
  4. Policy & adoption trends
  5. Open-source model/dataset releases
  6. AI failures & misuse
  7. Funding & startup activity
  8. AI in science
- Write the report to `reports/YYYY-MM-DD.md` (today's date, local time).
- Report format:
  - `# AI Daily Report - YYYY-MM-DD`
  - `## Top 3 highlights` first (the three most significant items of the day).
  - One `##` section per category that has items; skip empty categories.
  - 2-3 items per category. Each item: one-line summary, source link, one-line "why it matters".
- Plain language, expert audience, no filler.

## run-daily.sh

~15 lines of bash:

1. `cd` to the repo directory (absolute path).
2. Exit 0 if `reports/$(date +%F).md` already exists (idempotent; safe to re-run).
3. Run `claude -p "$(cat prompt.md)"` with tools restricted to web search, web fetch, and writing under `reports/` (via `--allowedTools`).
4. Append all stdout/stderr to `logs/run.log` with a timestamp header per run.
5. Exit with claude's exit code.

## com.diwu.ai-daily-report.plist

- LaunchAgent (installed to `~/Library/LaunchAgents/`, loaded with `launchctl`).
- `StartCalendarInterval` at 08:00 daily; launchd fires missed runs on wake.
- `ProgramArguments` runs `run-daily.sh` via absolute path.

## Error handling

Script exits nonzero and the failure is in `logs/run.log`. No retries, no notifications. A missing daily report means: check the log.

## Verification

1. Run `./run-daily.sh` manually; confirm `reports/<today>.md` exists with the highlights section and populated categories.
2. Run it again; confirm it exits immediately (idempotence).
3. Load the plist with `launchctl` and confirm the job is listed.

## Out of scope (add only on real need)

Report index page, retries, notifications, cross-day dedup, email delivery.

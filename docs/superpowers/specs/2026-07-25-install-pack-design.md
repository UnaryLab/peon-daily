# ai-daily-report install pack (code-pack Track B) - design

Makes the repo installable in one command. Also fixes the permission-rule bug found in the first dry run.

## Bug fix (do first)

`run-daily.sh`: `--allowedTools "WebSearch,WebFetch,Write(reports/**)"` is invalid; `Write(...)` rules are not matched by file permission checks. Replace with `--allowedTools "WebSearch,WebFetch,Edit(reports/**)"` (Edit rules cover all file-editing tools). Also make the script relocatable: `cd "$(dirname "${BASH_SOURCE[0]}")"` instead of the hardcoded repo path, and resolve claude as `command -v claude || $HOME/.local/bin/claude`.

## Files

```
install.sh                              # stages 1, 3, 5 only
ai-daily-report                         # tool CLI: run | status | logs | uninstall | --help
com.diwu.ai-daily-report.plist.template # replaces the concrete plist (delete it)
README.md                               # Requirements, Installation, Quick start
```

## install.sh

`set -euo pipefail`; resolve repo root from the script location. `-h`/`--help` prints usage; unknown option to stderr, exit 2.

1. **Preflight**: `uname -s` must be Darwin, else print the manual launchd-equivalent commands and exit. Hard dependency: claude CLI (`command -v claude` or `$HOME/.local/bin/claude`); missing is fatal with an install hint.
2. **Command on PATH**: symlink `ai-daily-report` into the bin dir (default `$HOME/.local/bin`, positional argument overrides). If the bin dir is not on PATH, print a warning naming it; never edit shell rc files.
3. **Service (opt-in)**: only with `--service`. Render the template (substitute `__REPO__` with the resolved repo path; `EnvironmentVariables` PATH includes `$HOME/.local/bin`; `StandardOutPath`/`StandardErrorPath` -> `<repo>/logs/run.log`) to `~/Library/LaunchAgents/com.diwu.ai-daily-report.plist`. If a plist already exists there that does not reference this repo, refuse unless `--force`. Load idempotently: `launchctl bootout gui/$UID/<label>` (ignore failure) then `launchctl bootstrap gui/$UID <plist>`.

## ai-daily-report CLI

Bash, resolves its repo via `BASH_SOURCE` (symlink-safe: `readlink` the source first).

- `run`: exec `run-daily.sh`.
- `status`: report whether the launchd job is loaded (`launchctl print gui/$UID/com.diwu.ai-daily-report`) and the date of the newest report.
- `logs`: `tail -50 logs/run.log`.
- `uninstall`: self-contained (works without install.sh). Removes the bin symlink only if it points into this repo; boots out and removes the LaunchAgent plist only if it references this repo; a stray file aborts with a message. Prints one line naming what is kept (repo, reports/, logs/). Already-uninstalled exits 0.
- no args / `-h` / `--help`: usage; unknown command exit 2.

## README.md

Sections in order: what it is (2 lines), Requirements (macOS, Claude Code CLI), Installation (`./install.sh`, then optionally `./install.sh --service` to schedule the 08:00 daily run), Quick start (`ai-daily-report run|status|logs`, reports land in `reports/YYYY-MM-DD.md`), Uninstall (`ai-daily-report uninstall`). Document only what the scripts do.

## Verification

1. `bash -n` and `shellcheck` on install.sh, ai-daily-report, run-daily.sh; paste raw output.
2. Live round trip WITHOUT `--service` (symlink only): `./install.sh`, `ai-daily-report status`, `ai-daily-report uninstall`, `./install.sh` again; paste raw output and the verdict line `INSTALL ROUND TRIP: PASS` or `: FAIL <reason>`.
3. `--service` is NOT exercised by the round trip; the user activates it themselves.
4. Rerun of the daily dry run happens after the bug fix (boss runs it).

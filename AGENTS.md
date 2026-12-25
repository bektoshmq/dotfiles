# Agent notes

## Known issues

`docs/known-issues.md` tracks local workarounds and the upstream bugs they wait on.

- Before starting work in this repo, read the `Last checked:` line of every issue in
  `docs/known-issues.md`.
- If an issue has no `Last checked:` line, or it is more than 7 days old, run the
  issue's `Check:` steps.
- Only update `Last checked:` after actually running the check and reading the
  result. Use ISO 8601 UTC (`YYYY-MM-DD HH:mm UTC`, e.g. `2026-12-25 14:34 UTC`);
  do not bump the timestamp just because the file was read or because a check
  could not run. If a check cannot run here (wrong OS, missing tool), leave the
  timestamp untouched and say why.
- If nothing changed, bump `Last checked:` and update `Last result:` if useful.
- If something changed (upstream issue closed, fix PR merged or released, plugin
  update shipped, repro no longer fails), record what changed, include the
  cleanup/removal step, and surface it clearly to the user.
- Issues checked within the last 7 days do not need rechecking unless the user
  asks or you are touching that issue or its workaround.

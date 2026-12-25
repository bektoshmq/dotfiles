# Known Issues

## Omarchy: workspaces shift up by one after the only monitor drops out

Date: 2026-12-20

Last checked: 2026-12-25 14:34 UTC

Last result: Both upstream issues and both fix PRs are still open.

Check:
- `gh issue view 16328 -R omacom/omarchy --json state`
- `gh issue view 22530 -R omacom/omarchy --json state`
- `gh pr view 19641 -R omacom/omarchy --json state,mergedAt`
- `gh pr view 16349 -R omacom/omarchy --json state,mergedAt`
- On Omarchy, run `~/.config/omarchy/hooks/post-update.d/upstream-fix-check --status`.

Symptoms:
- After the LG 5K (DP-3) wakes from sleep, every window ends up one workspace
  higher: windows that were on 1–6 are on 2–7.
- `~/.local/state/omarchy/monitors/workspaces` has a `1	FALLBACK` row.

Cause:
- The LG drops its DisplayPort link on wake, so for a moment there is no
  monitor and Hyprland stands in a virtual `FALLBACK` output.
- Omarchy's per-monitor workspaces (`default/hypr/monitor-workspaces.lua`)
  treat `FALLBACK` as a real monitor, give it block 1 and renumber 1–6 to 11–16.
- When the LG comes back, Hyprland has already started it on a new empty
  workspace 1. The restore can't reuse number 1, so each workspace takes the
  next number up.

Current workaround:
- [monitors.lua](../home/dot_config/hypr/monitors.lua) wraps
  `o.workspaces.reconcile` so it does nothing while `FALLBACK` is the only
  output. The same approach was reported to work in the upstream thread.
- If it happens anyway, put the windows back with
  `hyprctl dispatch 'hl.dsp.workspace.change_id({ workspace = "2", id = 1 })'`
  and so on, lowest number first.

Remove when:
- Either upstream fix ships: #19641 (no block for `FALLBACK`) or #16349
  (empty placeholder workspaces get out of the way on restore).
- The post-update hook
  [upstream-fix-check](../home/dot_config/omarchy/hooks/post-update.d/executable_upstream-fix-check)
  sends a notification after `omarchy update` once the installed
  `monitor-workspaces.lua` contains either fix. Run
  `~/.config/omarchy/hooks/post-update.d/upstream-fix-check --status` to check
  by hand.
- To remove: delete the guard block at the end of `monitors.lua` and the
  `"FALLBACK workspace shift"` entry in `upstream-fix-check`.

References:
- [omacom/omarchy#16328](https://github.com/omacom/omarchy/issues/16328)
  (main issue), [#22530](https://github.com/omacom/omarchy/issues/22530)
  (the single-monitor sleep/wake case)
- Fix PRs: [#19641](https://github.com/omacom/omarchy/pull/19641),
  [#16349](https://github.com/omacom/omarchy/pull/16349)

## OpenCode Vim plugin 0.2.1 ignores `vim_insert_cursor_style` until patched in cache

Date: 2026-12-25

Last checked: 2026-12-25 14:34 UTC

Last result: npm `latest` is still 0.2.1 and its tarball still lacks `vim_insert_cursor_style`; the cache patch is still needed.

Check:
- `opencode plugin check` and/or query the npm registry for `@leohenon/opencode-vim-plugin` latest.
- Do not stop at the version number: confirm the published tarball or the installed cached `dist/tui.js` actually contains `vim_insert_cursor_style` (0.2.1 documented it without shipping it).
- Check whether an update or reinstall has replaced `dist/tui.js` and removed the cache patch.

Symptoms:
- Setting `"vim_insert_cursor_style": "block"` in the plugin options in
  `~/.config/opencode/cli.json` has no effect. The prompt still uses a thin
  blinking line cursor in insert mode.
- The option is documented in the plugin's README, and
  `opencode plugin check` reports `@leohenon/opencode-vim-plugin 0.2.1 (current)`.

Cause:
- The cursor-style feature ([commit f232a01](https://github.com/leohenon/opencode-vim-plugin/commit/f232a01),
  "feat: allow configuring the insert mode cursor style (#23)") is on `main`,
  but the published npm tarball for `0.2.1` was built without it.
- The installed `dist/tui.js` hardcodes
  `editor.cursorStyle = { style: "line", blinking: true }` in
  `applyCursorStyle()` and has no handling for `vim_insert_cursor_style` or
  `vim_insert_cursor_blinking`.
- OpenCode loads the cached package under
  `%USERPROFILE%\.cache\opencode\npm\@leohenon\opencode-vim-plugin@latest\<timestamp>\node_modules\@leohenon\opencode-vim-plugin\dist\tui.js`,
  so the documented config option has nowhere to take effect.

Current workaround:
- Keep the plugin entry with the desired options in `~/.config/opencode/cli.json`:
  ```json
  "plugins": [
    {
      "package": "@leohenon/opencode-vim-plugin",
      "options": {
        "enabled": true,
        "vim_insert_cursor_style": "block"
      }
    }
  ]
  ```
- Backport the upstream cursor handling from commit f232a01 into the cached
  `dist/tui.js`:
  - add a `readCursorStyle` helper accepting `block`, `line`, or `underline`;
  - read `insert_cursor_style` / `vim_insert_cursor_style` and
    `insert_cursor_blinking` / `vim_insert_cursor_blinking` in `readOptions`,
    defaulting to `line` and `true`;
  - pass both values through `createPromptVim` into `applyCursorStyle`, using
    them instead of the hardcoded `{ style: "line", blinking: true }`.
- A backup of the unpatched file is kept next to it as `tui.js.orig`.
- Fully exit and reopen OpenCode (not just `/reload`) so the patched module is
  loaded.
- Add `"vim_insert_cursor_blinking": false` alongside the style if a steady
  block is wanted.

Remove when:
- Upstream publishes a release containing the cursor option. Then update or
  reinstall the plugin (which overwrites the cache patch), keep the config
  option, and delete this entry plus the `tui.js.orig` backup.
- Until then, any plugin update or reinstall wipes the patch and it must be
  reapplied against the new cache directory.
- The plugin is configured with a bare package name, so OpenCode does not
  auto-update it; only a manual `opencode plugin update` (or remove/add) will
  replace the patched file.

References:
- [Plugin README](https://github.com/leohenon/opencode-vim-plugin#options)
- [PR #23: allow configuring the insert mode cursor style](https://github.com/leohenon/opencode-vim-plugin/pull/23)
- [npm package @leohenon/opencode-vim-plugin](https://www.npmjs.com/package/@leohenon/opencode-vim-plugin)

# Known Issues

## OpenCode Desktop closes on Omarchy theme switch

Date: 2026-12-28

Last checked: 2026-12-28 11:07 UTC

Last result: Installed Omarchy 4.6.3-1 still runs `pkill -SIGUSR2 -x opencode`
and both OpenCode Desktop 2.6.7-2 processes still ignore SIGUSR2. Upstream
issues #8002 and #17374 remain open; fix PRs #14640 and #8004 are unmerged.
The local wrapper now makes new desktop launches ignore SIGUSR2.

Check:
- `gh issue view 8002 -R omacom/omarchy --json state` and
  `gh issue view 17374 -R omacom/omarchy --json state` show whether the
  reports are still open.
- `gh pr view 14640 -R omacom/omarchy --json state,mergedAt` (only signal
  OpenCode processes with a SIGUSR2 handler) and
  `gh pr view 8004 -R omacom/omarchy --json state,mergedAt` (stop the automatic
  OpenCode reload) show whether a fix shipped.
- `grep -q -- '--require-handler' "$(command -v omarchy-restart-opencode)"`
  succeeds once the installed helper filters by signal handler, and
  `! grep -q 'omarchy-restart-opencode' "$(command -v omarchy-theme-set)"`
  succeeds once the theme switch stops calling it.
- `command -v opencode-desktop` resolves to `~/.local/bin/opencode-desktop`;
  after launching the app, `/proc/<pid>/status` for both the desktop and its
  `serve --service` child shows `SigIgn` with bit `0x800` set.

Symptoms:
- Switching Omarchy themes silently closes the OpenCode Desktop window and its
  background `opencode serve --service` process, dropping any active session.
- `coredumpctl list` shows no crash, and `~/.local/share/opencode/log/opencode.log`
  has no `shutdown started` line for the dead run.

Cause:
- `omarchy-theme-set` runs `omarchy-restart-opencode`, which executes
  `pkill -SIGUSR2 -x opencode`.
- `opencode` is the comm name of both `/usr/lib/opencode-desktop/opencode` and
  its child `/usr/lib/opencode/opencode serve --service`. Neither installs a
  SIGUSR2 handler, so the default disposition terminates both when a theme is
  switched. Only the CLI TUI catches SIGUSR2 (for its theme refresh), and it
  was the intended target of the signal.

Current workaround:
- The chezmoi-managed wrapper `~/.local/bin/opencode-desktop` (source
  [executable_opencode-desktop](../home/dot_local/bin/executable_opencode-desktop))
  ignores SIGUSR2 with `trap '' USR2` before exec'ing `/usr/bin/opencode-desktop`.
  The desktop app and the service it spawns inherit SIG_IGN, so the theme
  switch's signal no longer kills them. `~/.local/bin` comes before `/usr/bin`,
  so the desktop entry and terminal launches resolve the wrapper.
- The wrapper is skipped on non-Linux hosts by `.chezmoiignore`.
- An already-running desktop instance must be relaunched once to inherit the
  ignored signal; `omarchy-restart-opencode` deliberately still reaches the
  CLI TUI.

Remove when:
- Either upstream fix ships in the installed Omarchy package: PR #14640 makes
  `omarchy-restart-opencode` use `--require-handler`, or PR #8004 removes the
  automatic OpenCode reload from `omarchy-theme-set`. Then verify with the
  check commands above, delete the wrapper, the `.local/bin/opencode-desktop`
  entry in `.chezmoiignore`, and this section.

References:
- [omacom/omarchy#8002](https://github.com/omacom/omarchy/issues/8002)
  (theme change kills OpenCode sessions),
  [#17374](https://github.com/omacom/omarchy/issues/17374) (broadcast also hits
  servers and OpenCode Desktop; includes the Desktop report)
- Fix PRs: [#14640](https://github.com/omacom/omarchy/pull/14640),
  [#17438](https://github.com/omacom/omarchy/pull/17438),
  [#8004](https://github.com/omacom/omarchy/pull/8004)

## OpenCode desktop: clicking a notification does not jump to the app

Date: 2026-12-27

Last checked: 2026-12-27 09:51 UTC

Last result: still reproduces on installed opencode-desktop 2.6.7; active OpenCode dev has Linux activation fixes merged today (#75963, #76540) that are not in 2.6.7. Shell restarted and the patched notifications clone now focuses OpenCode on a synthetic toast click.

Check:
- `~/.config/omarchy/hooks/post-update.d/upstream-fix-check --status` reports
  `still needed` while upstream is unfixed and `fixed` once it ships.
- `grep -nE 'indexOf\(slug\)|ActivationToken|activation[-_]token' /usr/share/omarchy/shell/plugins/notifications/Service.qml`
  finds nothing upstream.
- `grep -qF 'Reverse-DNS classes' ~/.config/omarchy/plugins/bektoshmq.notifications/Service.qml`
  and `grep -qF 'Clicking a card brings the sender forward' .../Service.qml`
  confirm the local clone carries both patches.
- Click a fresh OpenCode "Response ready" toast while another workspace is
  focused: it should switch to `ai.opencode.desktop` and open the session.

Symptoms:
- Clicking an OpenCode toast dismisses it, but the OpenCode window is not
  focused and its workspace is not switched to.

Cause:
- OpenCode posts notifications as app/source `OpenCode` while its Hyprland
  window class is `ai.opencode.desktop`.
- OpenCode registers a `default` action on each toast, so Omarchy invokes that
  action and waits for the sender to raise itself (the urgent event).
- OpenCode's Wayland focus request calls `xdg_activation_v1.activate` with a
  token that has no input serial. Hyprland therefore only marks the window
  `urgent` instead of focusing it, and on 2.6.7 `activate_window` with no token
  can leave the already-visible window behind.
- Omarchy's notification daemon invokes the sender's `default` action and then
  waits for that urgent event: `raiseUrgent` looks up the sender with
  `windowsForSource("OpenCode")`, whose matcher only checks exact class names,
  multi-word class tails, and `chrome-*` labels, so `ai.opencode.desktop` is
  never matched. The same miss affects the direct focus fallback when a toast
  has no live sender (history/restored row).

Current workaround:
- The built-in `omarchy.notifications` plugin is replaced by the clone
  `bektoshmq.notifications` (enabled in `shell.json`). Its `Service.qml` adds a
  label match in `windowsForSource`, so `opencode` matches the label in
  `ai.opencode.desktop`, and focuses the sender window itself in `activate`
  after invoking a card's default action instead of relying only on `urgent`.
- The clone is created and patched by
  [run_onchange_after_omarchy-plugins.sh.tmpl](../home/.chezmoiscripts/run_onchange_after_omarchy-plugins.sh.tmpl).
- The notifications service has `keepLoaded: true`, so plugin rescans/hot
  reloads do not recreate it. After changing its `Service.qml`, run
  `omarchy-restart-shell` (or relaunch/reboot) to load the patched code.
- `patched-plugins-merge` merges upstream notification plugin changes into the
  clone; its baseline is recorded under
  `~/.local/state/omarchy-patched-plugins/bektoshmq.notifications/`.

References:
- Active OpenCode desktop source:
  [packages/desktop/features/notifications](https://github.com/anomalyco/opencode/tree/dev/packages/desktop/features/notifications).
  The standalone `anomalyco/opencode-rune` repo is archived because the desktop
  moved into the main `anomalyco/opencode` monorepo; the old
  [issue #1295](https://github.com/anomalyco/opencode-rune/issues/1295) and
  [PR #1394](https://github.com/anomalyco/opencode-rune/pull/1394) cover the
  earlier Linux click/focus work.
- Active Linux window-activation work in OpenCode:
  [issue #75900](https://github.com/anomalyco/opencode/issues/75900),
  [PR #75963](https://github.com/anomalyco/opencode/pull/75963),
  [PR #76540](https://github.com/anomalyco/opencode/pull/76540).
- Earlier Electron desktop fix for the same symptom:
  [PR #55247](https://github.com/anomalyco/opencode/pull/55247).
- [omacom/omarchy#13928](https://github.com/omacom/omarchy/pull/13928)
  (same name-vs-window-class mismatch for Telegram; closed in favor of the
  notification engine rewrite and not merged).

Remove when:
- The installed `/usr/share/omarchy/shell/plugins/notifications/Service.qml`
  matches reverse-DNS window classes by label (check above), or Omarchy/OpenCode
  starts passing an activation token through the click. The
  `upstream-fix-check` hook checks after each `omarchy update`;
  `patched-plugins-merge` separately notifies whenever upstream touches the
  notifications plugin, even if the change is unrelated.
- To remove: copy any needed upstream changes into the clone or run
  `omarchy plugin remove bektoshmq.notifications`, restore `shell.json`'s
  `plugins` list to built-in notifications (remove `disabledPlugins` and
  `cloneSourceRestores`), delete
  `~/.local/state/omarchy-patched-plugins/bektoshmq.notifications`, and remove
  the notifications block from the chezmoi plugin script.

## Omarchy: workspaces shift up by one after the only monitor drops out

Date: 2026-12-20

Last checked: 2027-01-02 09:35 UTC

Last result: #16328 was closed as completed on 2026-12-26, but a 2026-12-31
comment still reproduces the shift on 4.6.3-1; #22530 is still open. Fix PR
#16349 was closed unmerged on 2026-12-30, and #19641 is still open.
`upstream-fix-check --status` still reports `still needed` because the installed
`monitor-workspaces.lua` has neither fix.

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
- An upstream fix ships: #19641 (no block for `FALLBACK`); #16349 (empty
  placeholder workspaces get out of the way on restore) was closed unmerged.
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
  (main issue, closed as completed despite reports it still reproduces),
  [#22530](https://github.com/omacom/omarchy/issues/22530)
  (the single-monitor sleep/wake case)
- Fix PRs: [#19641](https://github.com/omacom/omarchy/pull/19641),
  [#16349](https://github.com/omacom/omarchy/pull/16349) (closed unmerged)

## OpenCode Vim plugin 0.2.1 ignores `vim_insert_cursor_style` until patched in cache

Date: 2026-12-25

Last checked: 2027-01-02 09:35 UTC

Last result: npm `latest` is still 0.2.1; its published tarball's `dist/tui.js` still has no `vim_insert_cursor_style`, so the cache patch is still needed.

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

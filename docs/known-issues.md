# Known Issues

## Nushell + mise on Windows fails in IR mode when loaded from `%APPDATA%`

Date: 2026-03-07

Symptoms:
- Running bare `nu` can fail on startup with:
  ```text
  Can't evaluate block in IR mode
  block is missing compiled representation
  ```
- The traceback points at `%APPDATA%\nushell\vendor\autoload\mise.nu`.
- Editors that load the shell environment can surface it as a startup failure.
- Running Nushell with explicit config flags works:
  ```powershell
  nu --config "D:\dotfiles\nushell\config.nu" --env-config "D:\dotfiles\nushell\env.nu"
  ```

Cause:
- Likely an upstream Nushell IR/runtime issue triggered by the generated `mise` Nushell integration.
- The failure appears path-sensitive on Windows.
- Loading the config through `%APPDATA%\nushell\...` fails, while loading the same config content through `D:\dotfiles\...` works.
- The generated `mise.nu` module itself parses, but the failure appears when interactive startup/hook execution is involved.

Repro:
- Fails:
  ```powershell
  nu --config "C:\Users\bekto\AppData\Roaming\nushell\config.nu" --env-config "C:\Users\bekto\AppData\Roaming\nushell\env.nu"
  ```
- Works:
  ```powershell
  nu --config "D:\dotfiles\nushell\config.nu" --env-config "D:\dotfiles\nushell\env.nu"
  ```

What was ruled out:
- Not just a symlink problem. The issue persisted after replacing `%APPDATA%\nushell` with a real copied directory.
- Not a simple syntax error in `mise.nu`. The generated module parses and can be loaded in non-interactive checks.

Current workaround:
- Do not rely on bare `nu` if this matters in a given app/session.
- Launch Nushell with explicit `--config` and `--env-config` paths that point at the repo copy.

Notes:
- The active `mise` import is in [config.nu](../home/dot_config/nushell/config.nu).
- The generated file comes from [env.nu](../home/dot_config/nushell/env.nu).
- This looks consistent with Nushell IR instability on current releases.

References:
- [Nushell issue #15466](https://github.com/nushell/nushell/issues/15466)

## Omarchy: workspaces shift up by one after the only monitor drops out

Date: 2026-12-20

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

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

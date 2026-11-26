# Cursor

Only portable editor configuration belongs here. Cursor's `globalStorage`,
`workspaceStorage`, authentication, and machine-specific state remain under
`~/.config/Cursor` and are deliberately not tracked.

The files live in `home/dot_config/Cursor/User/`. `chezmoi apply` symlinks
them into Cursor's config directory on every OS:

| OS | Location |
|---|---|
| Linux | `~/.config/Cursor/User` |
| macOS | `~/Library/Application Support/Cursor/User` |
| Windows | `%APPDATA%\Cursor\User` |

`chezmoi apply` also installs the extensions listed in
`home/.chezmoitemplates/cursor-extensions.txt`, and installs them again
whenever that list changes.

Restart Cursor after applying. Changes made through Cursor's Settings
JSON or Keyboard Shortcuts JSON editors will then be written directly into this
repository.

Cursor theme selection is managed by Omarchy. Applying an Omarchy theme updates
`workbench.colorTheme` in the linked settings file and installs that theme's
preferred extension when needed.

## Reference

- [Neovim → Cursor keybinding comparison](./neovim-keybindings-comparison.html)

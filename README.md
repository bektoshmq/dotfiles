# dotfiles

Dev setup for Linux (Omarchy), macOS and Windows, managed with
[chezmoi](https://www.chezmoi.io/) in **symlink mode**.

## Layout

| Path | What it is |
|---|---|
| `home/` | chezmoi source state (`.chezmoiroot`). Mirrors `$HOME`: `dot_config/nvim` → `~/.config/nvim`. |
| `home/.chezmoiignore` | Which configs apply on which OS. |
| `home/AppData/`, `home/Library/` | Per-OS `symlink_*` entries for apps that don't read `~/.config` there (Cursor). They point back at the single copy under `dot_config/`. |
| `home/.chezmoidata/packages.yaml` | System packages per OS (winget, pacman, Homebrew): shells, mise, eza. Apps and fonts come from their vendors. |
| `home/.chezmoiscripts/` | Scripts chezmoi runs on apply: package installs, Windows env vars, Cursor extensions, MSI helper build. |
| `home/dot_config/mise/config.toml` | Languages and CLI tools, the same list on every OS. |
| `scripts/` | Manual helpers (Windows kanata launcher). |
| `docs/` | Notes and known issues. |

Plain files are applied as symlinks into this repo, so editing the live file
(by hand, from an app's settings UI, or with an AI tool) edits the repo
directly. Templates (`*.tmpl`) and `executable_*` files are written as real
files instead; edit those in the repo and run `chezmoi apply`.

Tracked configs are shared across Linux, macOS and Windows, so keep them
platform agnostic. Do not hardcode usernames or home paths; use a `*.tmpl`
with `.chezmoi.homeDir`/`joinPath` for paths, `.chezmoi.os` for OS-specific
values, and `.chezmoiignore` for targets that only exist on one OS.

## Bootstrap

A new machine needs only git and chezmoi (`winget install twpayne.chezmoi`,
`brew install chezmoi` or `pacman -S chezmoi`); macOS also needs
[Homebrew](https://brew.sh). Clone to `~/dotfiles` (on Windows the canonical
location is `D:\dotfiles`), then:

```sh
chezmoi init --source ~/dotfiles
chezmoi diff     # review
chezmoi apply
mise install     # languages and CLI tools; open a new terminal first
```

`chezmoi apply` first installs the system packages for that OS (Nushell, mise,
eza), then places the configs. Apps and fonts are installed by hand from their
vendors (see `packages.yaml`). It only installs what's
missing and never uninstalls anything. Editing `packages.yaml` makes the next
`chezmoi apply` install the new entries.

`chezmoi init` asks once per machine:

- **Machine type** (laptop or desktop). Laptops get the kanata keyboard
  remapping; desktops get the MSI/OpenRGB lighting helpers.
- **Dev Drive root** (Windows only). Caches, temp files and toolchain homes
  (cargo, rustup, go, bun) go there. Leave it blank for the Windows defaults.

Windows also needs Developer Mode (for symlinks). `chezmoi apply` sets user
environment variables there (`.chezmoiscripts/*windows-user-env*`), including
`XDG_CONFIG_HOME=~/.config`, which makes nvim, nushell, lazygit, bat and eza
read their config from there.

## Day to day

- Edit a config: just edit the live file (it is a symlink into `home/`).
- Add a new config: `chezmoi add ~/.config/<app>`.
- New machine or new file in the repo: `chezmoi apply`.

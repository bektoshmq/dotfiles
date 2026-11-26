# dotfiles

Dev setup for Linux (Omarchy), macOS and Windows, managed with
[chezmoi](https://www.chezmoi.io/) in **symlink mode**.

## Layout

| Path | What it is |
|---|---|
| `home/` | chezmoi source state (`.chezmoiroot`). Mirrors `$HOME`: `dot_config/nvim` → `~/.config/nvim`. |
| `home/.chezmoiignore` | Which configs apply on which OS. |
| `home/AppData/`, `home/Library/` | Per-OS `symlink_*` entries for apps that don't read `~/.config` there (Cursor). They point back at the single copy under `dot_config/`. |
| `scripts/` | Manual helpers that aren't config files (Windows env setup, kanata launcher, Cursor extensions). |
| `docs/` | Notes and known issues. |

Plain files are applied as symlinks into this repo, so editing the live file
(by hand, from an app's settings UI, or with an AI tool) edits the repo
directly. Templates (`*.tmpl`) and `executable_*` files are written as real
files instead; edit those in the repo and run `chezmoi apply`.

## Bootstrap

Clone to `~/dotfiles` (on Windows the canonical location is `D:\dotfiles`),
install chezmoi (`mise use -g chezmoi`, `brew install chezmoi` or
`winget install twpayne.chezmoi`), then:

```sh
chezmoi init --source ~/dotfiles
chezmoi diff     # review
chezmoi apply
```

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

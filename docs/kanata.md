# Kanata (laptops)

`home/dot_config/kanata/k2-he-laptop.kbd` makes a laptop keyboard behave like
the Keychron K2 HE:

- `Tab`: tap `Tab`, hold `Left Ctrl`
- `Caps Lock`: `Escape` on base, real `Caps Lock` on the fn layer
- `Left Ctrl`: momentary fn layer
- `\ |`: tap itself, hold `Right Ctrl`
- `Space`: normal `Space`, but becomes `Left Shift` while either Ctrl mod-tap is active
- `Right Ctrl`: right `Windows` / `Meta`

chezmoi only deploys it on machines set up as `laptop` (`chezmoi init` asks).
Kanata itself is installed per OS, below.

## Windows

1. Download a current Windows build of `kanata` from the official releases
   page into `%LOCALAPPDATA%\kanata`. Start with `kanata_winIOv2.exe`.
2. If it needs to work more broadly across applications, switch to
   `kanata_wintercept.exe` and install the Interception driver from the
   release zip.
3. Run it (asks for admin):

```powershell
powershell -ExecutionPolicy Bypass -File ~\dotfiles\scripts\windows\Start-Kanata.ps1
```

Pass `-KanataExe <path>` if the executable lives elsewhere.

## Linux

chezmoi deploys a systemd user unit, `~/.config/systemd/user/kanata.service`,
but doesn't enable it. Kanata needs to read input devices and write to
`/dev/uinput`:

```sh
sudo groupadd -f uinput
sudo usermod -aG input,uinput "$USER"
echo 'KERNEL=="uinput", MODE="0660", GROUP="uinput", OPTIONS+="static_node=uinput"' |
  sudo tee /etc/udev/rules.d/99-uinput.rules
# log out and back in, then:
systemctl --user enable --now kanata
```

## macOS

Kanata needs the Karabiner-DriverKit VirtualHIDDevice driver (version per the
kanata release notes) and has to run as root, so it can't be a per-user
launch agent from chezmoi. Install the driver, then run
`sudo kanata --cfg ~/.config/kanata/k2-he-laptop.kbd`, or set up a
LaunchDaemon in `/Library/LaunchDaemons` once it's worth automating.

## Notes

- The two mod-taps use `tap-hold-press 200 200`, not plain `tap-hold`. That keeps Ctrl shortcuts usable without having to wait the full 200 ms before pressing the next key.
- The `Space -> Shift when Ctrl is active` logic is implemented with `fork`, checking whether `lctl` or `rctl` output is currently active.
- If you want stricter "only become Ctrl after 200 ms" behavior, change both mod-taps from `tap-hold-press` to `tap-hold`.
- `tooltip-layer-changes` in `defcfg` is a Windows feature; if kanata on Linux
  or macOS rejects it, move it behind `platform (win)`.

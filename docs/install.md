# Distribution package lists

The Fedora list lives in the top-level `README.md`, because Fedora is the
primary target. This file covers the two documented variants.

Every package here is called by something in `sway/config`, `waybar/` or a
script in `local-bin/` and `sway/scripts/`, so a missing one fails quietly:
the binding exists, the key does nothing.

## Arch Linux

All core desktop, Waybar, SwayOSD, SwayNC, keyring (`oo7` bundles both
`oo7-daemon` and `oo7-portal`), portal, audio/network, font and Zsh CLI packages
live in the official `[core]` and `[extra]` repositories:

```bash
sudo pacman -S --needed stow git zsh fzf ripgrep fd eza bat zoxide \
  git-delta direnv lazygit lazydocker fnm \
  sway waybar swaylock rofi ghostty kitty alacritty wezterm \
  yazi tmux neovim starship btop nautilus \
  grim slurp wl-clipboard cliphist kanshi jq \
  uwsm playerctl oo7 libsecret swaync swayosd kdeconnect awww \
  wiremix bluetui ttf-jetbrains-mono-nerd \
  xdg-desktop-portal xdg-desktop-portal-wlr xdg-desktop-portal-gtk \
  pipewire-audio pipewire-pulse wireplumber libpulse \
  networkmanager iw bluez-utils power-profiles-daemon \
  libnotify breeze-icons sound-theme-freedesktop
```

If you also use the `ly` display manager package from this repository, `ly` and
`kmscon` are in `[extra]` (`sudo pacman -S --needed ly kmscon`).

Only the launcher, the optional Zsh command corrector and the NetworkManager
variant of Impala live in the AUR:

```bash
yay -S --needed vicinae-bin pay-respects-bin wlctl-bin
```

(`wlctl-bin` is the renamed upstream package for `impala-nm`, which works with
NetworkManager; `[extra]/impala` targets `iwd`. `waybar/scripts/float-term`
resolves `impala-nm`, `wlctl` or `impala` automatically.)

## Debian / Ubuntu

```bash
sudo apt install stow git zsh fzf ripgrep fd-find bat zoxide \
  sway waybar swaylock rofi tmux neovim btop grim slurp \
  wl-clipboard kanshi jq \
  uwsm playerctl
```

`eza`, `cliphist`, `ghostty`, `yazi`, `starship`, `swaync`, `oo7` and `wezterm` come
from the distribution repositories where available, and otherwise from their
upstream installers. SwayOSD is packaged from Debian trixie and Ubuntu Plucky
onwards.

## Fedora, beyond the main list

`swayosd` is the one package on Fedora that does not come from the
distribution repositories:

```bash
sudo dnf copr enable erikreider/swayosd
sudo dnf install swayosd
```

Its post-install requirements are in
[session-services.md](session-services.md).

## What `uwsm` is for

`sway/config` launches applications as `uwsm app -- <command>`, which places
each one in its own systemd scope. That is what makes the session's processes
visible to `systemctl --user` and stoppable individually on logout. Without
`uwsm` installed nothing is tracked, but the applications themselves still
open, so it is easy to miss.

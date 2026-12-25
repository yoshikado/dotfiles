# Arch Linux (Hyprland) Manual Setup Guide

Machine-specific and manual steps for Arch Linux + Hyprland desktops that live
outside chezmoi's automated setup.

## 1. Initial Bootstrap

Install `git` and `chezmoi`, initialize this repo, and apply:

```sh
sudo pacman -Syu git chezmoi
chezmoi init --source ~/dotfiles
chezmoi diff
chezmoi apply --verbose
```

After `chezmoi apply`, log out (`Super + Shift + E`) and log back in once so
`zsh`, `~/.config/environment.d/fcitx.conf`, and Hyprland's autostart daemons
(`waybar`, `hypridle`, `hyprpaper`, `fcitx5`, `cliphist`) all start cleanly.

---

## 2. Antigravity Desktop App (AppImage)

The Antigravity CLI (`agy`) is installed automatically on personal machines
(`is_work_machine = false`), and `fuse2` (required to run AppImages) is
installed by `packages/pacman-desktop.txt`. Arch official repos do not package
the Antigravity desktop app, so install it manually:

1. Download the Linux `.AppImage` from <https://antigravity.google> (includes
   built-in auto-updates).
2. Move it into `~/Applications/` and make it executable:
   ```sh
   mkdir -p ~/Applications
   mv ~/Downloads/Antigravity*.AppImage ~/Applications/Antigravity.AppImage
   chmod +x ~/Applications/Antigravity.AppImage
   ```
3. Create a `.desktop` entry so `wofi` (`Super + R`) can find and launch it:
   ```sh
   mkdir -p ~/.local/share/applications
   cat <<EOF > ~/.local/share/applications/antigravity.desktop
   [Desktop Entry]
   Type=Application
   Name=Antigravity
   Comment=Google Antigravity Desktop App
   Exec=$HOME/Applications/Antigravity.AppImage --ozone-platform-hint=auto %U
   Terminal=false
   Categories=Development;
   EOF
   ```

---

## 3. Claude Desktop (AUR)

Claude Code (`claude`) is installed automatically by chezmoi via Anthropic's
native installer (`~/.local/bin/claude`). Anthropic only publishes Claude
Desktop for Linux as a Debian/Ubuntu `.deb`, so Arch official repos do not
package it. Install the community-maintained `claude-desktop` package from the
AUR (which repackages Anthropic's official `.deb`):

- With an AUR helper (`yay` or `paru`):
  ```sh
  yay -S claude-desktop
  ```
- Or manually without an AUR helper (`base-devel` required):
  ```sh
  sudo pacman -S --needed base-devel
  git clone https://aur.archlinux.org/claude-desktop.git /tmp/claude-desktop
  cd /tmp/claude-desktop
  makepkg -si
  ```

If you use Claude Desktop's local VM features (Cowork), ensure hardware
virtualization is enabled in BIOS/UEFI and add your user to the `kvm` group
(then log out and back in):

```sh
sudo usermod -aG kvm "$USER"
```

---

## 4. Workaround for Rotated / Misaligned Landscape Display (e.g., CHUWI MiniBook X)

Some compact laptops use a physically portrait-mounted panel (such as `DSI-1`
`1200x1920`), which displays sideways at boot, login, and desktop unless rotated
at all three layers. These settings are hardware-specific and stay outside
chezmoi so other machines are unaffected.

### A. Boot Console & DRM Kernel Flag (`/etc/kernel/cmdline`)

Add the DRM panel orientation and framebuffer rotation flags to
`/etc/kernel/cmdline`:

```text
video=DSI-1:panel_orientation=right_side_up fbcon=rotate:1
```

Then rebuild the Unified Kernel Images (UKIs):

```sh
sudo mkinitcpio -P
```

### B. SDDM Login Screen (X11)

SDDM defaults to X11 on Arch, where Xorg ignores the kernel `panel_orientation`
flag. Rotate `DSI-1` via an `/etc` script (which `pacman` updates will not
overwrite):

```sh
sudo mkdir -p /etc/sddm /etc/sddm.conf.d
sudo tee /etc/sddm/Xsetup >/dev/null <<'EOF'
#!/bin/sh
xrandr --output DSI-1 --rotate right || xrandr --output DSI1 --rotate right
EOF
sudo chmod +x /etc/sddm/Xsetup

sudo tee /etc/sddm.conf.d/10-rotate.conf >/dev/null <<'EOF'
[X11]
DisplayCommand=/etc/sddm/Xsetup
EOF
```

> If the login screen appears upside down instead of right-side up, change
> `right` to `left` in `/etc/sddm/Xsetup`.

### C. Hyprland Display & Touchscreen (`~/.config/hypr/local.lua`)

`home/dot_config/hypr/hyprland.lua` automatically loads
`~/.config/hypr/local.lua` via `pcall(require, "local")` and chezmoi never
overwrites it. Set both the monitor and touchscreen transforms (`transform = 3`
is 90° clockwise; `scale = 1.25` or `1.5` divides `1920x1200` evenly):

```lua
hl.monitor({
    output    = "DSI-1",
    mode      = "preferred",
    position  = "auto",
    scale     = 1.25,
    transform = 3,
})

hl.config({
    input = {
        touchdevice = {
            output    = "DSI-1",
            transform = 3,
        },
    },
})
```

---

## 5. Fallback `linux-lts` Kernel with `systemd-boot` UKIs

`packages/pacman.txt` installs `linux-lts` as a fallback kernel. On a UKI-based
`systemd-boot` install (where `/boot/loader/entries/` is empty and UKIs live in
`/boot/EFI/Linux/`), update `/etc/mkinitcpio.d/linux-lts.preset` once to match
`linux.preset`:

```sh
sudo tee /etc/mkinitcpio.d/linux-lts.preset >/dev/null <<'EOF'
# mkinitcpio preset file for the 'linux-lts' package

ALL_kver="/boot/vmlinuz-linux-lts"

PRESETS=('default')

default_uki="/boot/EFI/Linux/arch-linux-lts.efi"
default_options="--splash /usr/share/systemd/bootctl/splash-arch.bmp"

fallback_uki="/boot/EFI/Linux/arch-linux-lts-fallback.efi"
EOF

sudo mkinitcpio -p linux-lts
sudo rm -f /boot/initramfs-linux-lts.img
sudo bootctl list
```

After this one-time setup, future `pacman -Syu` upgrades rebuild both UKIs
automatically with `/etc/kernel/cmdline` embedded.

---

## 6. Japanese Input (`fcitx5` + Mozc)

After logging back in with `fcitx5` running, open `fcitx5-configtool` (via
`Super + R` or terminal) and add **Mozc** under Input Methods if it is not
already listed.

---

## 7. Hyprland Keybinding Quick Reference

| Shortcut | Action |
|---|---|
| `Super + Q` | Open Ghostty terminal |
| `Super + R` | Toggle `wofi` app launcher |
| `Super + C` | Close active window |
| `Super + F` | Toggle maximize (keeps Waybar visible) |
| `Super + Shift + F` | Toggle true fullscreen |
| `Super + H/J/K/L` (or Arrows) | Move focus |
| `Alt + Tab` / `Alt + Shift + Tab` | Cycle through all windows in workspace (tiled & floating) |
| `Super + Shift + H/J/K/L` (or Arrows) | Swap windows |
| `Super + 1..0` / `Super + Shift + 1..0` | Switch workspace / move window (press active number again to jump back) |
| `Super + V` / `Super + T` | Toggle floating / toggle split |
| `Super + S` / `Super + Shift + S` | Toggle scratchpad / send window to scratchpad |
| `Super + Shift + P` | Area screenshot to Wayland clipboard |
| `Super + Shift + V` | Clipboard history picker |
| `Super + N` / `Super + Shift + N` | Pause notifications / clear all notifications |
| `Super + Ctrl + L` | Lock screen (`hyprlock`) |
| `Super + Shift + E` | Exit Hyprland |

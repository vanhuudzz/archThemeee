# HuuArch — Arch Linux + Hyprland + Quickshell Dotfiles

Personal Arch Linux desktop environment (**HuuArch**), built on Hyprland and customized Quickshell (forked from Caelestia).

## Highlights

- **HuuArch Branding & Locked Updates**
  - Rebranded user-facing UI strings (`About`, `Lock Fetch`, Settings window title, notifications) from Caelestia to **HuuArch**.
  - Removed the `Updates` page from Settings and locked `caelestia-shell`, `caelestia-shell-debug`, `caelestia-cli`, and `caelestia-firefox-theme` in `/etc/pacman.conf` (`IgnorePkg`) so system updates do not overwrite custom shell files.
- **Flexible 4-Edge Bar (`Left` / `Right` / `Top` / `Bottom`)**
  - `BarPosition` service + `HorizontalBar.qml` + full drawer/exclusion/popout support.
  - Quick bar-position controls in **Settings → Panels** and **Panels → Taskbar (Bar)**.
  - Automatic bar fallback when using **Secondary only** display mode.
- **Multi-Monitor Display Settings (`DisplayPage.qml` + `display-manager.py`)**
  - Visual layout preview, relative placement (`Left`, `Right`, `Above`, `Below`, `Mirror`), alignment, mode/refresh rate, scale, and rotation.
  - Quick **Display mode** switcher: **Primary only**, **Secondary only**, **Extend**, and **Mirror**.
- **Bar Popouts: Hotkeys & Vietnamese IME**
  - `HotkeysPopout.qml` + `hotkeys-list.py` for Hyprland keybindings overview.
  - `ImePopout.qml` + `Ime.qml` + `ime-manager.py` + Fcitx5 Bamboo (Telex).
- **Performance Tuning (`hypr-vars.lua`, `hypr-user.lua`, `hypr-monitors.lua`)**
  - Tuned for smooth 120Hz external display on Intel HD Graphics 5500 (Broadwell): disables heavy blur, shadows, and default window transparency; enables `new_render_scheduling` and `direct_scanout`; snappier animations.
- **Full `.config` Dotfiles**
  - Includes Hyprland, Fish, Starship, Fastfetch, Foot, Kitty, Fuzzel, btop, htop, nvtop, cava, GTK 3/4, QtEngine, Thunar, Micro, Zed/Spicetify/Discord themes, and Fcitx5.
  - Excludes private/runtime directories (`mozilla`, `antigravity`, `pulse`, `dconf`, `fcitx/dbus`, `ibus/bus`, `cached_layouts`).

## Usage

### Apply to a system
```bash
./install.sh
```

### Sync new local changes back into this repository
```bash
./sync-from-system.sh
git diff
git add -A && git commit -m "Update HuuArch configs"
git push
```

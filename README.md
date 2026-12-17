# archThemeee

Custom Arch Linux + Hyprland + Caelestia (Quickshell) dotfiles and shell customizations.

## Included Customizations

- **Flexible 4-Edge Bar (`Left` / `Right` / `Top` / `Bottom`)**
  - Custom `BarPosition` service, `HorizontalBar.qml`, updated `BarWrapper.qml`, drawers, exclusions, and popout positioning.
  - Quick bar-position controls directly in **Nexus Settings → Panels** and **Panels → Taskbar (Bar)**.
  - Automatic bar fallback so the bar stays visible on the external screen when using **Secondary only** mode.
- **Nexus Display Settings (`DisplayPage.qml` + `display-manager.py`)**
  - Visual multi-monitor layout preview, relative placement (`Left`, `Right`, `Above`, `Below`, `Mirror`), alignment, resolution/refresh rate, scale, and rotation.
  - Quick **Display mode** switcher: **Primary only**, **Secondary only**, **Extend**, and **Mirror**.
  - Fixed `PageRegistry.qml` / `PageCompRegistry.qml` index alignment so all Nexus Settings pages map 1:1.
- **Bar Popouts: Hotkeys & Vietnamese IME**
  - `HotkeysPopout.qml` + `hotkeys-list.py` to inspect Hyprland keybindings from the bar.
  - `ImePopout.qml` + `Ime.qml` + `ime-manager.py` + Fcitx5 Bamboo (Telex) configuration.
- **Hyprland Performance Tuning (`hypr-vars.lua`, `hypr-user.lua`, `hypr-monitors.lua`)**
  - Tuned for smooth 120Hz external display + Intel Broadwell integrated GPU (HD Graphics 5500): disables heavy multi-pass blur, drop shadows, and default window opacity; enables `new_render_scheduling` and `direct_scanout`; snappier animations.

## Directory Structure

- `config/caelestia/` — User configs & Python helper scripts (`~/.config/caelestia/`)
- `config/fcitx5/` — Fcitx5 + Bamboo Vietnamese input configs (`~/.config/fcitx5/`)
- `etc/xdg/quickshell/caelestia/` — Customized Caelestia Quickshell QML files (`/etc/xdg/quickshell/caelestia/`)
- `install.sh` — Apply all configs and QML overrides to the system (creates `.orig` backups automatically)
- `sync-from-system.sh` — Pull latest edits from the live system back into this repository

## Usage

### Apply to system
```bash
./install.sh
```

### Sync new system changes back into git
```bash
./sync-from-system.sh
git diff
git add -A && git commit -m "Update configs"
git push
```

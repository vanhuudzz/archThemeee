# HuuArch — Arch Linux + Hyprland + Quickshell Dotfiles

Personal Arch Linux desktop environment (**HuuArch**), built on Hyprland and customized Quickshell.

## Repositories

- **Dotfiles & Installer:** [vanhuudzz/archThemeee](https://github.com/vanhuudzz/archThemeee)
- **HuuArch Shell (forked Quickshell + C++ plugins):** [vanhuudzz/huuarch-shell](https://github.com/vanhuudzz/huuarch-shell)
- **HuuArch CLI (forked Python CLI):** [vanhuudzz/huuarch-cli](https://github.com/vanhuudzz/huuarch-cli)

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

---

## Installed Packages by Module

All packages below are audited directly from this Arch Linux machine (`pacman -Q`).

| Module (`config/` & `etc/`) | Official Arch Repo (`pacman`) | AUR (`yay`) / Fork | Purpose |
|---|---|---|---|
| **`hypr/`** | `hyprland`, `hypridle`, `hyprlock`, `hyprpaper`, `hyprpicker`, `xdg-desktop-portal-hyprland`, `xdg-desktop-portal-gtk`, `polkit-gnome`, `polkit-kde-agent`, `gnome-keyring`, `awww`, `grim`, `slurp`, `swappy`, `wl-clipboard`, `cliphist`, `wlr-randr`, `ydotool`, `libnotify`, `jq` | — | Wayland compositor, lock/idle/wallpaper, portals, screenshot, clipboard |
| **`caelestia/`** & **`etc/xdg/quickshell/caelestia/`** | `python`, `brightnessctl`, `ddcutil`, `lm_sensors`, `networkmanager`, `bluez`, `bluez-utils`, `pipewire`, `pipewire-alsa`, `pipewire-audio`, `pipewire-jack`, `pipewire-pulse`, `wireplumber`, `alsa-utils`, `upower`, `power-profiles-daemon`, `playerctl`, `pavucontrol`, `ttf-material-symbols-variable`, `ttf-cascadia-code-nerd`, `ttf-jetbrains-mono-nerd`, `noto-fonts`, `noto-fonts-cjk`, `noto-fonts-emoji` | `vanhuudzz/huuarch-shell` (or `caelestia-shell`), `vanhuudzz/huuarch-cli` (or `caelestia-cli`), `quickshell-git`, `qt6-m3shapes-git`, `libcava`, `python-materialyoucolor`, `ttf-rubik-vf`, `pwvucontrol` | HuuArch desktop shell (Quickshell), audio/network/bluetooth/power services, fonts & icons |
| **`fcitx5/`** | `fcitx5`, `fcitx5-bamboo`, `fcitx5-configtool`, `fcitx5-gtk`, `fcitx5-qt` | — | Vietnamese input method (Bamboo / Telex) + HuuArch IME popout |
| **`fish/`** & **`starship.toml`** | `fish`, `starship`, `eza`, `zoxide`, `direnv`, `bat`, `ripgrep`, `lazygit`, `github-cli`, `trash-cli`, `7zip`, `unzip` | — | Interactive Fish shell, Starship prompt, and CLI helpers referenced in `config.fish` |
| **`foot/`** & **`kitty/`** | `foot`, `kitty` | — | Wayland terminal emulators |
| **`fuzzel/`** | `fuzzel` | — | Launcher / clipboard / emoji picker UI |
| **`fastfetch/`** | `fastfetch` | — | Terminal system info display |
| **`btop/`** & **`htop/`** | `btop`, `htop` | — | System resource monitors (`Ctrl+Shift+Esc` opens `btop`) |
| **`micro/`** | `micro` | — | Terminal text editor |
| **`Thunar/`** & **`user-dirs.*`** | `thunar`, `gvfs`, `xdg-user-dirs` | — | File manager and XDG user directories |
| **`gtk-3.0/`**, **`gtk-4.0/`** & **`qtengine/`** | `adw-gtk-theme`, `papirus-icon-theme`, `qt5-wayland`, `qt6-wayland`, `frameworkintegration` | `qtengine`, `darkly-bin`, `papirus-folders` | Unified GTK3/GTK4 & Qt5/Qt6 dark theming |
| **Browser & Intel iGPU** | `firefox`, `mesa`, `vulkan-intel`, `intel-media-driver`, `libva-intel-driver`, `intel-ucode` | `caelestia-firefox-theme` | Browser theme and Intel Broadwell hardware acceleration |
| **Theme-only modules** (`cava/`, `nvtop/`, `spicetify/`, `zed/`, `BetterDiscord/`, `Vencord/`, `Equicord/`, `vesktop/`, `equibop/`, `legcord/`) | *(optional — not installed by default)* | *(optional)* | Pre-configured themes ready if you install `cava`, `nvtop`, `zed`, `spicetify-cli`, or Discord clients later |

### Excluded from `.config`
For privacy and cleanliness, runtime/private directories are excluded from git: `mozilla/`, `antigravity/`, `gh/`, `pulse/`, `dconf/`, `fcitx/dbus/`, `ibus/bus/`, `fcitx5/conf/cached_layouts`, `hypr.bak/`, `systemd/`, and `yay/`.

---

## Usage

### Full install on a fresh Arch Linux system (packages + configs + HuuArch overrides)
```bash
git clone https://github.com/vanhuudzz/archThemeee.git ~/Projects/archThemeee
cd ~/Projects/archThemeee
./install.sh
```

### Build & install Shell and CLI directly from your own forks (`huuarch-shell` & `huuarch-cli`)
```bash
./install.sh --from-fork
```

### Apply configs & QML overrides only (skip package installation)
```bash
./install.sh --skip-packages
```

### Sync new local changes back into this repository
```bash
./sync-from-system.sh
git diff
git add -A && git commit -m "Update HuuArch configs"
git push
```

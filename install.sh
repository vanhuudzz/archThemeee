#!/usr/bin/env bash
set -euo pipefail

REPO_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
XDG_CONFIG_HOME="${XDG_CONFIG_HOME:-$HOME/.config}"

echo "==> Installing dotfiles from config/ to $XDG_CONFIG_HOME"
mkdir -p "$XDG_CONFIG_HOME"
for item in "$REPO_DIR"/config/*; do
    base="$(basename "$item")"
    if [[ -d "$item" ]]; then
        mkdir -p "$XDG_CONFIG_HOME/$base"
        cp -a "$item/." "$XDG_CONFIG_HOME/$base/"
    else
        install -m 644 "$item" "$XDG_CONFIG_HOME/$base"
    fi
done
chmod +x "$XDG_CONFIG_HOME"/caelestia/*.py 2>/dev/null || true

echo "==> Installing HuuArch (Quickshell) overrides to /etc/xdg/quickshell/caelestia (requires sudo)"
while IFS= read -r -d '' src; do
    rel="${src#"$REPO_DIR/etc/xdg/quickshell/caelestia/"}"
    dst="/etc/xdg/quickshell/caelestia/$rel"
    sudo mkdir -p "$(dirname "$dst")"
    if [[ -f "$dst" && ! -f "${dst}.orig" ]]; then
        sudo cp -a "$dst" "${dst}.orig"
    fi
    sudo install -m 644 "$src" "$dst"
done < <(find "$REPO_DIR/etc/xdg/quickshell/caelestia" -type f -print0)

echo "==> Locking caelestia packages in /etc/pacman.conf (IgnorePkg)"
if [[ -f /etc/pacman.conf ]] && ! grep -qE '^\s*IgnorePkg\s*=.*caelestia-shell' /etc/pacman.conf; then
    sudo cp -a /etc/pacman.conf /etc/pacman.conf.orig 2>/dev/null || true
    if grep -qE '^#IgnorePkg\s*=' /etc/pacman.conf; then
        sudo sed -i 's/^#IgnorePkg\s*=.*/IgnorePkg   = caelestia-shell caelestia-shell-debug caelestia-cli caelestia-firefox-theme/' /etc/pacman.conf
    else
        sudo sed -i '/^\[options\]/a IgnorePkg   = caelestia-shell caelestia-shell-debug caelestia-cli caelestia-firefox-theme' /etc/pacman.conf
    fi
fi

if command -v hyprctl >/dev/null 2>&1 && [[ -n "${HYPRLAND_INSTANCE_SIGNATURE:-}" ]]; then
    echo "==> Reloading Hyprland"
    hyprctl reload || true
fi

if command -v caelestia >/dev/null 2>&1 && pgrep -x qs >/dev/null 2>&1; then
    echo "==> Restarting HuuArch shell"
    caelestia shell -r -d || true
fi

echo "==> Done!"

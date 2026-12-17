#!/usr/bin/env bash
set -euo pipefail

REPO_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
XDG_CONFIG_HOME="${XDG_CONFIG_HOME:-$HOME/.config}"

echo "==> Installing user configs to $XDG_CONFIG_HOME/caelestia"
mkdir -p "$XDG_CONFIG_HOME/caelestia"
for f in "$REPO_DIR"/config/caelestia/*; do
    base="$(basename "$f")"
    if [[ "$base" == *.py ]]; then
        install -m 755 "$f" "$XDG_CONFIG_HOME/caelestia/$base"
    else
        install -m 644 "$f" "$XDG_CONFIG_HOME/caelestia/$base"
    fi
done

echo "==> Installing Fcitx5 configs to $XDG_CONFIG_HOME/fcitx5"
mkdir -p "$XDG_CONFIG_HOME/fcitx5/conf"
install -m 644 "$REPO_DIR/config/fcitx5/config" "$XDG_CONFIG_HOME/fcitx5/config"
install -m 644 "$REPO_DIR/config/fcitx5/profile" "$XDG_CONFIG_HOME/fcitx5/profile"
for f in "$REPO_DIR"/config/fcitx5/conf/*; do
    install -m 644 "$f" "$XDG_CONFIG_HOME/fcitx5/conf/$(basename "$f")"
done

echo "==> Installing Caelestia Quickshell overrides to /etc/xdg/quickshell/caelestia (requires sudo)"
while IFS= read -r -d '' src; do
    rel="${src#"$REPO_DIR/etc/xdg/quickshell/caelestia/"}"
    dst="/etc/xdg/quickshell/caelestia/$rel"
    sudo mkdir -p "$(dirname "$dst")"
    if [[ -f "$dst" && ! -f "${dst}.orig" ]]; then
        sudo cp -a "$dst" "${dst}.orig"
    fi
    sudo install -m 644 "$src" "$dst"
done < <(find "$REPO_DIR/etc/xdg/quickshell/caelestia" -type f -print0)

if command -v hyprctl >/dev/null 2>&1 && [[ -n "${HYPRLAND_INSTANCE_SIGNATURE:-}" ]]; then
    echo "==> Reloading Hyprland"
    hyprctl reload || true
fi

if command -v caelestia >/dev/null 2>&1 && pgrep -x qs >/dev/null 2>&1; then
    echo "==> Restarting Caelestia shell"
    caelestia shell -r -d || true
fi

echo "==> Done!"

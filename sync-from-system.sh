#!/usr/bin/env bash
set -euo pipefail

REPO_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
XDG_CONFIG_HOME="${XDG_CONFIG_HOME:-$HOME/.config}"

echo "==> Syncing dotfiles from $XDG_CONFIG_HOME to $REPO_DIR/config"
for dst in "$REPO_DIR"/config/*; do
    base="$(basename "$dst")"
    src="$XDG_CONFIG_HOME/$base"
    if [[ "$base" == "caelestia" ]]; then
        for f in bar-position.json display-manager.py hotkeys-list.py hypr-monitors.lua hypr-user.lua hypr-vars.lua ime-manager.py shell.json user-config.fish; do
            [[ -f "$src/$f" ]] && cp -p "$src/$f" "$dst/$f"
        done
        if [[ -d "$src/monitors" ]]; then
            rm -rf "$dst/monitors"
            cp -a "$src/monitors" "$dst/monitors"
        fi
    elif [[ "$base" == "fcitx5" ]]; then
        for rel in config profile conf/bamboo.conf conf/notifications.conf; do
            [[ -f "$src/$rel" ]] && cp -p "$src/$rel" "$dst/$rel"
        done
    elif [[ -d "$src" ]]; then
        rm -rf "$dst"
        cp -a "$src" "$dst"
    elif [[ -f "$src" ]]; then
        cp -p "$src" "$dst"
    fi
done
chmod -R u+rwX,go+rX "$REPO_DIR/config"
chmod +x "$REPO_DIR"/config/caelestia/*.py 2>/dev/null || true

echo "==> Syncing Quickshell overrides from /etc/xdg/quickshell/caelestia"
while IFS= read -r -d '' dst; do
    rel="${dst#"$REPO_DIR/etc/xdg/quickshell/caelestia/"}"
    src="/etc/xdg/quickshell/caelestia/$rel"
    [[ -f "$src" ]] && cp "$src" "$dst"
done < <(find "$REPO_DIR/etc/xdg/quickshell/caelestia" -type f -print0)

echo "==> Git status:"
git -C "$REPO_DIR" status -s

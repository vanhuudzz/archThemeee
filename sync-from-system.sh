#!/usr/bin/env bash
set -euo pipefail

REPO_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
XDG_CONFIG_HOME="${XDG_CONFIG_HOME:-$HOME/.config}"

echo "==> Syncing user Caelestia configs from $XDG_CONFIG_HOME/caelestia"
for dst in "$REPO_DIR"/config/caelestia/*; do
    base="$(basename "$dst")"
    src="$XDG_CONFIG_HOME/caelestia/$base"
    if [[ -f "$src" ]]; then
        cp -p "$src" "$dst"
    fi
done

echo "==> Syncing Fcitx5 configs from $XDG_CONFIG_HOME/fcitx5"
for rel in config profile conf/bamboo.conf conf/notifications.conf; do
    src="$XDG_CONFIG_HOME/fcitx5/$rel"
    dst="$REPO_DIR/config/fcitx5/$rel"
    if [[ -f "$src" ]]; then
        cp -p "$src" "$dst"
    fi
done

echo "==> Syncing Caelestia Quickshell files from /etc/xdg/quickshell/caelestia"
while IFS= read -r -d '' dst; do
    rel="${dst#"$REPO_DIR/etc/xdg/quickshell/caelestia/"}"
    src="/etc/xdg/quickshell/caelestia/$rel"
    if [[ -f "$src" ]]; then
        cp "$src" "$dst"
    fi
done < <(find "$REPO_DIR/etc/xdg/quickshell/caelestia" -type f -print0)

echo "==> Git status:"
git -C "$REPO_DIR" status -s

#!/usr/bin/env bash
set -euo pipefail

REPO_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
XDG_CONFIG_HOME="${XDG_CONFIG_HOME:-$HOME/.config}"
SKIP_PACKAGES=false
FROM_FORK=false

HUUARCH_SHELL_REPO="https://github.com/vanhuudzz/huuarch-shell.git"
HUUARCH_CLI_REPO="https://github.com/vanhuudzz/huuarch-cli.git"

for arg in "$@"; do
    case "$arg" in
        --skip-packages) SKIP_PACKAGES=true ;;
        --from-fork) FROM_FORK=true ;;
        -h|--help)
            echo "Usage: ./install.sh [--from-fork] [--skip-packages]"
            echo "  --from-fork      Build & install shell/CLI from vanhuudzz/huuarch-shell and vanhuudzz/huuarch-cli"
            echo "  --skip-packages  Skip package installation and only install configs & QML overrides"
            exit 0
            ;;
        *)
            echo "Unknown option: $arg" >&2
            exit 1
            ;;
    esac
done

# Packages grouped by .config module (audited from this Arch Linux machine)
PACMAN_HYPRLAND=(
    hyprland hypridle hyprlock hyprpaper hyprpicker
    xdg-desktop-portal-hyprland xdg-desktop-portal-gtk
    polkit-gnome polkit-kde-agent gnome-keyring
    awww grim slurp swappy wl-clipboard cliphist wlr-randr ydotool libnotify jq
)

PACMAN_SHELL_SERVICES=(
    python brightnessctl ddcutil lm_sensors
    networkmanager bluez bluez-utils
    pipewire pipewire-alsa pipewire-audio pipewire-jack pipewire-pulse wireplumber alsa-utils
    upower power-profiles-daemon playerctl pavucontrol
    ttf-material-symbols-variable ttf-cascadia-code-nerd ttf-jetbrains-mono-nerd
    noto-fonts noto-fonts-cjk noto-fonts-emoji
)

PACMAN_FCITX5=(
    fcitx5 fcitx5-bamboo fcitx5-configtool fcitx5-gtk fcitx5-qt
)

PACMAN_FISH_CLI=(
    fish starship eza zoxide direnv bat ripgrep lazygit github-cli trash-cli 7zip unzip
)

PACMAN_APPS_THEMING=(
    foot kitty fuzzel fastfetch btop htop micro
    thunar gvfs xdg-user-dirs firefox
    adw-gtk-theme papirus-icon-theme qt5-wayland qt6-wayland frameworkintegration
)

PACMAN_INTEL_GPU=(
    mesa vulkan-intel intel-media-driver libva-intel-driver intel-ucode
)

AUR_COMMON=(
    caelestia-firefox-theme
    qtengine
    darkly-bin
    papirus-folders
    pwvucontrol
)

AUR_SHELL_DEPS=(
    quickshell-git
    qt6-m3shapes-git
    libcava
    python-materialyoucolor
    ttf-rubik-vf
)

AUR_PACKAGES=(
    caelestia-shell
    caelestia-cli
    "${AUR_COMMON[@]}"
)

ensure_yay() {
    if command -v yay >/dev/null 2>&1; then
        return 0
    fi
    echo "==> yay not found; bootstrapping yay-bin from AUR"
    sudo pacman -S --needed --noconfirm base-devel git
    local tmpdir
    tmpdir="$(mktemp -d)"
    trap 'rm -rf "$tmpdir"' RETURN
    git clone https://aur.archlinux.org/yay-bin.git "$tmpdir/yay-bin"
    (cd "$tmpdir/yay-bin" && makepkg -si --noconfirm)
}

install_missing_aur() {
    local pkgs=("$@")
    local missing=()
    for pkg in "${pkgs[@]}"; do
        if ! pacman -Q "$pkg" >/dev/null 2>&1; then
            missing+=("$pkg")
        fi
    done
    if [[ "${#missing[@]}" -gt 0 ]]; then
        ensure_yay
        echo "==> Installing missing AUR packages via yay: ${missing[*]}"
        yay -S --needed --noconfirm "${missing[@]}"
    else
        echo "==> All required AUR packages are already installed"
    fi
}

build_from_forks() {
    echo "==> Installing build dependencies for huuarch-shell and huuarch-cli"
    sudo pacman -S --needed --noconfirm \
        base-devel cmake ninja git aubio libqalculate dart-sass ffmpeg \
        qt6-base qt6-declarative qt6-imageformats qt6-multimedia qt6-shadertools qt6-svg \
        python-build python-installer python-hatch python-hatch-vcs python-pillow

    install_missing_aur "${AUR_SHELL_DEPS[@]}" "${AUR_COMMON[@]}"

    local workdir="$HOME/Projects"
    mkdir -p "$workdir"

    echo "==> Building & installing huuarch-cli from $HUUARCH_CLI_REPO"
    if [[ ! -d "$workdir/huuarch-cli/.git" ]]; then
        git clone "$HUUARCH_CLI_REPO" "$workdir/huuarch-cli"
    fi
    (
        cd "$workdir/huuarch-cli"
        rm -rf dist
        python -m build --wheel --no-isolation
        sudo python -m installer dist/*.whl
    )

    echo "==> Building & installing huuarch-shell from $HUUARCH_SHELL_REPO"
    if [[ ! -d "$workdir/huuarch-shell/.git" ]]; then
        git clone "$HUUARCH_SHELL_REPO" "$workdir/huuarch-shell"
    fi
    (
        cd "$workdir/huuarch-shell"
        cmake -B build -G Ninja \
            -DCMAKE_BUILD_TYPE=Release \
            -DCMAKE_INSTALL_PREFIX=/usr \
            -DCMAKE_INSTALL_SYSCONFDIR=/etc \
            -DDISTRIBUTOR="HuuArch"
        cmake --build build
        sudo cmake --install build
    )
}

if [[ "$SKIP_PACKAGES" == false ]]; then
    ALL_PACMAN=(
        "${PACMAN_HYPRLAND[@]}"
        "${PACMAN_SHELL_SERVICES[@]}"
        "${PACMAN_FCITX5[@]}"
        "${PACMAN_FISH_CLI[@]}"
        "${PACMAN_APPS_THEMING[@]}"
    )
    if command -v lspci >/dev/null 2>&1 && lspci | grep -qiE 'VGA.*Intel|Display.*Intel'; then
        ALL_PACMAN+=("${PACMAN_INTEL_GPU[@]}")
    fi

    echo "==> Installing official Arch packages via pacman"
    sudo pacman -S --needed --noconfirm "${ALL_PACMAN[@]}"

    if [[ "$FROM_FORK" == true ]]; then
        build_from_forks
    else
        install_missing_aur "${AUR_PACKAGES[@]}"
    fi

    echo "==> Enabling core system services"
    sudo systemctl enable --now NetworkManager bluetooth power-profiles-daemon 2>/dev/null || true
fi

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

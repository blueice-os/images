#!/bin/bash

set -ouex pipefail

dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
dir_common="${dir}/common"

VERSION="$(rpm -E %fedora)"
COPR_CHROOT="fedora-${VERSION}-$(uname -m)"

# Load declarative config file:
CONFIG_FILE="${CONFIG_FILE:-${dir}/config.env}"
source "${CONFIG_FILE}"

INSTALL_PKGS=(
    "${BASE_PKGS[@]}"
    "${COPR_PKGS[@]}"
    "${EXTENSION_PKGS[@]/#/gnome-shell-extension-}"
)

PKG_MNGR=(dnf)
INSTALL=("${PKG_MNGR[@]}" -y install)
REMOVE=("${PKG_MNGR[@]}" -y remove)
SWAP=("${PKG_MNGR[@]}" -y swap)

FUSION_REPOS=(
    "https://mirrors.rpmfusion.org/free/fedora/rpmfusion-free-release-${VERSION}.noarch.rpm"
    "https://mirrors.rpmfusion.org/nonfree/fedora/rpmfusion-nonfree-release-${VERSION}.noarch.rpm"
)

COPR_REPOS=(
    atim/starship
    still/netbird
    ublue-os/packages
)

GROUP_PKGS=(
    multimedia
)

GROUP_OPTS=(
    --setopt=install_weak_deps=False
    --exclude=PackageKit-gstreamer-plugin
)

CORE_PKGS=(
    dnf5-plugins
)

BASE_PKGS=(
    mesa-va-drivers-freeworld       # VA-API for AMD
    #intel-media-driver             # VA-API for Intel >= Gen 8
    #libva-intel-driver             # VA-API for Intel <= Gen 8

    fwupd
    lshw
    lm_sensors
    steam-devices
    switcheroo-control

    distrobox
    android-tools
    just
    htop
    nvtop
    fzf
    rclone
    wl-clipboard
    fastfetch

    qemu-kvm-core
    libvirt
    virt-install
    virt-viewer
    virt-manager
    edk2-ovmf
    guestfs-tools

    nautilus-gsconnect

    papirus-icon-theme
    adw-gtk3-theme
    adwaita-fonts-all
)

SWAP_PKGS=(
    "ffmpeg-free ffmpeg"            # Format: "old new"
)

COPR_PKGS=(
    starship
    netbird
    uupd
)

EXTENSION_PKGS=(
    appindicator
    just-perfection
    gsconnect
    caffeine
    dash-to-panel
    ddterm
    freon
    gamemode
    #screen-autorotate
)

RM_PKGS=(
    gnome-software
    gnome-software-rpm-ostree
    gnome-tour
    gnome-classic-session
    gnome-extensions-app
    gnome-shell-extension-apps-menu
    gnome-shell-extension-launch-new-instance
    gnome-shell-extension-places-menu
    gnome-shell-extension-window-list
    #gnome-shell-extension-common
    gnome-browser-connector
    gnome-system-monitor

    fedora-bookmarks
    fedora-chromium-config
    fedora-chromium-config-gnome
    firefox
    firefox-langpacks
)

ENABLE_UNITS=(
    libvirtd.socket
    netbird.service
    uupd.timer
)

MASK_UNITS=(
    bootc-fetch-apply-updates.timer
    rpm-ostreed-automatic.timer
)

if [[ -d /ctx/system_files ]]; then
    cp -avf /ctx/system_files/. /
fi

"${INSTALL[@]}" "${CORE_PKGS[@]}"
"${REMOVE[@]}" "${RM_PKGS[@]}"
"${INSTALL[@]}" "${FUSION_REPOS[@]}"

for pair in "${SWAP_PKGS[@]}"; do
    read -r old new <<< "${pair}"
    "${SWAP[@]}" "${old}" "${new}" --allowerasing
done

"${INSTALL[@]}" "${GROUP_PKGS[@]/#/@}" "${GROUP_OPTS[@]}"

for repo in "${COPR_REPOS[@]}"; do
    "${PKG_MNGR[@]}" -y copr enable "${repo}" "${COPR_CHROOT}"
done

"${INSTALL[@]}" "${INSTALL_PKGS[@]}"

for repo in "${COPR_REPOS[@]}"; do
    "${PKG_MNGR[@]}" -y copr disable "${repo}"
done

systemctl enable "${ENABLE_UNITS[@]}"
systemctl mask "${MASK_UNITS[@]}"

if rpm -q kernel-devel >/dev/null 2>&1; then
    rpm --erase --nodeps kernel-devel
fi

rm -rf /usr/src /usr/share/doc
"${PKG_MNGR[@]}" -y clean all

#!/bin/sh
# Install or check the build dependencies for Discord-Rust-AppImage.
#
# On Arch Linux (pacman) this can install everything. On other distributions it
# only checks what is present and prints what is missing; install those with
# your package manager.
#
# Usage:
#   ./get-dependencies.sh            # check only
#   ./get-dependencies.sh --install  # install via pacman when available
set -eu

INSTALL=0
[ "${1:-}" = "--install" ] && INSTALL=1

# Required to build; appimagetool/quick-sharun/patchelf are downloaded by
# build.sh when missing, but are listed here for distro packages.
REQUIRED="node curl xz zstd"
OPTIONAL="pnpm patchelf squashfs-tools appimagetool"

have() { command -v "$1" >/dev/null 2>&1; }

node_ok() {
    if ! have node; then
        return 1
    fi
    major=$(node -p 'process.versions.node.split(".")[0]' 2>/dev/null || echo 0)
    [ "$major" -ge 24 ]
}

if have pacman; then
    echo "Arch Linux detected (pacman)."
    echo "---------------------------------------------------------------"
    echo "Packages: nodejs npm pnpm curl xz zstd squashfs-tools patchelf"
    if [ "$INSTALL" = 1 ]; then
        if [ "$(id -u)" = 0 ]; then
            pacman -Syu --needed --noconfirm nodejs npm pnpm curl xz zstd squashfs-tools patchelf
        elif have sudo; then
            sudo pacman -Syu --needed --noconfirm nodejs npm pnpm curl xz zstd squashfs-tools patchelf
        else
            echo "Run as root or install manually:" >&2
            echo "  pacman -Syu --needed nodejs npm pnpm curl xz zstd squashfs-tools patchelf" >&2
        fi
    else
        echo "Re-run with --install to install them, or run:"
        echo "  pacman -Syu --needed nodejs npm pnpm curl xz zstd squashfs-tools patchelf"
        echo
        echo "appimagetool is available from the AUR (appimagetool-bin); build.sh"
        echo "downloads a copy automatically when it is not installed."
    fi
else
    echo "Non-Arch system: checking dependencies only."
    echo "---------------------------------------------------------------"
    echo "Install equivalents of: nodejs(>=24) pnpm curl xz zstd squashfs-tools patchelf"
    echo "(Debian/Ubuntu: nodejs npm curl xz-utils zstd squashfs-tools patchelf)"
    echo "(Fedora:       nodejs npm curl xz zstd squashfs-tools patchelf)"
fi

echo
echo "Checking installed tools:"
missing=0
for cmd in $REQUIRED; do
    if have "$cmd"; then
        printf '  [ok]      %s (%s)\n' "$cmd" "$(command -v "$cmd")"
    else
        printf '  [MISSING] %s\n' "$cmd"
        missing=1
    fi
done

if node_ok; then
    printf '  [ok]      node >= 24 (%s)\n' "$(node --version)"
else
    echo "  [MISSING] node >= 24 (found $(node --version 2>/dev/null || echo none))"
    missing=1
fi

for cmd in $OPTIONAL; do
    if have "$cmd"; then
        printf '  [ok]      %s\n' "$cmd"
    else
        printf '  [optional] %s (build.sh downloads it if needed)\n' "$cmd"
    fi
done

if [ "$missing" = 1 ] && [ "$INSTALL" = 0 ]; then
    echo
    echo "Some required tools are missing. Install them and re-run."
    exit 1
fi

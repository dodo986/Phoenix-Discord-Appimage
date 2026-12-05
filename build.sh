#!/bin/sh
# Build a self-contained AppImage of the patched Discord Phoenix (Rust) client.
#
# Environment:
#   ARCH          host architecture (default: uname -m). x86_64/x64/amd64 and
#                 aarch64/arm64 are understood.
#   OUTPUT        output directory (default: ./dist)
#   PHOENIX_DIR   patched Phoenix tree (default: ./.work/phoenix)
#   BUNDLE        1 = bundle system libraries with quick-sharun (default),
#                 0 = minimal AppImage that uses the host's libraries
#   KEEP_WORK     1 = keep .work/ (AppDir and downloads) after the build
set -eu

SCRIPT_DIR=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
cd "$SCRIPT_DIR"

ARCH=${ARCH:-$(uname -m)}
OUTPUT=${OUTPUT:-./dist}
PHOENIX_DIR=${PHOENIX_DIR:-./.work/phoenix}
BUNDLE=${BUNDLE:-1}
KEEP_WORK=${KEEP_WORK:-0}

WORK="$SCRIPT_DIR/.work"
APPDIR="$WORK/AppDir"
TOOLS="$WORK/tools"

case "$ARCH" in
    x86_64 | x64 | amd64)
        PATCH_ARCH=x64
        APPIMAGE_ARCH=x86_64
        TOOL_ARCH=x86_64
        ;;
    aarch64 | arm64)
        PATCH_ARCH=arm64
        APPIMAGE_ARCH=aarch64
        TOOL_ARCH=aarch64
        ;;
    *)
        echo "error: unsupported ARCH '$ARCH' (expected x86_64 or aarch64)" >&2
        exit 1
        ;;
esac

# Resolve OUTPUT relative to the repo root so later `cd`s cannot change it.
case "$OUTPUT" in
    /*) OUTPUT_ABS=$OUTPUT ;;
    *) OUTPUT_ABS="$SCRIPT_DIR/${OUTPUT#./}" ;;
esac

log() { printf '\033[1;32m==>\033[0m %s\n' "$*"; }
warn() { printf '\033[1;33mwarning:\033[0m %s\n' "$*" >&2; }
die() {
    printf '\033[1;31merror:\033[0m %s\n' "$*" >&2
    exit 1
}

download() {
    url=$1
    dest=$2
    if command -v curl >/dev/null 2>&1; then
        curl -fsSL "$url" -o "$dest"
    elif command -v wget >/dev/null 2>&1; then
        wget -qO "$dest" "$url"
    else
        die "need curl or wget to download $url"
    fi
}

# ---------------------------------------------------------------- prerequisites
command -v node >/dev/null 2>&1 || die "Node.js 24 or newer is required but 'node' was not found."
NODE_MAJOR=$(node -p 'process.versions.node.split(".")[0]')
[ "$NODE_MAJOR" -ge 24 ] || die "Node.js 24 or newer is required (found $(node --version))."

mkdir -p "$WORK" "$OUTPUT_ABS"

# ------------------------------------------------------------- 1. patch Phoenix
if [ ! -f "$PHOENIX_DIR/bin/DiscordDevelopment" ]; then
    log "Patching Discord Phoenix for linux/$PATCH_ARCH into $PHOENIX_DIR"
    # The patcher refuses to write into an existing directory, so clear a
    # partial tree from a previous failed run.
    if [ -e "$PHOENIX_DIR" ]; then
        rm -rf "$PHOENIX_DIR"
    fi
    mkdir -p "$(dirname "$PHOENIX_DIR")"
    node scripts/patchDesktop.ts --platform linux --architecture "$PATCH_ARCH" --output "$PHOENIX_DIR"
else
    log "Using existing patched tree at $PHOENIX_DIR"
fi

# ------------------------------------------------------------- 2. assemble AppDir
assemble_appdir() {
    log "Assembling AppDir at $APPDIR"
    rm -rf "$APPDIR"
    mkdir -p "$APPDIR"
    cp -a "$PHOENIX_DIR"/. "$APPDIR"/
    chmod +x "$APPDIR/bin/DiscordDevelopment"
    if [ -f "$APPDIR/DiscordDevelopment" ]; then
        chmod +x "$APPDIR/DiscordDevelopment"
    fi
}

assemble_appdir

# ------------------------------------------------------------- 3. AppDir metadata
write_metadata() {
    log "Writing AppRun, desktop entry, icon and wrapper"

    # quick-sharun may leave its own AppRun.sh behind; we do not use it.
    rm -f "$APPDIR/AppRun.sh"

    cat >"$APPDIR/AppRun" <<'EOF'
#!/bin/sh
set -e
APPDIR=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)

# Neutralise the updater's AppImage self-replace path.
unset APPIMAGE APPIMAGE_EXTRACT_AND_RUN

export SHARUN_DIR="${SHARUN_DIR:-$APPDIR/shared}"
if [ -f "$APPDIR/.env" ]; then
    # shellcheck disable=SC1091
    . "$APPDIR/.env"
fi

export PATH="$APPDIR/bin:$APPDIR/shared/bin:${PATH:-/usr/bin:/bin}"

libs=""
for d in "$APPDIR/usr/lib" "$APPDIR/usr/lib64" "$APPDIR/lib"; do
    if [ -d "$d" ]; then
        libs="${libs:+$libs:}$d"
    fi
done
if [ -n "$libs" ]; then
    export LD_LIBRARY_PATH="$libs${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
fi

exec "$APPDIR/bin/DiscordDevelopment" "$@"
EOF
    chmod +x "$APPDIR/AppRun"

    cat >"$APPDIR/com.discord.libdiscord.desktop" <<'EOF'
[Desktop Entry]
Type=Application
Name=Discord (Rust / Phoenix)
Exec=AppRun %u
Icon=com.discord.libdiscord
Categories=Network;InstantMessaging;
Terminal=false
StartupWMClass=DiscordDevelopment
EOF

    icon=""
    for size in 512x512 256x256; do
        candidate="$APPDIR/share/icons/hicolor/$size/apps/com.discord.libdiscord.png"
        if [ -f "$candidate" ]; then
            icon=$candidate
            break
        fi
    done
    [ -n "$icon" ] || die "no com.discord.libdiscord.png icon found in the patched tree"
    cp "$icon" "$APPDIR/com.discord.libdiscord.png"
    cp "$icon" "$APPDIR/.DirIcon"

    # The upstream desktop entry calls `discord-phoenix`; make it resolvable.
    cat >"$APPDIR/bin/discord-phoenix" <<'EOF'
#!/bin/sh
exec "$(dirname "$0")/DiscordDevelopment" "$@"
EOF
    chmod +x "$APPDIR/bin/discord-phoenix"
}

write_metadata

# ------------------------------------------------------------- 4. package
ensure_patchelf() {
    if command -v patchelf >/dev/null 2>&1; then
        return 0
    fi
    if [ -x "$TOOLS/patchelf/bin/patchelf" ]; then
        PATH="$TOOLS/patchelf/bin:$PATH"
        export PATH
        return 0
    fi
    log "Fetching patchelf (required by quick-sharun)"
    mkdir -p "$TOOLS/patchelf"
    download "https://github.com/NixOS/patchelf/releases/download/0.19.3/patchelf-0.19.3-$TOOL_ARCH.tar.gz" \
        "$TOOLS/patchelf.tar.gz"
    tar -xzf "$TOOLS/patchelf.tar.gz" -C "$TOOLS/patchelf"
    [ -x "$TOOLS/patchelf/bin/patchelf" ] || die "could not unpack patchelf"
    PATH="$TOOLS/patchelf/bin:$PATH"
    export PATH
}

find_appimagetool() {
    if command -v appimagetool >/dev/null 2>&1; then
        APPIMAGETOOL=$(command -v appimagetool)
        APPIMAGETOOL_IS_APPIMAGE=0
        return 0
    fi
    mkdir -p "$TOOLS"
    APPIMAGETOOL="$TOOLS/appimagetool-$APPIMAGE_ARCH.AppImage"
    if [ ! -x "$APPIMAGETOOL" ]; then
        log "Downloading appimagetool for $APPIMAGE_ARCH"
        download "https://github.com/AppImage/appimagetool/releases/download/continuous/appimagetool-$APPIMAGE_ARCH.AppImage" \
            "$APPIMAGETOOL"
        chmod +x "$APPIMAGETOOL"
    fi
    APPIMAGETOOL_IS_APPIMAGE=1
}

package_appdir() {
    find_appimagetool
    artifact="$OUTPUT_ABS/Discord-Rust-$APPIMAGE_ARCH.AppImage"
    rm -f "$artifact"
    log "Packaging $artifact"
    if [ "$APPIMAGETOOL_IS_APPIMAGE" = 1 ] || [ ! -e /dev/fuse ]; then
        APPIMAGE_EXTRACT_AND_RUN=1 ARCH="$APPIMAGE_ARCH" \
            "$APPIMAGETOOL" --no-appstream "$APPDIR" "$artifact"
    else
        ARCH="$APPIMAGE_ARCH" "$APPIMAGETOOL" --no-appstream "$APPDIR" "$artifact"
    fi
    [ -f "$artifact" ] || die "appimagetool did not produce $artifact"
}

if [ "$BUNDLE" = 1 ]; then
    log "Bundling system libraries with quick-sharun"
    mkdir -p "$TOOLS"
    QUICK_SHARUN="$TOOLS/quick-sharun"
    if [ ! -x "$QUICK_SHARUN" ]; then
        download "https://raw.githubusercontent.com/pkgforge-dev/Anylinux-AppImages/main/useful-tools/quick-sharun.sh" \
            "$QUICK_SHARUN"
        chmod +x "$QUICK_SHARUN"
    fi
    ensure_patchelf

    if ( cd "$WORK" && APPDIR="$APPDIR" OUTPATH="$OUTPUT_ABS" ARCH="$APPIMAGE_ARCH" \
        APPIMAGE_ARCH="$APPIMAGE_ARCH" MAIN_BIN=DiscordDevelopment \
        sh "$QUICK_SHARUN" "$APPDIR/bin/DiscordDevelopment" ); then
        # quick-sharun replaces AppRun; put ours back before packaging.
        write_metadata
        package_appdir
    else
        warn "quick-sharun dependency bundling failed; falling back to BUNDLE=0 (host libraries)."
        # Discard whatever partial deployment quick-sharun left behind.
        assemble_appdir
        write_metadata
        BUNDLE=0
    fi
fi

if [ "$BUNDLE" = 0 ]; then
    package_appdir
fi

# ------------------------------------------------------------- report
ARTIFACT="$OUTPUT_ABS/Discord-Rust-$APPIMAGE_ARCH.AppImage"
[ -f "$ARTIFACT" ] || die "build did not produce an AppImage"

if [ "$KEEP_WORK" != 1 ]; then
    rm -rf "$WORK"
fi

log "Built $ARTIFACT"
ls -lh "$ARTIFACT"
if command -v sha256sum >/dev/null 2>&1; then
    sha256sum "$ARTIFACT"
fi

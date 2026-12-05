# Discord Rust AppImage

A patched **Discord Phoenix** (Discord's Rust rewrite of the desktop client)
packaged as a portable AppImage. Clone it, run `./build.sh`, and get
`dist/Discord-Rust-<arch>.AppImage` that contains the patched client and (by
default) the libraries it needs.

This repository merges two projects:

- [Vendicated/DiscordPhoenixPatcher](https://github.com/Vendicated/DiscordPhoenixPatcher)
  — downloads Discord's Phoenix build and patches the host binary.
- [pkgforge-dev/Discord-AppImage](https://github.com/pkgforge-dev/Discord-AppImage)
  — the AppImage packaging approach.

The patcher sources are vendored under `scripts/` and `src/lib/` with their
relative imports preserved, so no sibling checkout and no npm dependencies are
needed at build time.

## Build

Requirements: Linux x86_64 or aarch64, Node.js 24+ (Node 26 runs the
TypeScript directly), `curl`/`wget`, `tar`, `xz`, and `appimagetool` (downloaded
automatically if missing). `patchelf` is downloaded automatically when bundling.

```sh
./build.sh
```

The result is written to `dist/Discord-Rust-x86_64.AppImage` (or
`aarch64`). Make it executable if your tooling stripped the bit, then run it:

```sh
chmod +x dist/Discord-Rust-*.AppImage
./dist/Discord-Rust-x86_64.AppImage
```

### Environment variables

| Variable      | Default            | Meaning                                                        |
| ------------- | ------------------ | -------------------------------------------------------------- |
| `ARCH`        | `uname -m`         | Target architecture: `x86_64`/`x64` or `aarch64`/`arm64`.      |
| `OUTPUT`      | `./dist`           | Directory for the finished AppImage.                           |
| `PHOENIX_DIR` | `./.work/phoenix`  | Where the patched Phoenix tree is downloaded/extracted.        |
| `BUNDLE`      | `1`                | `1` bundles system libs with quick-sharun; `0` uses host libs. |
| `KEEP_WORK`   | `0`                | `1` keeps `.work/` (AppDir, downloads) after the build.        |

Examples:

```sh
BUNDLE=0 ./build.sh                 # small AppImage, relies on host libraries
KEEP_WORK=1 ./build.sh              # keep the staged AppDir for inspection
OUTPUT=/tmp/out ./build.sh          # write somewhere else
```

`./get-dependencies.sh` checks the toolchain (and on Arch can install it with
`--install`).

## What the patch does

Discord's Phoenix builds show an account-access gate that blocks the client from
starting. The patcher downloads the official build, verifies its SHA-256 against
Discord's manifest, and rewrites the native host binary to bypass that gate. It
does **not** add mods: apart from the gate bypass the build is the official
Discord release.

## Caveats

- **Updater:** the client has an AppImage self-replace path. `AppRun` unsets
  `APPIMAGE` and `APPIMAGE_EXTRACT_AND_RUN`, which neutralises it in testing.
- **Read-only mount:** the AppImage is mounted read-only. The client writes only
  to `~/.local/share/discord-phoenix` and `~/.local/state/discord-phoenix`, so
  this is fine.
- **Size:** the unpacked tree is about 900 MB; the AppImage is several hundred
  MB. `BUNDLE=1` is larger but portable across distributions; `BUNDLE=0` is
  smaller but needs the host to provide the shared libraries.
- **Unofficial:** this is not affiliated with, endorsed by, or supported by
  Discord Inc. Use at your own risk.

## Layout

```
build.sh                 # patch + assemble + package
get-dependencies.sh      # toolchain check/install
scripts/                 # vendored patcher entry points
src/lib/                 # vendored patcher library code
.github/workflows/       # CI build + release
LICENSES/                # upstream licenses
THIRD_PARTY_NOTICES.md   # attribution
```

## Credits and license

- Patcher: [Vendicated/DiscordPhoenixPatcher](https://github.com/Vendicated/DiscordPhoenixPatcher), ISC.
- Packaging: [pkgforge-dev/Discord-AppImage](https://github.com/pkgforge-dev/Discord-AppImage), MIT.
- Discord and the Discord logo are trademarks of Discord Inc.

See `THIRD_PARTY_NOTICES.md` and `LICENSES/` for details.

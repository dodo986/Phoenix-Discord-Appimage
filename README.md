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

The result is written to `dist/Discord-Rust-<version>-x86_64.AppImage` (or
`aarch64`), with a version-independent `dist/Discord-Rust-x86_64.AppImage`
hardlink alongside it. The version is Discord's current Phoenix host version.
Make it executable if your tooling stripped the bit, then run it:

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
| `UPDATE`      | `1`                | `1` checks Discord's manifest and re-patches on a new version; `0` reuses the cached tree. |

Examples:

```sh
BUNDLE=0 ./build.sh                 # small AppImage, relies on host libraries
UPDATE=0 KEEP_WORK=1 ./build.sh     # offline rebuild from the cached tree
OUTPUT=/tmp/out ./build.sh          # write somewhere else
```

`./get-dependencies.sh` checks the toolchain (and on Arch can install it with
`--install`).

## Keeping up to date

`build.sh` asks Discord's Phoenix manifest which version it is serving, records
it in `$PHOENIX_DIR/.phoenix-version`, and re-patches automatically when that
version changes. A fresh checkout therefore always builds the current client.
The detected version is also written to `dist/VERSION`, appended to the AppImage
as `X-AppImage-Version`, and used in the artifact name.

- Local: just run `./build.sh` again. Set `UPDATE=0` to skip the network check
  and reuse the cached tree.
- CI: `.github/workflows/appimage.yml` runs daily on a schedule (and on pushes),
  so a new Phoenix release is rebuilt without a repo change. Releases are tagged
  `phoenix-<version>`.
- If Discord changes the binary layout, the scheduled build fails loudly and the
  vendored patcher may need updating.

## What the patch does

Discord's Phoenix builds show an account-access gate that blocks the client from
starting. The patcher downloads the official build, verifies its SHA-256 against
Discord's manifest, and rewrites the native host binary to bypass that gate. It
does **not** add mods: apart from the gate bypass the build is the official
Discord release. It follows Discord's development channel, which is currently
the only channel serving Phoenix.

## Caveats

- **Updater:** the client has an AppImage self-replace path. `AppRun` unsets
  `APPIMAGE` and `APPIMAGE_EXTRACT_AND_RUN`, which neutralises it in testing.
- **Read-only mount:** the AppImage is mounted read-only. The client writes only
  to `~/.local/share/discord-phoenix` and `~/.local/state/discord-phoenix`, so
  this is fine.
- **Size:** the unpacked tree is about 940 MB; `BUNDLE=1` produces a roughly
  1 GB AppImage that is portable across distributions, while `BUNDLE=0` is about
  370 MB but needs the host to provide the shared libraries.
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

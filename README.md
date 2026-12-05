# Phoenix Discord AppImage

An unofficial, ready-to-run AppImage of **Discord Phoenix**, Discord's Rust
desktop client, with the account-access gate patched out.

Build it yourself with one command. The build downloads the official client from
Discord, applies the patch locally, and packages the result as a portable
AppImage.

## Disclaimer

This project is unofficial. It is **not affiliated with, endorsed by, sponsored
by, or supported by Discord Inc., Vendicated, pkgforge-dev, or anyone else.**

No leaked, stolen, or private information or code is used or distributed by this
project. The build downloads the official Phoenix distribution that Discord
publicly serves from its own CDN, verifies it against the SHA-256 in Discord's
public manifest, and applies a local binary patch. No Discord source code is
included in this repository; the only code here is the open-source patcher and
packaging logic credited below.

"Discord" and the Discord logo are trademarks of Discord Inc. All rights belong
to their respective owners. Use at your own risk.

## What this is

Discord Phoenix is the Rust rewrite of Discord's desktop app. Development builds
show an account-access gate that stops the client from starting. This project:

- downloads the current official Phoenix build from Discord,
- verifies its SHA-256,
- patches the host binary to bypass that gate — no mods, no extra features,
- packages the result as an AppImage.

## Requirements

- Linux x86_64 (the scripts also support aarch64)
- Node.js 24 or newer
- `curl` or `wget`, `tar`, `xz`
- FUSE to run the AppImage (or run it with `--appimage-extract-and-run`)

`appimagetool` and `patchelf` are downloaded automatically if they are missing.

## Build

```sh
git clone https://github.com/dodo986/Phoenix-Discord-Appimage.git
cd Phoenix-Discord-Appimage
./build.sh
```

The AppImage is written to `dist/` as
`Discord-Rust-<version>-x86_64.AppImage`, with a stable
`dist/Discord-Rust-x86_64.AppImage` link alongside it.

```sh
chmod +x dist/Discord-Rust-*.AppImage
./dist/Discord-Rust-x86_64.AppImage
```

The first build downloads a few hundred MB and takes a couple of minutes. The
finished AppImage is about 1 GB because it bundles the libraries it needs.

### Options

```sh
BUNDLE=0 ./build.sh      # smaller (~370 MB), uses your system libraries
UPDATE=0 ./build.sh      # reuse the cached patched build, skip the version check
OUTPUT=/path ./build.sh  # write the AppImage somewhere else
```

Run `./get-dependencies.sh` to check the toolchain (on Arch, add `--install`).

## Staying current

Each build asks Discord which Phoenix version it is serving and rebuilds
automatically when that version changes. A GitHub Actions workflow runs daily,
but the scheduled run only checks the current Phoenix version: it builds and
releases only when that version has no `phoenix-<version>` release yet. Pushes to
`main` and manual runs always build, since the code itself may have changed.

## Good to know

- The client stores its data in `~/.local/share/discord-phoenix` and
  `~/.local/state/discord-phoenix`; the AppImage itself stays read-only.
- The client's built-in AppImage self-updater is disabled.
- Phoenix is currently served on Discord's development channel.
- If Discord changes the binary layout, the build fails loudly and the patcher
  may need an update.

## Credits

- Patcher: [Vendicated/DiscordPhoenixPatcher](https://github.com/Vendicated/DiscordPhoenixPatcher) (ISC)
- Packaging: [pkgforge-dev/Discord-AppImage](https://github.com/pkgforge-dev/Discord-AppImage) (MIT)
- Discord Phoenix: Discord Inc.

See `THIRD_PARTY_NOTICES.md` and `LICENSES/` for details.

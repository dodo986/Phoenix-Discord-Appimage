# Third-party notices

This repository combines two upstream projects. Their code is vendored here so
the build is self-contained; neither sibling checkout is needed at build time.

## DiscordPhoenixPatcher

- Upstream: https://github.com/Vendicated/DiscordPhoenixPatcher
- Author: Vendicated and contributors
- License: ISC (see `LICENSES/ISC-DiscordPhoenixPatcher.txt`)
- Used for: the vendored TypeScript patcher under `scripts/` and `src/lib/`.
  It downloads Discord's Phoenix desktop distribution and patches the host
  binary to remove the account-access gate.

## Discord-AppImage

- Upstream: https://github.com/pkgforge-dev/Discord-AppImage
- Author: Package Forge (Dev) and contributors
- License: MIT (see `LICENSES/MIT-Discord-AppImage.txt`)
- Used for: the AppImage packaging approach (`build.sh`, `get-dependencies.sh`,
  the GitHub Actions workflow).

## Discord

This project downloads and repackages an official Discord build. It is not
affiliated with, endorsed by, or supported by Discord Inc. "Discord" and the
Discord logo are trademarks of Discord Inc. The downloaded client remains
subject to Discord's own terms and the notices shipped inside the build
(`share/doc/discord-phoenix/ThirdPartyNotices.html`).

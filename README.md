# packages

[![Publish](https://github.com/DevYukine/packages/actions/workflows/publish.yml/badge.svg)](https://github.com/DevYukine/packages/actions/workflows/publish.yml)
[![Sponsor](https://img.shields.io/badge/Sponsor-DevYukine-EA4AAA?logo=githubsponsors&logoColor=white)](https://github.com/sponsors/DevYukine)

Scoop bucket and Flatpak repo for software by DevYukine.

[Packages](#packages) · [Scoop](#scoop) · [Flatpak](#flatpak)

## Packages

| Package | Scoop (Windows) | Flatpak (Linux) |
|---|---|---|
| [rom-converto](https://github.com/DevYukine/rom-converto) command line tool | `rom-converto` | |
| [rom-converto](https://github.com/DevYukine/rom-converto) desktop app | `rom-converto-gui` | `io.github.devyukine.rom-converto` |

## Scoop

Add the bucket once:

```powershell
scoop bucket add devyukine https://github.com/DevYukine/packages
```

Then install what you need:

```powershell
scoop install devyukine/rom-converto       # command line tool
scoop install devyukine/rom-converto-gui   # desktop app
```

Update with `scoop update rom-converto-gui` (or `scoop update *` for all apps), and remove with `scoop uninstall rom-converto-gui`. Close an app before you update it.

## Flatpak

Install an app from its `.flatpakref` link. The first install also adds the `devyukine` remote, so later updates come through it.

```sh
flatpak install --user https://devyukine.github.io/packages/rom-converto.flatpakref
```

Update with `flatpak update`, and remove with `flatpak uninstall --user io.github.devyukine.rom-converto`.

`--user` installs without `sudo`, which also suits a Steam Deck. rom-converto can read your home folder and removable drives (`/media`, `/run/media`, `/mnt`). The repo is signed and holds the latest release of each app.

## How updates arrive

A new release of a listed project starts the [publish](.github/workflows/publish.yml) workflow. It updates the manifests from the release checksums, commits them, then rebuilds the Flatpak repo for x86_64 and aarch64 and deploys it to GitHub Pages. See [Maintaining](docs/maintaining.md) for the setup.

## Contributing

Open an issue before a large change. Use [Conventional Commits](https://www.conventionalcommits.org/) for commit messages.

## License

[MIT](LICENSE)

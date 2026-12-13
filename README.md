# packages

[![Publish](https://github.com/DevYukine/packages/actions/workflows/publish.yml/badge.svg)](https://github.com/DevYukine/packages/actions/workflows/publish.yml)
[![Latest release](https://img.shields.io/github/v/release/DevYukine/rom-converto)](https://github.com/DevYukine/rom-converto/releases/latest)
[![Sponsor](https://img.shields.io/badge/Sponsor-DevYukine-EA4AAA?logo=githubsponsors&logoColor=white)](https://github.com/sponsors/DevYukine)

A Scoop bucket, a Flatpak repo and AUR packages for rom-converto, plus automated winget submissions.

[Scoop](#scoop) · [Flatpak](#flatpak) · [AUR](#aur) · [winget](#winget) · [Maintaining](#maintaining) · [rom-converto](https://github.com/DevYukine/rom-converto)

## Scoop

```powershell
scoop bucket add devyukine https://github.com/DevYukine/packages
scoop install devyukine/rom-converto       # command line
scoop install devyukine/rom-converto-gui   # desktop app
```

## Flatpak

[Install rom-converto](https://devyukine.github.io/packages/rom-converto.flatpakref) with one click, or run:

```sh
flatpak install --user https://devyukine.github.io/packages/rom-converto.flatpakref
```

Or add the remote first:

```sh
flatpak remote-add --user --if-not-exists devyukine https://devyukine.github.io/packages/devyukine.flatpakrepo
flatpak install --user devyukine io.github.devyukine.rom-converto
```

`--user` avoids sudo, which is handy on a Steam Deck. The app can read your home folder, `/media`, `/run/media` and `/mnt`, so SD cards work.

## AUR

```sh
yay -S rom-converto-bin        # desktop app (paru -S works too)
yay -S rom-converto-cli-bin    # command line
```

The desktop package repackages the release .deb. The command line package installs the static musl binary as `rom-converto`. Both support x86_64 and aarch64.

## winget

```powershell
winget install DevYukine.RomConverto       # desktop app (installer)
winget install DevYukine.RomConverto.CLI   # command line (portable)
```

## Maintaining

When rom-converto publishes a release, its workflow sends a `rom-converto-release` event with the tag. `publish.yml` updates the manifests from the release `SHA256SUMS`, commits to `main`, rebuilds the Flatpak repo for x86_64 and aarch64, deploys it to GitHub Pages, pushes the AUR packages and submits the winget updates. It only publishes when the manifests changed. Run the workflow by hand to republish a tag.

Setup:

- Set Settings, Pages, Source to **GitHub Actions**.
- Create the environments `github-pages`, `winget` and `aur`, and restrict all three to the `main` branch (Settings, Environments, Deployment branches).
- Add the environment secret `FLATPAK_GPG_PRIVATE_KEY` to `github-pages` (ASCII-armored private key, no passphrase).
- Add the environment secret `WINGET_TOKEN` to `winget` and the repository variable `WINGET_ENABLED=true`.
- Create `WINGET_TOKEN` on a dedicated bot account that owns only the winget-pkgs fork. Use a classic PAT with `public_repo`. A leaked token then cannot push to DevYukine's repos.
- Fork [microsoft/winget-pkgs](https://github.com/microsoft/winget-pkgs) to that bot account.
- Submit the first version of each winget package by hand with `komac new`. The automation only updates existing packages.
- Register an AUR account and add the public SSH key to it (Account, SSH Public Key). Store the private key as the environment secret `AUR_SSH_PRIVATE_KEY` in `aur` and set the repository variable `AUR_ENABLED=true`. Pushing to a new AUR package name creates it.
- In rom-converto, send `repository_dispatch` with `event_type: rom-converto-release` and `client_payload.tag` to `DevYukine/packages` after the assets are uploaded.

Make the GPG key:

```sh
cat > key.conf <<'EOF'
%no-protection
Key-Type: RSA
Key-Length: 4096
Name-Real: devyukine flatpak repo
Expire-Date: 0
%commit
EOF
gpg --batch --generate-key key.conf
gpg --armor --export-secret-keys "devyukine flatpak repo" > private.asc   # paste into the secret
```

The Flatpak repo only holds the latest release.

## Contributing

Open an issue before a large change. Use [Conventional Commits](https://www.conventionalcommits.org/) for commit messages.

## License

[MIT](LICENSE)

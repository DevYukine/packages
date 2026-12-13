# Maintaining

## Release flow

When rom-converto publishes a release, its workflow sends a `rom-converto-release` event with the tag. `publish.yml` then:

1. Updates the manifests from the release `SHA256SUMS` and commits to `main`.
2. Rebuilds the Flatpak repo for x86_64 and aarch64, signs it, and deploys it to GitHub Pages.

It only publishes when the manifests changed. Run the workflow by hand to republish a tag.

## Setup

- Settings, Pages, Source is **GitHub Actions**.
- The environment `github-pages` is restricted to the `main` branch and holds the secret `FLATPAK_GPG_PRIVATE_KEY` (ASCII-armored private key, no passphrase).
- rom-converto holds `PACKAGES_DISPATCH_TOKEN`, a fine-grained token with Contents write access to this repo and `DevYukine/homebrew-tap`.

Make a new GPG key:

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

A new key changes the repo signature, so existing users must reinstall from the `.flatpakref`.

## Not enabled yet

`publish.yml` also has AUR and winget jobs. They stay off until these steps are done.

AUR (`aur/`):

- Register an AUR account and add the deploy public key under Account, SSH Public Key.
- The private key is the secret `AUR_SSH_PRIVATE_KEY` in the environment `aur`.
- Set the repository variable `AUR_ENABLED=true`. Pushing to a new AUR package name creates it.

winget:

- Create a bot GitHub account and fork [microsoft/winget-pkgs](https://github.com/microsoft/winget-pkgs) to it.
- Add a classic token with `public_repo` from that account as the secret `WINGET_TOKEN` in the environment `winget`. A leaked token then cannot push to DevYukine's repos.
- Submit the first version of each package by hand with `komac new`. The automation only updates existing packages.
- Set the repository variable `WINGET_ENABLED=true`.

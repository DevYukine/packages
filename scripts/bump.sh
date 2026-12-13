#!/usr/bin/env bash
# Usage: bump.sh <tag> <path to SHA256SUMS>
# Rewrites the Scoop manifests, the Flatpak manifest, the AppStream release list and the AUR packages for <tag>.
# RELEASE_DATE (YYYY-MM-DD) skips the gh lookup.
# LICENSE_FILE skips the download of the tagged LICENSE and hashes that file instead.
set -euo pipefail

if [ "$#" -ne 2 ]; then
  echo "usage: $0 <tag> <SHA256SUMS path>" >&2
  exit 2
fi

tag=$1
sums=$2
upstream=DevYukine/rom-converto

[[ $tag =~ ^v[0-9]+\.[0-9]+\.[0-9]+$ ]] || { echo "bad tag: $tag" >&2; exit 2; }
[ -f "$sums" ] || { echo "no such file: $sums" >&2; exit 2; }
version=${tag#v}

root=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
base="https://github.com/$upstream/releases/download/$tag"
flatpak_dir="$root/flatpak"
aur_dir="$root/aur"
app_id=io.github.devyukine.rom-converto

current=$(jq -r .version "$root/bucket/rom-converto.json")
if [ "$version" != "$current" ] && [ "$(printf '%s\n%s\n' "$version" "$current" | sort -V | head -n1)" = "$version" ]; then
  echo "refusing to downgrade from $current to $version" >&2
  exit 1
fi

sum_of() {
  local name=$1 hash
  hash=$(awk -v n="$name" '$2 == n || $2 == "*" n { print $1 }' "$sums")
  if ! [[ $hash =~ ^[0-9a-f]{64}$ ]]; then
    echo "missing or invalid SHA256SUMS entry for $name" >&2
    exit 1
  fi
  printf '%s' "$hash"
}

cli_exe=rom-converto-cli-windows-x64.exe
gui_exe=rom-converto-gui-windows-x64.exe
deb_x64=rom-converto-gui-linux-x64.deb
deb_arm64=rom-converto-gui-linux-arm64.deb
musl_x64=rom-converto-cli-linux-x64-musl
musl_arm64=rom-converto-cli-linux-arm64-musl

cli_sum=$(sum_of "$cli_exe")
gui_sum=$(sum_of "$gui_exe")
x64_sum=$(sum_of "$deb_x64")
arm64_sum=$(sum_of "$deb_arm64")
musl_x64_sum=$(sum_of "$musl_x64")
musl_arm64_sum=$(sum_of "$musl_arm64")
sum_of rom-converto-gui-windows-x64-setup.exe >/dev/null

date=${RELEASE_DATE:-$(gh release view "$tag" -R "$upstream" --json publishedAt --jq '.publishedAt[:10]')}
[[ $date =~ ^[0-9]{4}-[0-9]{2}-[0-9]{2}$ ]] || { echo "bad release date: $date" >&2; exit 1; }

# Same URL the PKGBUILDs download, so the hash always matches what makepkg fetches.
license_url="https://raw.githubusercontent.com/$upstream/$tag/LICENSE"
license_tmp=$(mktemp)
trap 'rm -f "$license_tmp"' EXIT
if [ -n "${LICENSE_FILE:-}" ]; then
  [ -f "$LICENSE_FILE" ] || { echo "no such file: $LICENSE_FILE" >&2; exit 2; }
  cp "$LICENSE_FILE" "$license_tmp"
else
  curl -fsSL --proto '=https' --tlsv1.2 --retry 3 --max-time 60 -o "$license_tmp" "$license_url"
fi
[ -s "$license_tmp" ] || { echo "empty LICENSE for $tag" >&2; exit 1; }
if command -v sha256sum >/dev/null 2>&1; then
  license_sum=$(sha256sum "$license_tmp" | awk '{ print $1 }')
else
  license_sum=$(shasum -a 256 "$license_tmp" | awk '{ print $1 }')
fi

update_bucket() {
  local file=$1 asset=$2 target=$3 hash=$4 tmp
  tmp=$(mktemp)
  jq --indent 4 --arg v "$version" --arg u "$base/$asset#/$target" --arg h "$hash" \
    '.version = $v | .architecture."64bit".url = $u | .architecture."64bit".hash = $h' \
    "$file" > "$tmp"
  cat "$tmp" > "$file"
  rm -f "$tmp"
}

update_bucket "$root/bucket/rom-converto.json" "$cli_exe" rom-converto.exe "$cli_sum"
update_bucket "$root/bucket/rom-converto-gui.json" "$gui_exe" rom-converto-gui.exe "$gui_sum"

manifest="$flatpak_dir/$app_id.yml"
tmp=$(mktemp)
awk -v base="$base" -v xd="$deb_x64" -v xs="$x64_sum" -v ad="$deb_arm64" -v as="$arm64_sum" '
  /^ *url: .*\/rom-converto-gui-linux-(x64|arm64)\.deb$/ {
    name = (index($0, "-" "x64.deb") ? xd : ad)
    sub(/url: .*/, "url: " base "/" name)
    want = (name == xd ? xs : as)
    pending = 1
    print
    next
  }
  pending && /^ *sha256: / {
    sub(/sha256: .*/, "sha256: " want)
    pending = 0
  }
  { print }
  END { if (pending) exit 1 }
' "$manifest" > "$tmp"
cat "$tmp" > "$manifest"
rm -f "$tmp"

metainfo="$flatpak_dir/$app_id.metainfo.xml"
entry="    <release version=\"$version\" date=\"$date\"/>"
tmp=$(mktemp)
if grep -q "<release version=\"$version\"" "$metainfo"; then
  awk -v v="$version" -v e="$entry" 'index($0, "<release version=\"" v "\"") { print e; next } { print }' "$metainfo" > "$tmp"
else
  awk -v e="$entry" '{ print } /<releases>/ { print e }' "$metainfo" > "$tmp"
fi
cat "$tmp" > "$metainfo"
rm -f "$tmp"

# Replaces the whole "name=..." line of a PKGBUILD.
set_var() {
  local file=$1 name=$2 value=$3 tmp
  tmp=$(mktemp)
  if ! awk -v n="$name" -v v="$value" 'index($0, n "=") == 1 { print n "=" v; found = 1; next } { print } END { if (!found) exit 1 }' "$file" > "$tmp"; then
    rm -f "$tmp"
    echo "no $name= line in $file" >&2
    exit 1
  fi
  cat "$tmp" > "$file"
  rm -f "$tmp"
}

# Mirrors the field order of makepkg --printsrcinfo for the fields these PKGBUILDs use.
# shellcheck disable=SC2154 # the sourced PKGBUILD defines the variables
srcinfo_fallback() {
  (
    cd "$1"
    # shellcheck source=/dev/null
    source ./PKGBUILD
    field() {
      local key=$1 value
      shift
      for value in "$@"; do
        printf '\t%s = %s\n' "$key" "$value"
      done
    }
    echo "pkgbase = $pkgname"
    field pkgdesc "$pkgdesc"
    field pkgver "$pkgver"
    field pkgrel "$pkgrel"
    field url "$url"
    field arch "${arch[@]}"
    field license "${license[@]}"
    field depends ${depends[@]+"${depends[@]}"}
    field provides ${provides[@]+"${provides[@]}"}
    field conflicts ${conflicts[@]+"${conflicts[@]}"}
    field noextract ${noextract[@]+"${noextract[@]}"}
    field options ${options[@]+"${options[@]}"}
    field source "${source[@]}"
    field sha256sums "${sha256sums[@]}"
    local a ref
    for a in "${arch[@]}"; do
      ref="source_${a}[@]"
      field "source_$a" "${!ref}"
      ref="sha256sums_${a}[@]"
      field "sha256sums_$a" "${!ref}"
    done
    printf '\npkgname = %s\n' "$pkgname"
  )
}

write_srcinfo() {
  local dir=$1 tmp
  tmp=$(mktemp)
  # makepkg refuses to run as root, and is missing off Arch.
  if command -v makepkg >/dev/null 2>&1 && [ "$(id -u)" -ne 0 ]; then
    (cd "$dir" && makepkg --printsrcinfo) > "$tmp"
  else
    srcinfo_fallback "$dir" > "$tmp"
  fi
  cat "$tmp" > "$dir/.SRCINFO"
  rm -f "$tmp"
}

update_aur() {
  local dir=$1 x64=$2 arm64=$3 old
  old=$(sed -n 's/^pkgver=//p' "$dir/PKGBUILD")
  if [ "$old" != "$version" ]; then
    set_var "$dir/PKGBUILD" pkgver "$version"
    set_var "$dir/PKGBUILD" pkgrel 1
  fi
  set_var "$dir/PKGBUILD" sha256sums "('$license_sum')"
  set_var "$dir/PKGBUILD" sha256sums_x86_64 "('$x64')"
  set_var "$dir/PKGBUILD" sha256sums_aarch64 "('$arm64')"
  write_srcinfo "$dir"
}

update_aur "$aur_dir/rom-converto-bin" "$x64_sum" "$arm64_sum"
update_aur "$aur_dir/rom-converto-cli-bin" "$musl_x64_sum" "$musl_arm64_sum"

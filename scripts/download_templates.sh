#!/bin/bash
set -e

dir=$(pwd -P)
_override_repo="${CSOUND_DISTRHO_REPO:-}"
_override_version="${CSOUND_DISTRHO_VERSION:-}"

if [ -f "$dir/.env" ]; then
    set -a
    # shellcheck disable=SC1091
    source "$dir/.env"
    set +a
fi

REPO="${_override_repo:-${CSOUND_DISTRHO_REPO:-nonameentername/csound-distrho}}"
VERSION="${_override_version:-${CSOUND_DISTRHO_VERSION:?CSOUND_DISTRHO_VERSION must be set in .env or environment}}"
PLATFORMS="${1:-linux macos windows}"

tmp_dir=$(mktemp -d)
trap 'rm -rf "$tmp_dir"' EXIT

mkdir -p "$dir/addons/csound_distrho/bin"
touch "$dir/addons/csound_distrho/bin/.gdignore"

for platform in $PLATFORMS; do
    archive="templates_${platform}_csound-distrho_${VERSION}.zip"
    url="https://github.com/${REPO}/releases/download/${VERSION}/${archive}"
    echo "Downloading ${url}..."
    curl -fSL "$url" -o "$tmp_dir/$archive"

    extract_dir="$tmp_dir/$platform"
    mkdir -p "$extract_dir"
    if command -v unzip >/dev/null 2>&1; then
        unzip -qo "$tmp_dir/$archive" -d "$extract_dir"
    elif command -v powershell >/dev/null 2>&1; then
        win_archive="$tmp_dir/$archive"
        win_extract="$extract_dir"
        if command -v cygpath >/dev/null 2>&1; then
            win_archive=$(cygpath -w "$win_archive")
            win_extract=$(cygpath -w "$win_extract")
        fi
        powershell -NoProfile -Command "Expand-Archive -Force '$win_archive' '$win_extract'"
    else
        python3 -m zipfile -e "$tmp_dir/$archive" "$extract_dir"
    fi

    for env in debug release; do
        src="$extract_dir/build/$platform/$env"
        dest="$dir/addons/csound_distrho/bin/$platform/$env"
        if [ -d "$src" ]; then
            mkdir -p "$dest"
            cp -a "$src/." "$dest/"
        fi
    done

    if [ -d "$extract_dir/templates" ]; then
        mkdir -p "$dir/addons/csound_distrho/templates"
        cp -a "$extract_dir/templates/." "$dir/addons/csound_distrho/templates/"
    fi
done

echo "Installed csound-distrho ${VERSION} templates into addons/csound_distrho/bin"

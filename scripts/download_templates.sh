#!/bin/bash
set -e

REPO="${CSOUND_DISTRHO_REPO:-nonameentername/csound-distrho}"
VERSION="${CSOUND_DISTRHO_VERSION:-v0.1.0-beta.1}"
PLATFORMS="${1:-linux macos windows}"

dir=$(realpath .)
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
    unzip -qo "$tmp_dir/$archive" -d "$extract_dir"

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

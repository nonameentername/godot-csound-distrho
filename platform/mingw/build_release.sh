#!/bin/bash
set -e

dir=$(realpath .)
build_dir=$dir/build/windows/release
out_dir=$dir/addons/csound_distrho/bin/windows/release/bin

mkdir -p "$build_dir" "$out_dir"
cd "$build_dir"

cmake \
    -DCMAKE_BUILD_TYPE=Release \
    -DCMAKE_SYSTEM_NAME=Windows \
    -DCMAKE_CXX_COMPILER=/usr/bin/x86_64-w64-mingw32-g++ \
    -DCMAKE_SYSROOT=/usr/x86_64-w64-mingw32 \
    "$dir"

cmake --build . --parallel "$(nproc)"

cp -a "$build_dir/bin/csound_distrho_provider.dll" "$out_dir/"

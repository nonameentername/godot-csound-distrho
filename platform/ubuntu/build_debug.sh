#!/bin/bash
set -e

dir=$(realpath .)
build_dir=$dir/build/linux/debug
out_dir=$dir/addons/csound_distrho/bin/linux/debug/bin

mkdir -p "$build_dir" "$out_dir"
cd "$build_dir"

cmake -DCMAKE_BUILD_TYPE=Debug "$dir"
cmake --build . --parallel "$(nproc)"

cp -a "$build_dir/bin/libcsound_distrho_provider.so" "$out_dir/"

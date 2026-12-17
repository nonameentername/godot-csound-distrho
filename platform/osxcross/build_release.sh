#!/bin/bash
set -e

$(eval /osxcross/tools/osxcross_conf.sh)
export MACOSX_DEPLOYMENT_TARGET=11.0

dir=$(realpath .)
out_dir=$dir/addons/csound_distrho/bin/macos/release/bin

for ARCH in x86_64 arm64; do
    build_dir=$dir/build/osxcross-$ARCH/release
    mkdir -p "$build_dir"
    cd "$build_dir"

    cmake \
        -DCMAKE_BUILD_TYPE=Release \
        -DCMAKE_SYSTEM_NAME=Darwin \
        -DCMAKE_CXX_COMPILER=${ARCH}-apple-${OSXCROSS_TARGET}-clang++ \
        -DCMAKE_OSX_SYSROOT=${OSXCROSS_SDK} \
        -DCMAKE_OSX_ARCHITECTURES=${ARCH} \
        -DCMAKE_CXX_FLAGS="-stdlib=libc++" \
        "$dir"

    cmake --build . --parallel "$(nproc)"
done

mkdir -p "$dir/build/macos/release/bin" "$out_dir"
lipo -create \
    "$dir/build/osxcross-x86_64/release/bin/libcsound_distrho_provider.dylib" \
    "$dir/build/osxcross-arm64/release/bin/libcsound_distrho_provider.dylib" \
    -output "$dir/build/macos/release/bin/libcsound_distrho_provider.dylib"

zsign -a "$dir/build/macos/release/bin/libcsound_distrho_provider.dylib"
chmod +x "$dir/build/macos/release/bin/libcsound_distrho_provider.dylib"

cp -a "$dir/build/macos/release/bin/libcsound_distrho_provider.dylib" "$out_dir/"

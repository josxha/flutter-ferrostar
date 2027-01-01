#!/usr/bin/env bash
# Builds the library for every target of a platform, named like
# hook/build.dart expects it: tool/build_native.sh <platform> <directory>
set -euo pipefail
platform=$1
mkdir -p "$2"
out=$(cd "$2" && pwd)
cd "$(dirname "$0")/../packages/ferrostar/rust"

# build <rust target> <file in target/> <name in the release>
build() {
  cargo build --release --locked --target "$1"
  cp "target/$1/release/$2" "$out/$3"
}

case $platform in
  android)
    # Android loads libraries from memory pages of 16 kB.
    export RUSTFLAGS="-Clink-arg=-Wl,-z,max-page-size=16384"
    bin=$ANDROID_NDK_HOME/toolchains/llvm/prebuilt/linux-x86_64/bin
    export CARGO_TARGET_AARCH64_LINUX_ANDROID_LINKER=$bin/aarch64-linux-android24-clang
    export CARGO_TARGET_ARMV7_LINUX_ANDROIDEABI_LINKER=$bin/armv7a-linux-androideabi24-clang
    export CARGO_TARGET_X86_64_LINUX_ANDROID_LINKER=$bin/x86_64-linux-android24-clang
    build aarch64-linux-android libferrostar_dart.so libferrostar_dart-android-arm64.so
    build armv7-linux-androideabi libferrostar_dart.so libferrostar_dart-android-arm.so
    build x86_64-linux-android libferrostar_dart.so libferrostar_dart-android-x64.so
    ;;
  linux)
    export CARGO_TARGET_AARCH64_UNKNOWN_LINUX_GNU_LINKER=aarch64-linux-gnu-gcc
    build x86_64-unknown-linux-gnu libferrostar_dart.so libferrostar_dart-linux-x64.so
    build aarch64-unknown-linux-gnu libferrostar_dart.so libferrostar_dart-linux-arm64.so
    ;;
  apple)
    # Dart and Flutter write a longer install name into the library.
    export RUSTFLAGS="-Clink-arg=-Wl,-headerpad_max_install_names"
    export MACOSX_DEPLOYMENT_TARGET=12.0 IPHONEOS_DEPLOYMENT_TARGET=15.0
    build aarch64-apple-darwin libferrostar_dart.dylib libferrostar_dart-macos-arm64.dylib
    build x86_64-apple-darwin libferrostar_dart.dylib libferrostar_dart-macos-x64.dylib
    build aarch64-apple-ios libferrostar_dart.dylib libferrostar_dart-ios-arm64.dylib
    build aarch64-apple-ios-sim libferrostar_dart.dylib libferrostar_dart-ios-arm64-simulator.dylib
    build x86_64-apple-ios libferrostar_dart.dylib libferrostar_dart-ios-x64-simulator.dylib
    ;;
  windows)
    # Without the C runtime as a DLL, which not every computer has.
    export RUSTFLAGS="-Ctarget-feature=+crt-static"
    build x86_64-pc-windows-msvc ferrostar_dart.dll ferrostar_dart-windows-x64.dll
    build aarch64-pc-windows-msvc ferrostar_dart.dll ferrostar_dart-windows-arm64.dll
    ;;
  *)
    echo "Unknown platform $platform" >&2
    exit 1
    ;;
esac

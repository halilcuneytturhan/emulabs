#!/bin/bash
# EmuNative'i derler: native/derle.sh <godot kaynağı> <çıktı.a>. Codemagic ve GitHub denetimi aynı komutu kullanır.
set -e
T=$(mktemp -d)
xcrun -sdk iphoneos clang++ -c "$(dirname "$0")/emu_native.mm" -o "$T/emu.o" -arch arm64 -miphoneos-version-min=15.0 \
  -std=gnu++17 -O2 -fobjc-arc -fmodules -fcxx-modules -DTHREADS_ENABLED=1 -I"$1" -I"$1/platform/ios"
xcrun libtool -static -o "$2" "$T/emu.o"

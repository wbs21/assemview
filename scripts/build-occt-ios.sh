#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
OCCT="$ROOT/OCCT-8_0_2"
JOBS="$(sysctl -n hw.ncpu)"

if [ ! -f "$OCCT/CMakeLists.txt" ]; then
  "$ROOT/scripts/bootstrap-occt.sh"
fi
TARGETS=(TKernel TKMath TKG2d TKG3d TKGeomBase TKBRep TKGeomAlgo TKTopAlgo TKPrim TKBO TKBool TKFillet TKOffset TKShHealing TKMesh TKCDF TKLCAF TKCAF TKBinL TKBin TKBinXCAF TKXSBase TKDESTEP TKXCAF TKDE)

build_variant() {
  local name="$1"
  local sdk="$2"
  local sdk_path
  sdk_path="$(xcrun --sdk "$sdk" --show-sdk-path)"
  local build="$ROOT/.build/occt-ios-$name"

  cmake -S "$OCCT" -B "$build" -G "Unix Makefiles" \
    -DCMAKE_SYSTEM_NAME=iOS \
    -DCMAKE_OSX_SYSROOT="$sdk_path" \
    -DCMAKE_OSX_ARCHITECTURES=arm64 \
    -DCMAKE_OSX_DEPLOYMENT_TARGET=17.0 \
    -DCMAKE_BUILD_TYPE=Release \
    -DBUILD_LIBRARY_TYPE=Static \
    -DBUILD_MODULE_FoundationClasses=ON \
    -DBUILD_MODULE_ModelingData=ON \
    -DBUILD_MODULE_ModelingAlgorithms=ON \
    -DBUILD_MODULE_ApplicationFramework=ON \
    -DBUILD_MODULE_DataExchange=ON \
    -DBUILD_MODULE_Visualization=OFF \
    -DBUILD_MODULE_Draw=OFF \
    -DUSE_FREETYPE=OFF -DUSE_TK=OFF -DUSE_TBB=OFF -DUSE_VTK=OFF \
    -DUSE_FREEIMAGE=OFF -DUSE_RAPIDJSON=OFF -DUSE_DRACO=OFF \
    -DUSE_OPENGL=OFF -DUSE_GLES2=OFF \
    -DBUILD_USE_PCH=OFF -DBUILD_YACCLEX=OFF -DBUILD_GTEST=OFF \
    -DBUILD_DOC_Overview=OFF

  cmake --build "$build" --target "${TARGETS[@]}" -j "$JOBS"

  libtool -static -o "$build/libAssemViewOCCT.a" "$build"/mac64/clang/lib/*.a
}

build_variant device iphoneos
build_variant simulator iphonesimulator

rm -rf "$ROOT/core/AssemViewOCCT.xcframework"
xcodebuild -create-xcframework \
  -library "$ROOT/.build/occt-ios-device/libAssemViewOCCT.a" -headers "$ROOT/core/include" \
  -library "$ROOT/.build/occt-ios-simulator/libAssemViewOCCT.a" -headers "$ROOT/core/include" \
  -output "$ROOT/core/AssemViewOCCT.xcframework"

echo "xcframework: core/AssemViewOCCT.xcframework"

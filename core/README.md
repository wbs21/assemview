# AssemView Core

Native C++ geometry kernel, shared by iOS and Android.

Planned build:

- OCCT 8.0.2 minimal subset: STEP + XCAF + BRepMesh + BRepExtrema
- iOS: `xcframework` (arm64 device + arm64 simulator)
- Android: `arm64-v8a` `.so` (16 KB page aligned)
- C ABI in `include/assemview.h`

Next milestone: implement `av_document_open_step`, `tree_json`, `tessellate`, and `measure_json`, then call them from `ios/AssemView/Viewer/`.

# OCCT 8.0.2 可用性检查报告

> 检查日期：2026-12-04  
> 路径：`/Users/li/Date/openPRJ/AssemView/OCCT-8_0_2`（源码）+ `OCCT-8_0_2.zip`（62 MB）  
> 结论：**源码完整、可用；已在本机成功构建并通过 STEP 读取、精确测量、网格化三项冒烟测试。**  
> 限制：**不能直接用于 Web，需要 Emscripten 编译成 WASM；本机尚未安装 Emscripten。**

---

## 0. 结论摘要

| 检查项 | 结果 |
| --- | --- |
| 文件完整性 | ✅ ZIP 校验通过，解压目录完整 |
| 版本 | ✅ **OCCT 8.0.2**（`adm/cmake/version.cmake`） |
| 源码 | ✅ 7,084 个头文件、6,371 个 `.cxx`，含 STEP/XCAF/测量/网格化 |
| CMake 配置 | ✅ 成功（macOS arm64，Apple Clang 21，CMake 4.5.1） |
| 原生构建 | ✅ 最小无界面子集构建成功，耗时约 **10.5 分钟**，静态库 124 MB |
| STEP 读取 | ✅ 成功读取 AP203 装配 `as1_pe_203.stp`：18 个实体、160 个面、层级/名称正确 |
| 精确测量 | ✅ 立方体间隙 10.000、圆柱半径 5.000、体积 1000.000 |
| 网格化 | ✅ `BRepMesh` 17.9 ms，160 面、16,512 三角形、0 个空面 |
| Web/WASM | ⚠️ 源码支持 Emscripten，但本机 **未安装 emcc/emsdk**，尚未编译 WASM |
| 许可 | ✅ LGPL-2.1 + OCCT exception；⚠️ 静态链接分发需满足 LGPL 第 6 条 |
| 直接用于当前 Web 方案 | ❌ 不能直接 import；当前方案用的是 OCCT 7.x 预编译 WASM |

**一句话：** 这份 OCCT 8.0.2 可以作为**桌面/Tauri/CLI 的原生内核**立即使用；要用于浏览器，需要再走一步 Emscripten 编译和绑定层开发。

---

## 1. 文件夹里有什么

```text
AssemView/
├─ OCCT-8_0_2/                 # 解压后的完整源码快照，约 290 MB
│  ├─ src/                     # 全部 OCCT 源码（7,084 .hxx + 6,371 .cxx）
│  ├─ data/                    # 测试数据，仅 2 个 STEP 样本
│  ├─ tests/                   # OCCT 测试用例，约 75 MB
│  ├─ dox/                     # 文档源码，约 16 MB
│  ├─ adm/                     # CMake 模块、脚本、vcpkg 配置
│  ├─ resources/               # 资源文件
│  ├─ samples/                 # 只有一个 README，指向 OCCT-Samples 仓库
│  ├─ CMakeLists.txt
│  ├─ LICENSE_LGPL_21.txt
│  └─ OCCT_LGPL_EXCEPTION.txt
└─ OCCT-8_0_2.zip              # 62 MB，ZIP 校验通过
```

关键点：

- 这是 **source snapshot**，不是 binary package；没有 `.a` / `.dylib` / `.framework` / `.wasm`；
- `samples/` 不包含 MFC/Qt/Tcl 示例，只有一个社区示例仓库链接；
- `data/step/` 只有 `linkrods.step` 和 `screw.step`，没有 AP203/AP214 装配大样本；
- 没有 `.git` 目录，是 ZIP 解压快照。

ZIP 校验：

```text
$ unzip -t OCCT-8_0_2.zip
No errors detected in compressed data of OCCT-8_0_2.zip.
```

SHA-256：

```text
ab834000f0b4c39979a1a0312179d03f43bd4477c40cb6e275b9cf0170552916  OCCT-8_0_2.zip
```

### 1.1 Release 页面上的其他资产需要下载吗？

**做 iOS / Android 不需要其中任何一个 Windows 预编译包。** 它们大多是 MSVC（vc14）构建的 Windows 库，不能链接到 iOS/Android。

| 资产 | 是什么 | 需要 |
| --- | --- | --- |
| `3rdparty-vc14-64.zip` | Windows VS2015 x64 第三方库 | ❌ |
| `occt-combined-release-no-pch.zip` | Windows 预编译 OCCT（Release，无 PCH） | ❌ |
| `occt-combined-release-pch.zip` | 同上，带预编译头 | ❌ |
| `occt-combined-with-debug-*.zip` | Windows Debug 版 | ❌ |
| `opencascade-release-no-pch.zip` | Windows 预编译库（Release） | ❌ |
| `opencascade-release-pch.zip` | 同上，带预编译头 | ❌ |
| `opencascade-with-debug-*.zip` | Windows Debug 版 | ❌ |
| `overview-doc.zip` | 生成好的 HTML 文档 | ⚠️ 可选 |
| `Source code (zip/tar.gz)` | 源码 | ❌ 已有 |

真正需要的是：

- 已解压的 `OCCT-8_0_2/` 源码；
- **Xcode**（iOS）；
- **Android Studio + NDK r28+**（Android）；
- **CMake**；
- 仅 Web/PWA 才需要 **Emscripten**。

> 本项目的 3D 渲染用 Three.js，不使用 OCCT 的 Visualization/Draw，因此也不需要 FreeType/Tcl/Tk/TBB 这些第三方包。若以后要在移动端用 OCCT 自带的可视化，才需要另外编译 FreeType/EGL/GLES。

---

## 2. 检查环境

| 项 | 值 |
| --- | --- |
| 机器 | macOS arm64（Apple Silicon） |
| CPU | 8 核 |
| 磁盘可用 | 161 GB |
| 编译器 | Apple Clang 21.0.0 |
| Xcode | 27.2 |
| CMake | 4.5.1 |
| GNU Make | 3.81（OCCT 文档建议 4.0+，实测可用） |
| Ninja | 未安装 |
| Emscripten | **未安装** |
| vcpkg | 未安装 |
| FreeType / Tcl / Tk | 未安装（本次无界面构建不需要） |

> 结论：无界面子集不依赖 FreeType/Tcl/Tk/vcpkg，当前环境足够完成原生构建。

---

## 3. 构建过程

### 3.1 构建配置

只构建“STEP 读取 + XCAF 结构 + 精确测量 + 网格化”所需模块，关闭可视化、Draw、第三方依赖：

```bash
cmake -S OCCT-8_0_2 -B .build/occt-native -G "Unix Makefiles" \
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
  -DBUILD_DOC_Overview=OFF \
  -DINSTALL_DIR=.build/occt-install
```

配置结果：

- 5.8 秒完成配置；
- 自动排除了 `TKDEGLTF` / `TKXSDRAWGLTF`（因为 RapidJSON 关闭）；
- 输出了 LGPL 静态链接提醒（见第 6 节）。

### 3.2 编译

```bash
cmake --build .build/occt-native \
  --target TKernel TKMath TKG2d TKG3d TKGeomBase TKBRep \
           TKGeomAlgo TKTopAlgo TKPrim TKBO TKBool TKFillet TKOffset \
           TKShHealing TKMesh TKCDF TKLCAF TKCAF TKXSBase TKDESTEP TKXCAF TKDE \
  -j 8
```

结果：

| 指标 | 值 |
| --- | --- |
| 总耗时 | **10 分 31 秒**（8 核） |
| 静态库总大小 | **124 MB** |
| 构建目录 | **1.7 GB** |
| 错误 | 0 |
| 警告 | `Standard_Integer` 在 OCCT 8 中已弃用（不影响） |

说明：虽然关闭了 `BUILD_MODULE_Visualization`，`TKXCAF` 的依赖仍会自动带入 `TKV3d` / `TKService`（XCAF 的显示属性类型需要），但没有构建 OpenGL 驱动。

---

## 4. 冒烟测试结果

### 4.1 精确数学：立方体 / 圆柱

测试程序：`.build/smoke/math.cpp`

| 测试 | 期望 | 实测 |
| --- | --- | --- |
| 10×10×10 立方体体积 | 1000 | **1000.000000** |
| 两个立方体间隙 10 mm | 10 | **10.000000** |
| 圆柱半径 R5 | 5 | **5.000000** |

说明：`BRepGProp`、`BRepExtrema_DistShapeShape`、`BRepAdaptor_Surface` 均正常。

### 4.2 STEP 装配：`as1_pe_203.stp`

测试程序：`.build/smoke/smoke.cpp`

```text
OCCT version: 8.0.2
ReadFile status: 1
Free shapes: 1
AS1_PE_ASM [0:1:1:1] asm=1 comp=0 children=4
  PLATE [0:1:1:1:1] asm=0 comp=1 children=0
  L_BRACKET_ASSEMBLY [0:1:1:1:2] asm=0 comp=1 children=0
  L_BRACKET_ASSEMBLY [0:1:1:1:3] asm=0 comp=1 children=0
  ROD [0:1:1:1:4] asm=0 comp=1 children=0
Root 1: entry=0:1:1:1 | solids=18 faces=160
  bbox=5080.000 x 2209.800 x 3810.000 | volume=12551372544.562
Distance solid0-solid1: done=1 value=0.000000
```

验证点：

- ✅ STEP AP203 读取成功；
- ✅ XCAF 装配层级、零件名（PLATE / L_BRACKET_ASSEMBLY / ROD）保留；
- ✅ 18 个实体、160 个面；
- ✅ 包围盒、体积计算正常；
- ✅ `BRepExtrema_DistShapeShape` 可对装配中的实体求距。

> 注意：子装配在 `GetComponents` 中表现为引用节点（`asm=0 comp=1`），需要 `GetReferredShape` 才能继续展开；这是 XCAF 的正常行为，不是数据丢失。

### 4.3 装配内多对实体测距

测试程序：`.build/smoke/dist_all.cpp`

```text
solids: 18
pairs: 153
min positive distance: 151.911358 (solid 5 - 7)
total 1533.5 ms, avg 10.02 ms/pair
```

说明：18 个实体两两测距共 153 对，总耗时 1.5 秒，平均 **10 ms/对**。这说明在中小装配上，B-Rep 精确测距的交互延迟是可接受的；复杂自由曲面需要单独压测。

### 4.4 网格化：`BRepMesh`

测试程序：`.build/smoke/mesh.cpp`

```text
mesh: 17.9 ms, faces=160, triangles=16512, empty=0
```

参数：线性弦高 `0.1`，角度 `0.5` rad，并行关闭。

说明：显示所需的三角化链路正常，160 个面全部有三角形，没有空面。

---

## 5. Web / WASM 可用性

### 5.1 现状

- OCCT 8.0.2 的 CMake 里有 `EMSCRIPTEN` 分支（`CMakeLists.txt`、`adm/cmake/occt_csf.cmake`、`adm/cmake/occt_toolkit.cmake`）；
- 官方构建文档要求 **Emscripten SDK 3.0+**；
- 本机 `emcc` / `emsdk` **未安装**；
- 因此目前**不能**直接把这份源码交给 Web 前端使用。

### 5.2 和现有 JS 方案的关系

| 方案 | OCCT 版本 | 体积 | 用途 |
| --- | --- | --- | --- |
| `occt-import-js` | 7.x | ~7.6 MB | 现有快速导入/网格化 |
| `opencascade.js` | 7.6（2.0 beta） | ~50 MB | 现有精确查询 |
| **本文件夹** | **8.0.2** | 待编译 | 自定义内核/原生 |

结论：**OCCT 8.0.2 不能直接替换 `occt-import-js` / `opencascade.js`**，因为绑定层和 API 版本不同。要用 8.0.2 上 Web，需要自己编译 WASM 并写 JS/C++ 绑定。

### 5.3 三条可选路线

| 路线 | 做法 | 成本 | 适合 |
| --- | --- | --- | --- |
| **A. MVP 先用 7.x 预编译** | 继续用 `occt-import-js` + `opencascade.js`，OCCT 8.0.2 仅做原生验证/CLI | 低 | 尽快出 MVP |
| **B. 自定义 OCCT 8.0.2 WASM** | 用 emsdk 编译最小子集，暴露 `open/tessellate/measure` C API | 中高（约 1–2 周） | V1 差异化、去除第三方绑定依赖 |
| **C. Tauri 原生 sidecar** | Tauri 后端链接 OCCT 8.0.2，前端只渲染；文件不出本机 | 中 | 桌面优先、超大文件 |
| **D. 纯 Web + OCCT 8.0.2** | 同 B，但完整替代双内核 | 高 | 长期 |

**建议：**

1. **MVP 走 A**：先用成熟预编译绑定，快速验证产品；
2. **V1 评估 B**：用这份 8.0.2 编译一个“只含 STEP + XCAF + 测量 + 网格化”的最小 WASM，体积和内存可控，也能摆脱 `opencascade.js` beta 的不确定性；
3. 如果桌面版是重点，**C 很划算**：Tauri 后端用原生 OCCT，避开 2 GB WASM 堆限制。

### 5.4 WASM 构建预估

最小子集（FoundationClasses + ModelingData + ModelingAlgorithms + ApplicationFramework + DataExchange，关闭可视化/Draw）大致需要：

- `TKernel / TKMath / TKG2d / TKG3d / TKGeomBase / TKBRep`
- `TKGeomAlgo / TKTopAlgo / TKPrim / TKBO / TKBool / TKFillet / TKOffset / TKShHealing / TKMesh`
- `TKCDF / TKLCAF / TKCAF`
- `TKXSBase / TKDESTEP / TKXCAF / TKDE`

WASM 体积预估 **15–30 MB**（取决于是否启用异常、RTTI、调试信息、是否包含可视化）。需要重点测试：

- `-sALLOW_MEMORY_GROWTH=1`、最大内存 2 GB/4 GB；
- `-fexceptions` 对体积和性能的影响；
- `BRepExtrema` 在 WASM 下的耗时；
- 多线程（pthread）是否需要 COOP/COEP；
- 与 JS 的数据拷贝成本（建议用 C API + TypedArray 视图，而不是 Embind 逐对象调用）。

---

## 6. 许可与分发

OCCT 8.0.2 使用 **LGPL-2.1 + OCCT exception**。本次构建是 **Static**，CMake 明确提示：

> When distributing an application statically linked with OCCT under LGPL 2.1, provide the materials required by section 6 to relink with a modified OCCT library.

含义：

- 自己内部使用/验证：没有问题；
- 对外分发静态链接版本：需要提供可重链接的目标文件/材料，或改用动态链接；
- 浏览器 WASM 一般作为独立模块动态加载，合规压力较小，但仍需保留许可证、提供源码获取方式；
- 如果要闭源静态分发，考虑 OCCT 商业许可。

**建议：**

- 原生桌面版优先用 **动态库**（`.dylib` / `.dll` / `.so`），随包附 `LICENSE_LGPL_21.txt` 与 `OCCT_LGPL_EXCEPTION.txt`；
- Web 版把 OCCT WASM 作为独立文件加载，不静态编进主 bundle；
- 在“关于”页面列出 OCCT 版本、许可证、源码地址。

---

## 7. 产物与清理

| 路径 | 大小 | 说明 |
| --- | --- | --- |
| `OCCT-8_0_2/` | 290 MB | 源码，建议保留 |
| `OCCT-8_0_2.zip` | 62 MB | 原始压缩包，建议保留或归档 |
| `.build/occt-native/` | 1.7 GB | CMake 构建目录，可随时删除重建 |
| `.build/occt-native/mac64/clang/lib/` | 124 MB | 静态库 |
| `.build/smoke/` | 约 50 MB | 冒烟测试源码 + 可执行文件 |

清理构建产物：

```bash
rm -rf .build
```

重新构建按第 3 节命令即可。

---

## 8. 建议的下一步

1. **确认路线**：MVP 用 7.x 预编译，还是直接投入 OCCT 8.0.2 自定义 WASM？
2. **安装 emsdk**：

   ```bash
   git clone https://github.com/emscripten-core/emsdk.git
   cd emsdk
   ./emsdk install latest
   ./emsdk activate latest
   source ./emsdk_env.sh
   emcc --version
   ```

3. **尝试最小 WASM 构建**：用第 3 节同样的模块配置，把 `CMAKE_TOOLCHAIN_FILE` 指向 `Emscripten.cmake`，先只构建 `TKernel + TKMath + TKG2d/TKG3d + TKGeomBase + TKBRep + TKTopAlgo + TKMesh + TKDESTEP + TKXCAF`。
4. **写最小 C API**（避免 Embind 逐对象调用的开销）：

   ```c
   int  av_open_step(const uint8_t* data, size_t size);
   int  av_node_count(void);
   int  av_tessellate(int node, float deflection, float** positions, uint32_t** indices);
   double av_measure_distance(int nodeA, int faceA, int nodeB, int faceB);
   void av_free(void* ptr);
   ```

5. **压测**：`as1_pe_203.stp`、50 MB / 2000 件装配、自由曲面件；记录 WASM 体积、内存峰值、导入时间、测距延迟。
6. **决策门**：如果最小 WASM 体积 ≤ 30 MB、50 MB 装配可打开、测距 ≤ 300 ms，则 V1 切到自建内核；否则继续用 7.x 预编译 + 原生 sidecar。

---

## 9. 复现命令

```bash
# 1. 校验压缩包
unzip -t OCCT-8_0_2.zip

# 2. 配置（最小无界面子集）
cmake -S OCCT-8_0_2 -B .build/occt-native -G "Unix Makefiles" \
  -DCMAKE_BUILD_TYPE=Release -DBUILD_LIBRARY_TYPE=Static \
  -DBUILD_MODULE_FoundationClasses=ON -DBUILD_MODULE_ModelingData=ON \
  -DBUILD_MODULE_ModelingAlgorithms=ON -DBUILD_MODULE_ApplicationFramework=ON \
  -DBUILD_MODULE_DataExchange=ON -DBUILD_MODULE_Visualization=OFF \
  -DBUILD_MODULE_Draw=OFF -DUSE_FREETYPE=OFF -DUSE_TK=OFF -DUSE_TBB=OFF \
  -DUSE_VTK=OFF -DUSE_FREEIMAGE=OFF -DUSE_RAPIDJSON=OFF -DUSE_DRACO=OFF \
  -DUSE_OPENGL=OFF -DUSE_GLES2=OFF -DBUILD_USE_PCH=OFF -DBUILD_YACCLEX=OFF \
  -DBUILD_GTEST=OFF -DBUILD_DOC_Overview=OFF

# 3. 编译
cmake --build .build/occt-native -j 8

# 4. 运行冒烟测试（源码在 .build/smoke/）
.build/smoke/smoke .build/smoke/as1_pe_203.stp
.build/smoke/math
.build/smoke/dist_all .build/smoke/as1_pe_203.stp
.build/smoke/mesh .build/smoke/as1_pe_203.stp
```

> 冒烟测试源码是临时验证程序，未加入正式工程；如需要，可以整理成 `tools/occt-smoke/` 下的 CMake 子项目。

---

## 10. iOS xcframework 构建结果（2026-12-05）

已完成 OCCT 8.0.2 的 iOS 最小构建：

| 项 | 结果 |
| --- | --- |
| 设备切片 | `ios-arm64`，静态库约 125 MB |
| 模拟器切片 | `ios-arm64-simulator`，静态库约 124 MB |
| xcframework | `core/AssemViewOCCT.xcframework`（约 249 MB） |
| 编译模块 | STEP + XCAF + BRepMesh + BRepExtrema + 基础拓扑 |
| 关闭 | Visualization 驱动、Draw、FreeType、Tcl/Tk、TBB、VTK |
| App 链接后体积 | Debug 模拟器/真机约 25–26 MB（dead strip 后） |

验证：

- 真机目标 `iphoneos` 与模拟器目标 `iphonesimulator` 均链接成功；
- App 可打开 `as1_pe_203.stp`，显示真实 STEP 装配；
- 结构树读取到 `PLATE`、两个 `L_BRACKET_ASSEMBLY`、`ROD_ASM`；
- 原生 `BRepExtrema` 测量通过 C ABI 返回 `635.00 mm`，UI 标注 `Exact`；
- 按零件网格化后，隐藏/爆炸/着色可分别作用于各个零件。

> 当前 xcframework 为静态库。对外分发时仍需按 LGPL 第 6 条准备可重链接材料，或改用动态 framework / OCCT 商业许可。

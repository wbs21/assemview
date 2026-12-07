# iOS 优先 + Android 次要：移动端方案

> 版本：v0.2 · 2026-12-04  
> 方向调整：**不做桌面端；iOS 为主，Android 为辅。**  
> 前置：沿用 AssemView 的 Three.js 3D 视口、OpenCascade 8.0.2 几何内核、精确测量与结构树。

---

## 0. 结论

**推荐主方案：**

> **iOS：SwiftUI 原生壳 + WKWebView 承载 Three.js 3D 视口 + 原生 OCCT 8.0.2 C++ 内核。**  
> **Android：Jetpack Compose 壳 + 同一个 Three.js 视口 + 同一套 C++ 内核（JNI）。**

也就是：

- **UI 用原生**：SwiftUI / Compose，保证 iOS 手感、导航、文件、分享、上架；
- **3D 用 WebView + Three.js**：复用成熟渲染、拾取、标注、剖切、爆炸能力；
- **几何用原生 OCCT**：避开 iOS WKWebView 的 WASM 内存限制，50 MB 装配才跑得动；
- **Android 后做**：复用 C++ 内核和 Three.js 视口，UI 用 Compose 重写，功能先做子集。

**不推荐：**

- Tauri / Capacitor 全 Web UI：没有桌面端后，Tauri 的“一套壳通吃”优势消失；全 Web UI 的 iOS 手感、内存和 App Store 风险都更差；
- Flutter / React Native 重写：3D 集成和 OCCT FFI 成本高，iOS 原生体验不如 SwiftUI；
- 一上来就写 Metal 渲染器：3D 视口是最大工作量，先用 Three.js 把产品跑通，性能不够再换。

一句话：

> **iOS 原生壳 + WebView 3D + 原生 OCCT；Android 复用内核和 3D，UI 后补。**

---

## 1. 方向调整后的产品含义

| 项 | 变化 |
| --- | --- |
| 桌面端 | **不做**（macOS/Windows 不发布） |
| iOS | **主平台**：iPhone + iPad，App Store 发布 |
| Android | **次要平台**：首版可只做查看/测量/爆炸子集，后续补齐 |
| Web/PWA | 可选，作为分享/试用入口，不是主产品 |
| UI 技术 | iOS SwiftUI；Android Compose |
| 3D 技术 | Three.js（WKWebView / Android WebView） |
| 几何 | OCCT 8.0.2 原生 C++（xcframework / .so） |
| 数据 | 原生解析 + 二进制网格缓存 + JS 渲染 |

### 1.1 为什么 iOS 值得原生

- iPhone/iPad 用户对流畅度、手势、文件集成、分享、深色模式、动态字体很敏感；
- iPad 是 CAD 查看/评审的高价值场景，可分栏、Apple Pencil、外接键鼠；
- App Store 对“纯 WebView 壳”有最低功能审核风险；原生 OCCT、文件关联、分享、离线能证明价值；
- SwiftUI 开发效率高，树、检查器、测量卡片、设置都能快速搭。

### 1.2 为什么 Android 可以后做

- 同一套 C++ OCCT 内核可直接复用；
- Three.js 视口也是同一套 Web 代码，Android WebView 可直接跑；
- Android 首版可以只做：打开、树、显隐、两点距离、爆炸、截图；
- 等 iOS 验证产品后，再补 Android 的测量/剖面/报告。

---

## 2. 总体架构

### 2.1 iOS

```text
┌──────────────────────────────────────────────────────────────┐
│                      SwiftUI App                             │
│  文件/最近 │ 结构树 │ 属性 │ 测量卡片 │ 设置 │ 分享 │ 帮助    │
│  iPhone：底部工具条 + Sheet；iPad：三栏 + 检查器             │
└───────────────┬──────────────────────────────┬───────────────┘
                │ SwiftUI ↔ WKWebView          │ 原生调用
┌───────────────▼──────────────┐  ┌────────────▼───────────────┐
│  WKWebView（仅 3D 视口）      │  │  OCCT Native Kernel         │
│  Three.js + three-mesh-bvh   │  │  STEPCAFControl_Reader      │
│  渲染/拾取/标注/爆炸动画      │  │  XCAF / BRepMesh            │
│  通过 JS Bridge 与原生通信    │  │  BRepExtrema / BRepGProp    │
└───────────────┬──────────────┘  └────────────┬───────────────┘
                │ 自定义 URL Scheme 读网格       │ 写缓存
                └───────────────┬───────────────┘
                                ▼
                     Application Support / Caches
                     mesh-<id>.bin + tree.json
```

### 2.2 Android（后续）

```text
┌──────────────────────────────────────────────────────────────┐
│                    Jetpack Compose App                       │
│  文件 │ 树 │ 属性 │ 测量卡片 │ 分享 │ 设置                    │
└───────────────┬──────────────────────────────┬───────────────┘
                │ Compose ↔ WebView            │ JNI
┌───────────────▼──────────────┐  ┌────────────▼───────────────┐
│  Android WebView             │  │  OCCT Native Kernel         │
│  同一个 Three.js 视口         │  │  同一套 C API / .so         │
└───────────────┬──────────────┘  └────────────┬───────────────┘
                │ shouldInterceptRequest       │ 写缓存
                └───────────────┬───────────────┘
                                ▼
                     cacheDir / filesDir
```

### 2.3 为什么不是“全 Web UI”

| 维度 | 全 Web UI（Capacitor/Tauri） | 原生壳 + WebView 3D |
| --- | --- | --- |
| iOS 手感 | 接近网页，导航/手势/键盘不自然 | SwiftUI 原生 |
| App Store | 纯 WebView 壳有审核风险 | 原生功能充分 |
| 文件/分享 | 依赖插件 | 原生 API 直接 |
| 树/检查器 | Web 渲染，长列表需虚拟化 | SwiftUI List/OutlineGroup 更顺 |
| 3D | 复用 Three.js | 复用 Three.js |
| 开发量 | 最低 | 中（多一套 SwiftUI/Compose） |
| 长期性能 | 受 WebView 限制 | 可逐步换 Metal/GLES |

**结论：** iOS 为主时，原生壳值得多花的 2–4 周；3D 仍然用 WebView，避免重写渲染器。

---

## 3. 为什么 3D 先用 WebView + Three.js

### 3.1 Three.js 已经覆盖了 CAD 查看器的 80%

- 三角网格渲染、PBR/工程材质；
- 边线、线框、X-Ray；
- 射线拾取 + `three-mesh-bvh` 加速；
- 剖切平面 + stencil 封盖；
- 尺寸线、标签、标注（`Line2` + `CSS2DRenderer`）；
- 爆炸动画、相机控制、视图立方；
- 截图、GLB 导出。

如果改成 Metal/SceneKit，这些都要重写，且要分别做 iOS/Android 两套。

### 3.2 WebView 的性能边界

| 设备 | 建议三角形上限 | 目标 |
| --- | --- | --- |
| iPhone 12–15 | 100 万 | 30–60 fps |
| iPhone SE / 旧机 | 50 万 | 30 fps |
| iPad / iPad Pro | 200 万 | 30–60 fps |
| 中端 Android | 80 万 | 30 fps |

超过上限时：

- 隐藏小零件；
- LOD/简化；
- 只加载可见零件；
- 关闭实时边线，改屏幕空间描边；
- 仍不够 → 原生 Metal/GLES 渲染。

### 3.3 原生 OCCT + WebView 的分工

| 工作 | 放在哪 | 原因 |
| --- | --- | --- |
| STEP 解析 | 原生 OCCT | 大文件、线程、内存、文件访问 |
| 装配树 | 原生 → JSON → SwiftUI | 原生树渲染快，易做搜索/多选 |
| 网格化 | 原生 OCCT | 可控弦高、并行、缓存 |
| 渲染/拾取 | WebView Three.js | 复用现成能力 |
| 精确测量 | 原生 OCCT | `BRepExtrema` 等 |
| 测量标注 | WebView Three.js | 与 3D 同步 |
| 爆炸动画 | WebView Three.js | 60fps 变换 |
| 文件/分享 | 原生 | iOS/Android API |
| 设置/最近文件 | 原生 | 系统集成 |

> 关键：**原生只传二进制网格和小 JSON，不传大数组。**

---

## 4. iOS 实现细节

### 4.1 SwiftUI + WKWebView

- 用 `UIViewRepresentable` 包装 `WKWebView`；
- WebView 只占 3D 视口区域，四周是 SwiftUI 控件；
- `WKUserContentController` 注册 `assemview` 消息通道：

```swift
userContentController.add(self, name: "assemview")
```

JS 侧：

```ts
window.webkit.messageHandlers.assemview.postMessage({
  id, method: "measure", params: { a, b }
});
```

原生返回：

```swift
webView.evaluateJavaScript(
  "window.__assemview.resolve('\(id)', \(json))"
)
```

- 大网格不要走 `postMessage`；用自定义 Scheme：

```text
assemview://mesh/<mesh-id>
```

`WKURLSchemeHandler` 从 `Application Support/meshes/` 返回二进制；JS 直接 `fetch()` 得到 `ArrayBuffer`。

### 4.2 文件打开

- `UIDocumentPickerViewController` 选择 STEP/STP；
- 用 security-scoped bookmark 保留最近文件访问权；
- 复制到 `Application Support/Models/<hash>/`，避免原文件被移动；
- 解析完成后写 `tree.json` + `mesh-*.bin`；
- 下次打开优先读缓存。

### 4.3 iPhone / iPad 布局

**iPhone：**

- 全屏 3D；
- 底部工具条：打开、树、测量、爆炸、更多；
- 树/属性/测量结果用半屏 Sheet；
- 测量时显示放大镜 + 吸附点；
- 长按零件 = 上下文菜单。

**iPad：**

- 三栏：左侧树、中间 3D、右侧检查器/测量；
- 支持分栏、Stage Manager、外接键鼠；
- Apple Pencil：精确点选/拖动爆炸件（可选）；
- 键盘快捷键：F 适配、M 测量、E 爆炸、H 隐藏、I 隔离。

### 4.4 内存与性能

- 解析在原生后台线程，不阻塞 UI；
- 网格按需生成，优先当前视图可见零件；
- 大装配使用 LOD：先粗后细；
- 监听 `didReceiveMemoryWarning`，释放非可见网格；
- 单文件首版上限 50 MB；
- 复杂自由曲面测量异步返回，显示“计算中”；
- 测量结果缓存，避免重复计算。

### 4.5 上架

- 配置 `CFBundleDocumentTypes` / `UTExportedTypeDeclarations`，支持“用 AssemView 打开 STEP”；
- `UIActivityViewController` 分享截图/测量结果；
- 隐私清单：不采集数据、不跟踪；文件访问用 document picker；
- 原生 OCCT + SwiftUI + 文件关联 + 分享 + 离线，足以避免“纯 WebView 壳”审核风险；
- TestFlight 先内测，收集大文件/老设备反馈。

---

## 5. Android 实现细节（次要）

### 5.1 首版范围

只做：

- 打开 STEP / 最近文件；
- 结构树、显隐、隔离；
- 两点距离、最短距离、半径；
- 一键爆炸 + 滑杆；
- 截图/分享。

暂不做：

- 剖面；
- PDF 报告；
- 面级隐藏；
- BOM/质量属性；
- 复杂测量。

### 5.2 技术

- Jetpack Compose UI；
- Android WebView 承载同一个 Three.js 视口；
- `addJavascriptInterface` 或 `WebViewCompat.addWebMessageListener` 做桥；
- 自定义 `shouldInterceptRequest` 返回 `cacheDir` 里的网格文件；
- JNI 调用同一套 OCCT C API；
- SAF 选择文件，无需存储权限；
- `Intent.ACTION_SEND` / `FileProvider` 分享；
- intent-filter 声明 STEP MIME；
- `arm64-v8a` 必选，16 KB 页对齐：

```text
-Wl,-z,max-page-size=16384
```

- AAB 上架，64 位，target SDK 保持较新。

### 5.3 更省力的 Android 方案

如果 Android 只求“能用”，可以：

- 用**完整 Web UI（React）**装在 Android WebView 里；
- 原生只提供 OCCT 内核、文件选择、分享；
- 这样 Android 不需要 Compose 重写，但体验偏 Web。

**建议：** Android 首版用 Compose 壳 + 同一个 3D 视口；如果人力不够，再退到全 Web UI + 原生内核。

---

## 6. 共享代码与边界

### 6.1 共享

- **C++ OCCT 内核**：STEP/XCAF/网格化/测量/包围盒；
- **C API**：iOS/Android 共用；
- **Three.js 视口**：同一份 TS 包，WKWebView/Android WebView 都能跑；
- **RPC 协议**：方法名、参数、错误码、进度事件；
- **网格缓存格式**：positions/normals/indices/face ranges；
- **实体 ID 规则**：节点路径 + 面序号 + 几何指纹；
- **测量结果 JSON schema**。

### 6.2 不共享

- iOS UI：SwiftUI；
- Android UI：Compose；
- 文件选择/分享：各平台原生；
- 平台生命周期、权限、上架配置。

### 6.3 推荐目录

```text
AssemView/
├─ core/                    # C++ OCCT 内核 + C API
│  ├─ src/
│  ├─ include/
│  └─ CMakeLists.txt
├─ viewer/                  # Three.js 视口（TS 包）
│  ├─ src/
│  └─ package.json
├─ ios/                     # SwiftUI App + WKWebView 宿主
│  ├─ AssemView.xcodeproj
│  ├─ App/
│  └─ Plugins/
├─ android/                 # Compose App + WebView + JNI
│  ├─ app/
│  └─ build.gradle.kts
├─ proto/                   # RPC/JSON schema
└─ docs/
```

---

## 7. 渲染路线

### 7.1 第一阶段：Three.js in WebView

- iOS：WKWebView + WebGL2；
- Android：WebView + WebGL2/GLES；
- 支持：着色+边线、线框、X-Ray、剖切、测量标注、爆炸；
- 移动端默认弦高 0.3–0.5%，边线只对可见零件生成；
- 用 `BatchedMesh` 合并静态零件，降低 draw call；
- 只加载当前视图附近/可见零件。

### 7.2 第二阶段：原生渲染（可选）

什么时候需要：

- 目标 >300 万三角形；
- 需要稳定 60fps；
- WebView 内存频繁被杀；
- 需要高级效果（SSAO、阴影、透明排序）。

候选：

| 方案 | iOS | Android | 评价 |
| --- | --- | --- | --- |
| **Metal + MetalKit** | ✅ | ❌ | iOS 最佳，但只做 iOS，Android 另写 |
| **SceneKit** | ✅ | ❌ | 上手快，但大模型/自定义效果受限 |
| **Filament** | ✅ Metal | ✅ Vulkan/GLES | C++ 共享，适合长期，但 CAD 特性要自己做 |
| **bgfx** | ✅ Metal | ✅ Vulkan/GLES | 轻量，但更底层 |
| **GLES** | ⚠️ 已弃用 | ✅ | iOS 不推荐 |

**建议：**

- 首版不写原生渲染；
- 如果 WebView 成为瓶颈，iOS 用 Metal，Android 用 Filament/GLES；
- 不要为了“原生”而先写两套渲染器。

---

## 8. 性能与内存目标

| 指标 | iOS 目标 | Android 目标 |
| --- | --- | --- |
| 打开 50 MB / 2000 件 | ≤ 15 s（M 系列 iPad / iPhone 15） | ≤ 25 s（中高端） |
| 首屏可交互 | ≤ 3 s（缓存后） | ≤ 5 s |
| 渲染 | ≥ 30 fps（100 万三角形） | ≥ 30 fps（80 万） |
| 测量响应 | ≤ 300 ms（解析几何） | ≤ 500 ms |
| 内存峰值 | < 1.2 GB | < 1.5 GB |
| 崩溃率 | < 0.5% | < 1% |

**移动端必做：**

- 网格缓存（二次打开快）；
- 只加载可见零件；
- LOD；
- 释放非可见网格；
- 取消/进度；
- OOM/空网格检测。

---

## 9. 移动端 UX

| 场景 | iPhone | iPad |
| --- | --- | --- |
| 结构树 | 底部 Sheet | 左侧栏 |
| 属性/测量 | 半屏卡片 | 右侧检查器 |
| 工具栏 | 底部 | 顶部/左侧 |
| 选择 | 点按 + 放大镜 | 点按/悬停 + Pencil |
| 旋转/缩放 | 单指旋转、双指缩放/平移 | 触控板/鼠标 + 手势 |
| 隐藏/隔离 | 长按菜单 | 右键/长按 |
| 爆炸 | 底部滑杆 + 一键按钮 | 侧栏滑杆 + 动画 |
| 文件 | Files / 分享打开 | Files / 拖拽 |

首版必做：

- 深色模式；
- 动态字体；
- 触觉反馈（选择/吸附）；
- 撤销/重做（测量/显隐）；
- 分享截图；
- 最近文件；
- 示例模型。

---

## 10. 许可与上架

OCCT 是 **LGPL-2.1 + OCCT exception**。

| 项 | 建议 |
| --- | --- |
| iOS 静态链接 | LGPL §6 要求可重链接材料；准备源码/目标文件/构建脚本，或使用动态 framework |
| iOS 动态 framework | 更容易合规，但注意签名/嵌套 framework |
| Android `.so` | 动态链接，合规相对简单 |
| 开源 GPL-3.0-only | 源码公开；闭源分叉分发不合规；仍需附 OCCT 许可证 |
| 闭源商业 | 购买 OCCT 商业许可，或严格合规 |
| App Store | 原生 OCCT + SwiftUI + 文件关联，降低“WebView 壳”风险 |
| 隐私 | 不采集数据；文件选择用 document picker；提供隐私清单 |

---

## 11. 路线图与人力

### 11.1 iOS（主）

| 阶段 | 周期 | 交付 |
| --- | --- | --- |
| **I0 原型** | 2 周 | SwiftUI 壳 + WKWebView + Three.js 载入示例网格；文件选择 |
| **I1 原生内核** | 4–5 周 | OCCT xcframework + C API + 树/网格/测距；桥接 |
| **I2 功能** | 3–4 周 | 显隐/隔离、爆炸动画、测量标注、截图/分享 |
| **I3 打磨** | 2–3 周 | iPad 布局、性能/内存、文件关联、TestFlight |
| **I4 上架** | 1–2 周 | App Store 审核、隐私、许可、文案 |

**iOS 首版约 12–16 周**（1 名 iOS + 1 名 C++/OCCT + 0.5 名 3D）。

### 11.2 Android（辅）

| 阶段 | 周期 | 交付 |
| --- | --- | --- |
| A0 | 2 周 | Compose 壳 + WebView + 文件选择 |
| A1 | 3–4 周 | JNI + OCCT + 树/显隐/测距 |
| A2 | 2–3 周 | 爆炸、分享、性能、Play 内测 |

**Android 首版约 6–8 周**，在 iOS 稳定后启动；可复用 100% C++ 内核和 80% 3D 视口。

### 11.3 人力

| 角色 | 投入 |
| --- | --- |
| iOS/SwiftUI | 1.0 FTE |
| C++/OCCT | 1.0 FTE（可与 Android 共用） |
| Web/Three.js | 0.5 FTE |
| 设计/QA | 0.3–0.5 FTE |

---

## 12. 与旧方案的差异

| 旧方案 | 新方案 |
| --- | --- |
| Web/PWA + Tauri 桌面 | **不做桌面** |
| React UI 全平台 | iOS SwiftUI + Android Compose |
| WASM 双内核 | **原生 OCCT**（iOS/Android） |
| Tauri/Capacitor 壳 | **SwiftUI/Compose 原生壳** |
| Three.js 全屏 Web | **Three.js 只在 3D 视口** |
| 桌面优先 | **iOS 优先，Android 后补** |

**保留：**

- Three.js 视口与测量标注；
- OCCT 精确测量/结构树/爆炸算法；
- C++ 内核与 C API；
- 网格缓存、LOD、进度/取消；
- 英文优先 + 简体中文、免费/开源。

---

## 13. 最终建议

| 问题 | 答案 |
| --- | --- |
| iOS 怎么做？ | **SwiftUI + WKWebView(Three.js) + 原生 OCCT** |
| Android 怎么做？ | **Compose + 同一个 WebView 视口 + JNI OCCT**，后做 |
| 3D 用什么？ | 首版 **Three.js**；不够再 Metal/Filament |
| 几何用什么？ | **OCCT 8.0.2 原生 C++**，不用 WASM |
| UI 用什么？ | SwiftUI / Compose，不做全 Web UI |
| 最大风险？ | WKWebView 大模型内存、LGPL 合规、原生构建复杂度 |
| 最快上线？ | iOS 12–16 周；Android 再 6–8 周 |
| 最不该做什么？ | 一上来写两套原生 3D 渲染器；或把整个 App 做成 WebView 壳 |

> **落地顺序：先做 iOS 的 SwiftUI + Three.js 视口 + 原生 OCCT，把“打开-树-量-炸”跑通；Android 复用内核和视口，UI 后补。**

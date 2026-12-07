# AssemView 产品与技术方案

> 免费、开源、完全本地运行的 3D STEP 查看器  
> 版本：v0.1（策划稿） · 日期：2026-12-04

---

## 0. 结论先行

| 项目 | 决策 |
| --- | --- |
| 几何内核 | **OpenCascade Technology (OCCT) 8.0.2 原生 C++**（iOS xcframework / Android .so；Web 端可选 WASM） |
| STEP 导入 | **原生 OCCT**（`STEPCAFControl_Reader` + XCAF）；Web/PWA 才用 `occt-import-js` |
| 渲染 | **Three.js** + `three-mesh-bvh`，运行在 WKWebView / Android WebView 的 3D 视口 |
| UI | **iOS SwiftUI；Android Jetpack Compose**；不做全 Web UI |
| 交付形态 | **iOS 优先 + Android 次要；不做桌面端** |
| 许可 | 自有代码 **GPL-3.0-only**；OCCT 系 **LGPL-2.1-only + OCCT Exception 1.0**，原生动态/静态链接需按 LGPL 合规 |
| 核心卖点 | 免费、本地、结构树、精确测量、一键爆炸图、iPad/iPhone 原生体验 |
| MVP 周期 | **iOS 约 12–16 周；Android 再 +6–8 周**（1–2 人） |

> **方向调整（2026-12-04）：** 不做桌面端；iOS 为主，Android 为辅。移动端架构、原生 OCCT 构建、WKWebView 桥接、上架与路线图见 [MOBILE-STRATEGY.md](MOBILE-STRATEGY.md)。  
> 正式编码前的产品、账号、法务、工具链、预研与测试资产清单见 [PRE-DEVELOPMENT-CHECKLIST.md](PRE-DEVELOPMENT-CHECKLIST.md)。  
> 本文件中的 Web/PWA 架构保留为“3D 视口 + 可选 Web 版”的参考，不再作为主交付形态。

一句话定位：

> **把专业 CAD 查看器里最常用的四件事——看结构、量尺寸、藏零件、炸开看——做成一个免费、离线、打开即用的 STEP 查看器。**

---

## 1. 产品定义

### 1.1 要解决的问题

机械、工艺、采购、售后、学生等角色经常只拿到一个 `.step` 文件，却要：

- 装一个几百 MB 甚至上 GB 的 CAD 软件才能打开；
- 用在线查看器，但担心图纸外泄、需要上传、要注册；
- 想看装配关系，只能在一堆零件里翻；
- 想量一个孔距、壁厚、直径，手边没有测量工具；
- 想说明“这个零件装在哪里”，只能截图或录屏。

现有免费方案要么闭源、要么只支持网格、要么测量是三角面近似、要么必须上传云端。**AssemView 的空白点：开源 + 本地 + B-Rep 精确 + 现代交互。**

### 1.2 目标用户

| 优先级 | 用户 | 典型场景 |
| --- | --- | --- |
| P0 | 机械 / 结构工程师 | 快速核对供应商来图、装配关系、关键尺寸 |
| P0 | 工艺 / 制造 / 质量 | 查看零件、测量孔位与壁厚、截图写报告 |
| P1 | 采购 / 项目管理 / 售后 | 不需要 CAD 授权，只看模型和 BOM |
| P1 | 学生 / 教师 / 创客 | 免费学习 CAD 装配结构 |
| P2 | 二次开发者 | 嵌入自己的 PLM / 工单 / 网站 |

### 1.3 核心价值主张

1. **免费且开源**：核心功能永久免费，代码可审计、可自部署。
2. **文件不出本机**：原生 OCCT 本地解析，无后端、无上传、可断网。
3. **精确测量**：基于 B-Rep 的真实几何，不是三角网格近似；平面、圆柱、圆、直线为解析精确值。
4. **看得懂结构**：完整装配树、实例、颜色、显隐、隔离、定位。
5. **一键爆炸图**：不需要在 CAD 里做爆炸动画，点一下就能讲清装配关系。

### 1.4 非目标（明确不做）

- 不做参数化建模 / 改图 / 布尔编辑；
- 不支持 SolidWorks、CATIA、NX 等原生格式（只做 STEP / IGES / BREP）；
- 不做云端协作、账号体系、模型托管；
- 不做 CAE / 公差分析 / 工艺仿真；
- 不承诺计量级精度（不是三坐标替代品），定位是“工程查看与沟通”。

---

## 2. 竞品与差异化

| 产品 | 免费 | 开源 | 本地 | 精确测量 | 结构树 | 爆炸图 | 主要短板 |
| --- | --- | --- | --- | --- | --- | --- | --- |
| eDrawings Viewer | 是 | 否 | 是 | 部分 | 是 | 否 | 闭源、Windows/mac 客户端、生态绑定 |
| Autodesk Viewer | 是 | 否 | 否 | 部分 | 是 | 否 | 必须上传云端、需账号 |
| CAD Assistant (OCCT) | 是 | 否 | 是 | 是 | 是 | 有限 | 闭源、UI 老旧、无 Web 版 |
| 各类在线 STEP Viewer | 多为 freemium | 否 | 否 | 网格近似 | 部分 | 部分 | 上传、限大小、隐私 |
| MöbiusCAD / STEP Viewer | 是 | 是 | 是 | 部分（自由曲面按网格） | 是 | 是 | 偏工程师工具、功能很重、50 MB 内核 |
| tegos/cad-3d-viewer | 是 | 是 | 是 | 仅两点距离 | 是 | 是 | 功能较基础、无精确 B-Rep 测量 |
| **AssemView** | **是** | **是** | **是** | **是（B-Rep）** | **是** | **是** | 需要把体验和性能做到位 |

> 竞品能力随版本变化，表中为常见版本概况；正式立项前需按当前版本复核。  
> 两款代表项目的源码级详细对比（功能矩阵、架构、测量精度、大文件、许可、可借鉴点）见 [COMPETITOR-COMPARISON.md](COMPETITOR-COMPARISON.md)。

差异化不靠“功能最多”，而靠：

- **开箱即用**：拖入文件 3 秒内看到模型，零配置；
- **英文优先 + 简体中文**：英文为基础语言，系统为中文时自动切换；
- **测量体验**：自动吸附、尺寸标注、结果可复制/导出；
- **爆炸图体验**：一键动画 + 滑杆 + 轴向/径向/层级多种模式；
- **可嵌入**：提供 `<assemview>` Web Component / iframe / npm 包，方便 PLM、MES、官网集成。

---

## 3. 功能范围

### 3.1 MVP（P0，必须）

| 模块 | 功能 | 验收标准 |
| --- | --- | --- |
| 文件 | 拖拽 / 选择打开 STEP（`.step` / `.stp`） | AP203、AP214、AP242 常见文件可打开 |
| 文件 | 单位识别与换算 | 英寸文件显示为 mm 时数值正确（1 in = 25.4 mm） |
| 显示 | 轨道旋转 / 平移 / 缩放 / 适配视图 | 鼠标、触控板、触屏均可用 |
| 显示 | 着色 + 边线、着色、线框、X-Ray | 切换不闪烁，颜色来自 STEP |
| 显示 | 正交 / 透视、标准视图、视图立方 | 6 个标准视角 + 等轴测 |
| 结构树 | 装配层级、零件名、实例、数量 | 与 STEP 结构一致；空名称有回退规则 |
| 结构树 | 搜索、展开/折叠、点击定位 | 1000+ 节点不卡顿 |
| 结构树 | 显隐切换、仅显示选中、全部显示 | 父子节点三态联动 |
| 隐藏 | 单个/子树隐藏、隔离、半透明幽灵模式 | 隐藏后不参与拾取与测量 |
| 测量 | 两点距离（含 ΔX/ΔY/ΔZ） | 10 mm 立方体测量值为 10.000 |
| 测量 | 点到面、面到面、边到面最短距离 | 与 OCCT `BRepExtrema` 一致 |
| 测量 | 边长、圆弧长、半径/直径 | 圆柱 R5 显示 5.000 |
| 测量 | 两平面/两边夹角 | 90° 显示 90.000° |
| 测量 | 包围盒尺寸 | 与 B-Rep 包围盒一致 |
| 测量 | 顶点/边中点/圆心/面中心吸附 | 吸附优先级明确，可关闭 |
| 测量 | 3D 尺寸线 + 数值标签 + 固定/删除 | 标签始终朝向相机，可复制数值 |
| 爆炸图 | 一键爆炸 / 复位动画 | 600 ms 缓动，可中断 |
| 爆炸图 | 0–100% 滑杆 | 实时、无跳变 |
| 爆炸图 | 径向 / X / Y / Z / 层级 五种模式 | 单零件文件给出提示 |
| 性能 | 50 MB / 2000 零件装配 | M1/16 GB 首屏 ≤ 15 s，交互 ≥ 45 fps |
| 隐私 | 无网络请求、无遥测 | 断网可用；开发者工具无外部请求 |
| 导出 | PNG 截图 | 含当前视角与标注 |

### 3.2 V1（P1，首个正式版后）

- 剖面：1–3 个剖切面、实心封盖、按零件着色；
- 测量结果固定保存（按文件指纹 + 几何指纹重绑定）；
- 测量报告导出 CSV / PDF；
- BOM 导出 CSV（层级、名称、数量、包围盒、体积、材料）；
- 面级隐藏 / 面级着色；
- IGES、BREP 导入（复用同一内核，成本低）；
- 装配动画：按结构树顺序拆装；
- 爆炸图碰撞规避与“按装配轴排序”；
- 深色/浅色主题、快捷键自定义；
- 中英文切换；
- PWA 离线缓存（可选 Web 入口）；
- iOS：文件关联、最近文件、分享、iPad 三栏；
- Android：文件关联、最近文件、分享（次要平台）。

### 3.3 P2（探索）

- AP242 PMI/GD&T 读取与列表展示（先不做 3D 标注渲染）；
- STL / OBJ / 3MF 网格查看（测量标注为“近似”）；
- 测量结果分享链接（仅几何 + 标注，不含原文件）；
- Web Component / npm SDK；
- 插件机制（自定义测量、检查规则）；
- 大装配轻量化：HLR、LOD、实例化合并；
- 移动端适配（iPad 优先）。

### 3.4 明确不做

- STEP 编辑 / 导出 STEP；
- 参数化特征树；
- 云端存储与多人实时协作；
- 原生 CAD 格式；
- 计量级校准与证书。

---

## 4. 技术选型

### 4.1 几何内核：OpenCascade（唯一现实选择）

| 候选 | 许可 | STEP | B-Rep 精确测量 | 结论 |
| --- | --- | --- | --- | --- |
| **OCCT 8.0.2** | LGPL-2.1 + exception | AP203/214/242 | 完整 | **选用** |
| CGAL | GPL / 商业 | 无 | 强，但无 STEP | 不适合 |
| Assimp | BSD | 仅网格 | 无 | 只能做网格查看 |
| FreeCAD | LGPL | 有 | 有 | 太重，不适合做轻量查看器 |
| Parasolid / ACIS / HOOPS | 商业 | 有 | 有 | 不免费 |

> 本仓库已放入 **OCCT 8.0.2 源码**，并完成原生构建与 STEP 读取 / 精确测量 / 网格化冒烟测试，详见 [OCCT-AVAILABILITY.md](OCCT-AVAILABILITY.md)。  
> MVP 直接使用 **原生 OCCT 8.0.2**（iOS xcframework / Android .so）；Web/PWA 入口才使用基于 OCCT 7.x 的预编译 WASM。移动端不采用 Tauri/Electron 桌面壳，详见 [MOBILE-STRATEGY.md](MOBILE-STRATEGY.md)。

OCCT 提供本项目需要的全部能力：

- `STEPCAFControl_Reader` + XCAF：装配结构、名称、颜色、实例、单位；
- `BRepMesh_IncrementalMesh`：可控精度网格化；
- `BRepExtrema_DistShapeShape`：任意拓扑间最短距离；
- `BRepGProp`：长度、面积、体积、质心；
- `BRepAdaptor_Surface/Curve`：平面、圆柱、圆锥、球、圆、圆弧的解析参数；
- `Bnd_Box` / `BRepBndLib`：精确包围盒；
- `GeomAPI_ProjectPointOnSurf`：把屏幕拾取点投影回真实曲面。

### 4.2 WASM 绑定（仅 Web/PWA 备选）

> **移动端主方案不再使用 WASM**，而是原生 OCCT 8.0.2（iOS xcframework / Android .so）。本节保留给 Web/PWA 入口或纯浏览器演示。

| 库 | 体积 | 能力 | 用途 |
| --- | --- | --- | --- |
| `occt-import-js` | ~7.6 MB WASM | 读 STEP/IGES/BREP，输出层级 + 三角网格 + 面颜色/面范围 | Web 首屏快速显示 |
| `opencascade.js` | 较大（完整绑定） | 几乎全部 OCCT C++ API | Web 精确查询 |

**策略（仅 Web）：双内核、按需加载。**

> 本目录已有 OCCT 8.0.2 源码，可直接用于 **iOS/Android 原生构建**；Web 端需要 Emscripten 编译，当前尚不可直接 import。检查结果见 [OCCT-AVAILABILITY.md](OCCT-AVAILABILITY.md)。

1. 打开文件：`occt-import-js` 在 Worker 中解析并网格化，尽快出图；
2. 后台（或首次测量时）：`opencascade.js` 在第二个 Worker 中重新读取 STEP，建立 `节点 → TopoDS_Shape` 映射；
3. 测量：只把“实体引用”发给精确内核，返回数值与关键点；
4. 大文件或低内存设备：精确内核延迟到用户第一次点“测量”时再加载。

> **代价：** 双内核意味着文件会被解析两次，并同时持有一份显示网格和一份 B-Rep，内存与首屏之后的 CPU 开销都会增加。MVP 用“延迟加载 + 可终止”控制影响；V1 之后通过自定义 OCCT 构建合并为一次解析。
>
> **并行网格化备选：** 如需加速大装配，可评估多线程 OCCT WASM 构建（如 `libcascade` 的 multi 版本）或自行编译启用 pthread 的 OCCT；这要求站点开启 COOP/COEP，会增加部署复杂度，不作为 MVP 前置条件。

> **Phase 0 必须验证的决策门：** `occt-import-js` 的 `brep_faces` 面序号能否与 `opencascade.js` 重新遍历的面序号稳定对应。
> - 能：按“节点路径 + 面序号”映射，成本最低；
> - 不能：改用几何指纹（曲面类型 + 面积 + 质心 + 法向 + 包围盒）匹配；
> - 仍不稳定：退化为**单内核方案**——只用 `opencascade.js` 导入、网格化、测量，彻底消除双份数据与映射问题。
>
> 长期（V1 后）建议维护一个**自定义 OCCT WASM 构建**：一次解析同时输出网格缓冲、面 ID、B-Rep 句柄与测量接口，减少重复解析与 JS/WASM 边界开销。

### 4.3 渲染：Three.js

| 候选 | 许可 | 优势 | 劣势 |
| --- | --- | --- | --- |
| **Three.js** | MIT | 生态最大、CAD 查看器案例多、`three-mesh-bvh` 成熟 | 需要自己搭场景管理 |
| Babylon.js | Apache-2.0 | 内置拾取、边线、GUI 完善 | 包体更大、与 OCCT 示例少 |
| Filament | Apache-2.0 | 移动端性能极好 | 生态与开发效率低 |

选 Three.js，理由：CAD 社区资料多、按面拾取/剖切/描边都有成熟方案、招人容易。

关键依赖：

- `three-mesh-bvh`：百万级三角形快速射线拾取；
- `three` 自带 `OrbitControls`、`CSS2DRenderer`、`Line2`（粗线）；
- 描边：优先用几何边线；超大模型用屏幕空间边缘检测；
- 剖切：`clippingPlanes` + stencil 封盖（参考 three.js 官方案例）。

### 4.4 应用层（iOS / Android 原生 + 共享 3D 视口）

| 项 | 选型 | 说明 |
| --- | --- | --- |
| iOS UI | **SwiftUI** | 原生导航、Sheet、文件、分享、iPad 三栏 |
| Android UI | **Jetpack Compose** | Android 次要平台，先做查看/测量子集 |
| 3D | **Three.js + three-mesh-bvh** | 运行在 WKWebView / Android WebView 的 3D 视口 |
| 共享逻辑 | TypeScript（viewer 包）+ C++（OCCT 内核） | 3D 场景与 RPC 协议跨平台共享 |
| 原生桥 | Swift/ObjC++（iOS）、Kotlin/JNI（Android） | 调用同一套 C API |
| 状态 | SwiftUI `@Observable` / Compose `StateFlow`；viewer 内 Zustand | 按平台分层 |
| 线程 | 原生 OCCT 线程池 | 解析/网格化/测量不阻塞 UI |
| 列表 | SwiftUI `List` / `LazyColumn` | 万级树节点虚拟化 |
| 测试 | XCTest + Compose UI Test + Vitest | 原生 + viewer 分层测试 |
| 发布 | App Store / Google Play | 不做桌面端 |

### 4.5 为什么不做全 Web UI / 桌面端

- **不做桌面端**：Tauri/Electron 的桌面优势不再需要；
- **移动端不用全 Web UI**：iOS 手感、导航、文件/分享、App Store 最低功能审核都更有利；
- **但 3D 仍用 WebView**：Three.js 的渲染、拾取、标注、剖切、爆炸能力成熟，重写 Metal/GLES 成本高；
- **原生只做壳和几何**：SwiftUI/Compose 负责 UI，OCCT 负责解析/测量，WebView 只负责 3D 视口。

> Web/PWA 仍可作为可选入口，但不是主交付形态。

---

## 5. 系统架构

### 5.1 总体结构

```text
┌──────────────────────────────────────────────────────────────┐
│                  SwiftUI App（iOS 主平台）                    │
│  文件/最近 │ 结构树 │ 属性 │ 测量卡片 │ 分享 │ 设置           │
└───────────────┬──────────────────────────────┬───────────────┘
                │ SwiftUI ↔ WKWebView          │ 原生调用
┌───────────────▼──────────────┐  ┌────────────▼───────────────┐
│  WKWebView（仅 3D 视口）      │  │  OCCT 8.0.2 Native Kernel   │
│  Three.js + three-mesh-bvh   │  │  STEPCAFControl_Reader      │
│  渲染/拾取/标注/爆炸动画      │  │  XCAF / BRepMesh            │
│                              │  │  BRepExtrema / BRepGProp    │
└───────────────┬──────────────┘  └────────────┬───────────────┘
                │ assemview://mesh/<id>         │ 写缓存
                └───────────────┬───────────────┘
                                ▼
                     Application Support / Caches
                     tree.json + mesh-<id>.bin
```

设计原则：

- **原生负责解析、网格化、精确测量**，WebView 只负责 3D 渲染与交互；
- **大网格走本地文件**（自定义 URL scheme），不走 JS Bridge 大数组拷贝；
- **文档不可变**：导入后模型结构只读，显隐/爆炸/标注是视图状态，便于撤销与持久化；
- **Android 复用同一套 C++ 内核与 Three.js 视口**，UI 用 Compose 后补。

> Web/PWA 架构（Web Worker + WASM）仅作为可选入口，详见 [MOBILE-STRATEGY.md](MOBILE-STRATEGY.md)。

### 5.2 导入时序

```text
用户从 Files 选择 STEP
  → SwiftUI document picker（iOS）/ SAF（Android）
  → 复制到 App 沙盒，创建解析 job
  → 原生 OCCT：
       STEPCAFControl_Reader 读取
       XCAF 建立 label ↔ shape，生成结构树
       按需 BRepMesh 网格化
  → 写 tree.json + mesh-<id>.bin 到缓存
  → SwiftUI 渲染结构树；通知 WKWebView 加载网格
  → JS fetch("assemview://mesh/<id>") → BufferGeometry
  → 首帧渲染完成，显示“精确测量可用”
  → 测量：JS 只发 entityRef（节点+面/边 ID）给原生
       OCCT 返回数值/最近点 JSON
  → JS 画尺寸线，SwiftUI 显示结果卡片
```

### 5.3 核心数据模型

```ts
type NodeId = string; // 稳定路径，如 "0/2/1"

interface AssemblyNode {
  id: NodeId;
  parentId: NodeId | null;
  name: string;
  kind: 'assembly' | 'part';
  children: NodeId[];
  meshIds: number[];
  /** 相对父节点的 4x4 变换（若导入器已烘焙则为单位阵） */
  transform: number[];
  /** 精确内核中的定位键：XCAF label 路径或 shape 指纹 */
  kernelKey: string;
  visible: boolean;
  color?: [number, number, number];
}

interface MeshRecord {
  id: number;
  positions: Float32Array;
  normals: Float32Array;
  indices: Uint32Array;
  /** 每个 B-Rep 面对应的三角形区间，用于面拾取与高亮 */
  faces: Array<{
    first: number;
    last: number;
    color?: [number, number, number];
  }>;
  color: [number, number, number];
  triangleCount: number;
}

type EntityType = 'vertex' | 'edge' | 'face' | 'point';

interface EntityRef {
  nodeId: NodeId;
  type: EntityType;
  /** 面序号 / 边序号 / 顶点序号，与精确内核遍历顺序一致 */
  index: number;
  /** 拾取点（世界坐标），用于投影与显示 */
  point?: [number, number, number];
}

type MeasureResult = {
  kind: 'distance' | 'length' | 'radius' | 'diameter' | 'angle' | 'bbox';
  value: number;
  unit: 'mm' | 'cm' | 'm' | 'in';
  exact: boolean;          // true = B-Rep 精确；false = 网格近似
  points?: [number, number, number][];
  delta?: [number, number, number];
  label?: string;
  diagnostics?: string;
};
```

### 5.4 目录结构（建议）

```text
AssemView/
├─ core/                   # C++ OCCT 8.0.2 内核 + C API
│  ├─ src/
│  ├─ include/
│  └─ CMakeLists.txt
├─ viewer/                 # Three.js 3D 视口（共享 TS 包）
│  ├─ src/                 # 场景、相机、拾取、标注、爆炸
│  └─ package.json
├─ ios/                    # SwiftUI App + WKWebView 宿主
│  ├─ AssemView.xcodeproj
│  ├─ App/
│  └─ Bridge/              # Swift/ObjC++ 原生桥
├─ android/                # Compose App + WebView + JNI
│  ├─ app/
│  └─ build.gradle.kts
├─ proto/                  # RPC / JSON schema / 错误码
├─ tests/
│  ├─ unit/
│  ├─ e2e/
│  └─ fixtures/            # 测试 STEP 文件（注意体积与许可）
├─ docs/
└─ assets/
```

---

## 6. 关键实现方案

### 6.1 STEP 导入与结构树

> 以下代码为 **Web/PWA 备选**的 `occt-import-js` 示例；iOS/Android 使用原生 OCCT 的 `STEPCAFControl_Reader` + XCAF，流程见 5.2 与 [MOBILE-STRATEGY.md](MOBILE-STRATEGY.md)。

**读取：**

```ts
// import.worker.ts（示意）
import occtimportjs from 'occt-import-js';

let occt: any;

self.onmessage = async (e) => {
  const { id, buffer, params } = e.data;
  occt ??= await occtimportjs();

  const result = occt.ReadStepFile(new Uint8Array(buffer), {
    linearUnit: 'millimeter',
    linearDeflectionType: 'bounding_box_ratio',
    linearDeflection: 0.001,     // 包围盒对角线的 0.1%
    angularDeflection: 0.3,
  });

  if (!result.success) {
    self.postMessage({ id, error: 'STEP_PARSE_FAILED' });
    return;
  }

  // 把 JSON 数组转成 Transferable，避免主线程再复制一遍
  const meshes = result.meshes.map((m: any) => ({
    ...m,
    positions: new Float32Array(m.attributes.position.array),
    normals: m.attributes.normal
      ? new Float32Array(m.attributes.normal.array)
      : undefined,
    indices: new Uint32Array(m.index.array),
  }));

  self.postMessage({ id, root: result.root, meshes }, {
    transfer: collectBuffers(meshes),
  });
};
```

**结构树构建规则：**

- 节点路径使用 `父路径 + "/" + 同级序号"`，保证同一零件多次实例化时仍有唯一 ID；
- 名称优先级：`XCAF label name` → `product name` → 网格名 → `零件 001`；
- 空装配节点自动折叠，只保留有几何的叶子和有名字的组；
- 节点显隐三态：`visible` / `hidden` / `mixed`（由子树推导）；
- 大装配用虚拟列表，展开时按需渲染子节点；
- 显示每个节点的三角形数、包围盒、体积（精确内核就绪后异步补充）。

**单位：**

- STEP 文件头与 XCAF 会给出单位；内部统一换算为 **mm**；
- 显示单位可切换 mm / cm / m / in；
- 所有测量值与标注在切换单位时重算显示，不损失内部精度；
- 文件单位异常时在状态栏提示“未识别单位，按 mm 处理”。

**颜色：**

- 零件色 + 面级颜色（`brep_faces[].color`）；
- 用 `geometry.addGroup()` 按面颜色分组，避免为每个面建材质；
- 选择高亮不修改原色：叠加描边或提高自发光，取消后恢复。

### 6.2 拾取与选择

流程：

```text
鼠标位置
  → Raycaster（three-mesh-bvh 加速）
  → 命中 mesh + triangleIndex
  → 查 triangleIndex 落在哪个 brep_faces 区间
  → 得到 { nodeId, faceIndex }
  → 可选：把命中点投影到真实曲面（精确内核）
  → 高亮面/零件，更新属性面板
```

- **面拾取**：`brep_faces` 已经给出每个面的三角形区间，直接二分查找；
- **边拾取**：从精确内核取边的离散折线，在屏幕空间做距离判定（阈值 8 px）；或在网格上提取特征边；
- **顶点拾取**：从 B-Rep 顶点投影到屏幕，按距离排序；
- **穿透选择**：默认只选可见、未隐藏对象；按住 Alt 可穿透；
- **选择描边**：小模型用 `OutlinePass` 或反向外扩壳；大模型只改材质颜色，避免二次绘制；
- **悬停**：与选择分离，悬停只做轻量高亮，不触发精确内核查询。

### 6.3 精确测量（核心难点）

#### 为什么不能只测网格

三角网格是 B-Rep 的离散近似，误差来自网格弦高（deflection）。例如 R5 圆柱按 0.1 mm 弦高网格化，网格上的“半径”可能显示 4.98。工程用户对尺寸敏感，**必须回到 B-Rep**。

#### 测量类型与 OCCT API

| 测量 | API | 说明 |
| --- | --- | --- |
| 任意两实体最短距离 | `BRepExtrema_DistShapeShape` | 支持点、边、面、实体；返回最近点 |
| 点到曲面投影 | `GeomAPI_ProjectPointOnSurf` | 消除拾取点的网格误差 |
| 边长 / 弧长 | `BRepGProp.LinearProperties` | 精确曲线长度 |
| 面积 | `BRepGProp.SurfaceProperties` | 精确曲面面积 |
| 体积 / 质心 | `BRepGProp.VolumeProperties` | 闭合实体 |
| 半径 / 直径 | `BRepAdaptor_Surface` / `BRepAdaptor_Curve` | 圆柱面、圆边 |
| 两平面夹角 | 法向点积 | 法向来自解析曲面 |
| 两圆柱轴线距离/夹角 | `BRepAdaptor_Surface.Cylinder().Axis()` | 孔距、同轴度辅助 |
| 包围盒 | `Bnd_Box` + `BRepBndLib.Add` | 精确包围盒（非网格） |
| 点坐标 | `BRep_Tool.Pnt(vertex)` | 顶点精确坐标 |

#### 拾取点如何变精确

```text
屏幕射线 → 网格三角形命中点 P_mesh
  → 找到对应 B-Rep face
  → GeomAPI_ProjectPointOnSurf(P_mesh, faceSurface)
  → 得到 P_exact（在真实曲面上）
  → 若最近距离 > 网格弦高 × 2，提示“未命中精确曲面”，回退到 P_mesh
```

测量两个实体时，直接把 `TopoDS_Shape` 交给 `BRepExtrema_DistShapeShape`，不需要先取点；只有“点对点”模式才需要投影。

#### 吸附（Snapping）

候选点按优先级：

1. 顶点（vertex）
2. 圆心 / 圆弧中心 / 球心
3. 边中点
4. 孔轴线与端面交点
5. 面质心
6. 曲面上的任意点

实现：

- 每类候选在导入后预计算一次，存入 `nodeId → SnapPoint[]`；
- 屏幕空间距离 ≤ 10 px 才吸附，多个候选取最近；
- 按住 `Shift` 临时关闭吸附；
- 吸附点在 3D 中显示小圆点/十字，类型不同颜色不同；
- 圆心的获取：`BRepAdaptor_Curve(edge).GetType() === GeomAbs_Circle`，取 `Circle().Location()`；圆柱孔轴取 `BRepAdaptor_Surface(face).Cylinder().Axis()`。

#### 测量精度与显示

- 内部用双精度 `number`（JS）承载 OCCT 返回值；
- 默认显示 **3 位小数**，可在设置中改 2–6 位；
- 数值后标注 `exact` / `approx` 徽标；
- 不四舍五入到“看起来整”的数，例如 10.0004 显示 10.000 但复制值为 10.0004；
- 单位换算只影响显示，内部始终 mm；
- 明确提示：**结果为 CAD 模型的几何值，不是计量检定结果。**

#### 测量交互

- 工具条：距离、最短距离、长度、半径、角度、包围盒、点坐标；
- 两步选择：第一次点选高亮，第二次点选后立即出结果；
- 结果卡片：数值、单位、ΔX/ΔY/ΔZ、方法、固定按钮、复制按钮；
- 3D 标注：尺寸线 + 箭头 + 数值标签；标签用 `CSS2DRenderer`，始终面向相机；
- 多次测量可同时保留，颜色区分；点击标注可选中/删除；
- 测量过程中禁用爆炸动画，避免“看到的距离”和“算出的距离”不一致；
- 若在爆炸态下测量，默认按**装配位置**计算，并在卡片标注“基于装配位置”。

#### 精度边界

- 平面、圆柱、圆锥、球、圆、直线：解析精确；
- 自由曲面：OCCT 在真实 B-Rep 上求数值解，仍优于网格，但受曲面自身精度与容差影响；
- 两个隐藏零件：不允许测量，提示先显示；
- 退化面、破面：捕获 OCCT 异常，返回“该几何无法精确测量”，不崩溃。

### 6.4 隐藏 / 隔离

状态设计：

```ts
interface VisibilityState {
  hidden: Set<NodeId>;       // 显式隐藏
  isolated: Set<NodeId> | null; // 非空时只显示这些子树
  ghosted: Set<NodeId>;      // 半透明
}
```

规则：

- 父节点隐藏 → 整个子树不渲染、不拾取、不参与测量与包围盒；
- 隔离：只显示选中子树，其余半透明或隐藏（用户可选）；
- 幽灵模式：保留轮廓、降低不透明度，用于“看内部”；
- 显隐变化只改 `object.visible` / 材质，不重建几何；
- 结构树三态：全显、全隐、部分；
- 爆炸图只移动可见零件；隐藏零件仍参与整体包围盒中心计算，避免爆炸方向跳变；
- “全部显示”清除 hidden 与 isolated；
- 快捷键：`H` 隐藏选中、`I` 隔离、`U` 全部显示、`Shift+H` 仅显示选中。

### 6.5 一键爆炸图

#### 目标

用户点一下“爆炸”，1 秒内看懂“谁装在谁上面”。不追求物理正确的拆装顺序，追求**清晰、稳定、可逆**。

#### 算法（径向 + 层级）

```ts
interface ExplodeOptions {
  mode: 'radial' | 'x' | 'y' | 'z' | 'hierarchy';
  factor: number;        // 0..1，滑杆
  gap: number;           // 相对模型对角线的额外间距
}

function computeExplodeOffsets(
  leaves: LeafPart[],
  opts: ExplodeOptions,
): Map<NodeId, Vector3> {
  const totalBox = new Box3();
  for (const p of leaves) totalBox.union(p.worldBox);

  const center = totalBox.getCenter(new Vector3());
  const diagonal = totalBox.getSize(new Vector3()).length();
  const offsets = new Map<NodeId, Vector3>();

  for (const p of leaves) {
    const pc = p.worldBox.getCenter(new Vector3());
    let dir: Vector3;

    if (opts.mode === 'x' || opts.mode === 'y' || opts.mode === 'z') {
      dir = axisVector(opts.mode);
    } else if (opts.mode === 'hierarchy') {
      // 优先沿父装配中心 → 子装配中心的方向，保留装配语义
      dir = p.parentCenter
        ? pc.clone().sub(p.parentCenter).normalize()
        : pc.clone().sub(center).normalize();
    } else {
      dir = pc.clone().sub(center);
      if (dir.lengthSq() < 1e-10) dir.set(0, 1, 0); // 居中零件的回退方向
      dir.normalize();
    }

    // 离中心越远，位移越大；再叠加零件自身尺寸，避免大件压住小件
    const distance = pc.distanceTo(center) / diagonal;
    const sizeFactor = p.worldBox.getSize(new Vector3()).length() / diagonal;
    const amount = diagonal * opts.factor * (0.15 + 0.55 * distance + 0.3 * sizeFactor);

    offsets.set(p.id, dir.multiplyScalar(amount));
  }
  return offsets;
}
```

渲染时：

```ts
// 每个零件保存 basePosition，爆炸只改 position，不改几何
part.object.position.copy(part.basePosition).add(offset);
part.object.updateMatrixWorld();
```

#### 模式

| 模式 | 行为 | 适用 |
| --- | --- | --- |
| 径向 | 从装配中心向外辐射 | 通用，默认 |
| X / Y / Z | 沿单一轴分层 | 板件、机架、长轴装配 |
| 层级 | 按结构树逐级向外 | 多级装配、讲装配关系 |

#### 动画与交互

- 一键：`factor` 从 0 动画到 1，600 ms，`easeInOutCubic`；
- 再点一次：回到 0；
- 滑杆：0–100%，双向绑定；
- 爆炸过程中可继续旋转、缩放，不阻塞；
- 动画用 `requestAnimationFrame` + 单一时间轴，不用每帧重建场景；
- 只更新可见零件的 `position`，隐藏零件跳过；
- 大装配（> 2000 零件）合并为 `InstancedMesh`/`BatchedMesh` 时，用实例矩阵更新，避免逐对象开销。

#### 稳定性与“不重叠”

- 同一文件多次打开，爆炸方向必须一致：所有计算基于导入后的世界坐标，不依赖当前相机；
- 径向模式对居中零件使用固定回退轴（+Y），避免除零抖动；
- 可选“按轴排序”模式：沿爆炸方向按包围盒投影排序，依次累加间距，减少重叠；
- 不做通用碰撞检测（代价高、效果未必好），把“不重叠”作为优化项而非承诺；
- 单零件文件禁用爆炸按钮，提示“当前文件只有一个零件”。

### 6.6 大文件与性能（iOS / Android）

移动端的瓶颈通常在：原生解析、网格数据量、WKWebView/WebView 内存、以及绘制调用数。

| 问题 | 方案 |
| --- | --- |
| 主线程卡顿 | STEP 解析/网格化/测量全部在原生后台线程；进度回调到 SwiftUI |
| 数据复制 | 原生写 `mesh-<id>.bin`，JS 用自定义 scheme `fetch`；不走 JS Bridge 大数组 |
| 三角形太多 | 移动端默认弦高 0.3%–0.5%；只网格化可见/邻近零件；LOD |
| 绘制调用太多 | 静态零件合并 `BatchedMesh`；同几何多实例用 `InstancedMesh` |
| 边线太贵 | 只对可见零件生成；角度阈值 30°；超过 100–200 万三角形关闭实时边线 |
| 拾取慢 | `three-mesh-bvh`；按零件建 BVH；合并后 refit |
| 内存不足 | 原生及时释放 B-Rep/中间网格；WebView 只保留可见网格；监听到内存警告时清缓存 |
| 无法取消 | 原生 job 取消 flag；必要时终止解析线程并重建 |
| 首次加载慢 | 原生预编译 + 网格缓存；二次打开直接读缓存 |
| 反复解析 | 按文件指纹 + 网格质量缓存 `tree.json` / `mesh-*.bin` |

**分级降级策略：**

```text
三角形 < 50 万      → 全量边线 + 高质量材质
50 万 – 100 万      → 边线仅可见零件 + 简化材质
100 万 – 200 万     → 关闭实时边线，改用屏幕空间描边
> 200 万            → 提示“性能模式”，LOD/隐藏小零件；必要时切原生渲染
```

**移动端验收基线：**

| 文件 | 零件数 | 首屏（iPhone 15 / iPad） | 可交互 | 内存 |
| --- | --- | --- | --- | --- |
| 5 MB | 100 | ≤ 2 s | ≤ 3 s | < 400 MB |
| 20 MB | 500 | ≤ 6 s | ≤ 8 s | < 800 MB |
| 50 MB | 2000 | ≤ 15 s | ≤ 20 s | < 1.2 GB |
| 100 MB | 5000 | 给出进度与警告，允许取消 | — | 监控/限制 |

> 已知限制：WKWebView 的内存上限受 iOS 版本/设备影响，50 MB 装配可能产生数百 MB 网格；必须做 LOD、按需加载与释放。若目标 >200 万三角形或频繁被系统杀，升级到 Metal（iOS）/Filament（Android）渲染。

### 6.7 显示与视觉

- 材质：`MeshStandardMaterial`，金属度/粗糙度可调；默认“工程灰”；
- 边线：黑色 1 px（粗线用 `Line2`），只在轮廓和特征边显示；
- 环境：工作室 HDR（低强度）+ 三点光，避免过曝；
- 背景：深灰/浅灰两套，网格地面可选；
- 选择：橙色描边 + 轻微自发光；悬停：浅蓝；
- 隐藏：不渲染；幽灵：透明度 0.25，深度写入关闭；
- 标注：尺寸线 1.5 px，文字 12 px，带白色描边保证可读；
- 抗锯齿：MSAA 4×；高分屏 `devicePixelRatio` 上限 2；
- 色调映射：ACESFilmic，`outputColorSpace = SRGB`。

### 6.8 剖面（V1）

- 最多 3 个裁剪面：XY / YZ / XZ、按面、过三点、面向视图；
- `renderer.localClippingEnabled = true`；
- 封盖：stencil 两遍绘制，支持纯色/按零件色/斜线填充；
- 剖面只影响显示，不影响测量与包围盒；
- 提供“反转方向”“偏移滑杆”“显示剖切框”。

### 6.9 标注持久化

- 文件指纹：`SHA-256(文件字节)`（大文件只哈希前 8 MB + 大小 + 修改时间，避免卡顿）；
- 标注键：文件指纹 + 节点路径 + 实体类型 + 面序号 + 几何指纹；
- 存储：IndexedDB（大）或 localStorage（小）；
- 重新打开时按几何指纹重绑定；失败则标注置灰并提示“几何已变化”；
- 支持导出/导入标注 JSON，便于团队共享（不含原模型）。

### 6.10 导出

- 截图：`renderer.domElement.toDataURL()`，先渲染一帧并保留 drawing buffer；可选 2×/4× 超采样；
- 测量报告：CSV（测量项、数值、单位、方法、时间）+ PDF（截图 + 表格），PDF 用 `jsPDF`；
- BOM：层级、名称、数量、包围盒、体积、材料（若 STEP 有）；
- GLB：`GLTFExporter`，仅当前可见零件与显示网格（不含 B-Rep），用于汇报展示。

### 6.11 安全与隐私

- App 无后端、无账号；文件只在 App 沙盒、原生 OCCT 与 3D 视口内存中处理；
- WKWebView / Android WebView 只加载本地打包资源与自定义 scheme，不加载远程页面；
- 默认零遥测；崩溃报告需用户显式开启，且只上传堆栈，不上传模型或文件名；
- 可完全断网使用；原生内核与 3D 资源随包内置；
- App 不申请网络权限（更新检查默认关闭）；
- 文件通过 iOS document picker / Android SAF 读取，复制到沙盒缓存，解析后按需清理；
- 依赖锁定 + SPM/Gradle/npm 审计，发布前检查供应链。

---

## 7. UX / UI 设计

> 以下为桌面/Web 布局参考；iOS/Android 的触摸布局、底部工具条、Sheet、iPad 三栏见 [MOBILE-STRATEGY.md](MOBILE-STRATEGY.md)。

### 7.1 布局

```text
┌──────────────────────────────────────────────────────────────────┐
│ 文件  视图  显示  测量  爆炸  剖面  截图        [搜索]   ?   ⚙  │
├──────────────┬───────────────────────────────────┬───────────────┤
│ 结构树       │                                   │ 属性 / 测量   │
│ 🔍 搜索      │                                   │ ┌───────────┐ │
│ ▾ 总装配     │           3D 视口                 │ │ 名称       │ │
│   ▾ 子装配   │                                   │ │ 体积       │ │
│     • 零件A  │        [视图立方]                 │ │ 包围盒     │ │
│     • 零件B  │                                   │ │ 三角形数   │ │
│   • 零件C    │                                   │ └───────────┘ │
│              │                                   │ 测量结果卡片  │
├──────────────┴───────────────────────────────────┴───────────────┤
│ 单位 mm │ 三角形 1.2M │ 精确测量：就绪 │ 爆炸 65% │ 渲染 58 fps │
└──────────────────────────────────────────────────────────────────┘
```

### 7.2 关键交互

- 拖拽文件到任意位置打开；空状态给出示例模型；
- 双击零件 = 聚焦；单击 = 选择；右键 = 上下文菜单（隐藏、隔离、测量、复制名称）；
- 结构树悬停 = 3D 高亮；点击 = 选择并定位；
- 测量工具激活后，光标变为十字，可吸附点高亮；
- `Esc` 取消当前工具 / 清除选择；
- `F` 适配视图，`1–5` 显示模式，`M` 测量，`E` 爆炸，`H` 隐藏，`I` 隔离，`U` 全部显示；
- 所有耗时操作有进度条与取消按钮；
- 错误信息说人话：不是“OCCT exception”，而是“该 STEP 文件包含无法三角化的曲面，已跳过 3 个面”。

### 7.3 新手引导

首次打开时用 3 步提示：

1. 左侧是装配结构，点击眼睛隐藏零件；
2. 顶部“测量”可以量距离、半径、角度；
3. “爆炸”一键展开装配，拖动滑杆调节幅度。

### 7.4 国际化与可访问性

- 中 / 英双语，文案集中管理；
- 键盘可达，焦点可见；
- 颜色不作为唯一信息载体（显隐、精确/近似都有图标/文字）；
- 支持系统减少动效偏好。

---

## 8. 性能与验收

> 以下为 Web/PWA 备选的指标；iOS/Android 指标见 6.6 与 [MOBILE-STRATEGY.md](MOBILE-STRATEGY.md)。

### 8.1 指标

| 指标 | 目标 |
| --- | --- |
| 首屏可交互（20 MB / 500 零件） | ≤ 8 s |
| 首屏可交互（50 MB / 2000 零件） | ≤ 20 s |
| 旋转/缩放帧率（200 万三角形） | ≥ 45 fps |
| 拾取延迟 | ≤ 50 ms |
| 精确测量延迟（内核就绪后） | ≤ 300 ms |
| 内存（50 MB 文件） | ≤ 1.5 GB |
| 崩溃率 | < 0.5% |
| 测量数值误差（解析几何） | 0（显示精度内） |
| 冷启动（PWA 已缓存） | ≤ 2 s |

### 8.2 测试语料

| 类型 | 用途 |
| --- | --- |
| OCCT 官方 `as1_pe_203.stp` | 标准装配、结构树、颜色 |
| 10 mm 立方体 | 距离、包围盒、体积基准 |
| R5 圆柱 / 球 / 圆锥 | 半径、面积、体积基准 |
| 英寸单位文件 | 单位换算 |
| 嵌套实例装配 | 实例路径、显隐、爆炸 |
| 面级颜色 AP214 | 颜色分组 |
| AP242（含 PMI） | 兼容性、PMI 列表 |
| 破面 / 空文件 / 非 STEP | 错误处理 |
| 50 MB / 2000 零件 | 性能与内存 |

### 8.3 自动化测试

- **单元测试**：爆炸偏移、单位换算、树构建、三态显隐、面区间二分；
- **黄金值测试**：固定 STEP + 固定查询 → 期望数值（10.000、5.000、90.000）；
- **E2E**：打开 → 树可见 → 隐藏 → 测量 → 爆炸 → 截图，Playwright；
- **视觉回归**：关键视角截图对比，阈值 1%；
- **性能基准**：CI 中跑导入耗时与内存，超过阈值告警。

---

## 9. 路线图

### 9.1 Web/PWA 备选路线（非当前主计划）

| 阶段 | 周期 | 交付物 | 退出标准 |
| --- | --- | --- | --- |
| **P0 技术预研** | 1 周 | 导入 + 树 + 拾取 + 测量的最小 spike | 面 ID 映射可行；50 MB 能打开；性能达标 |
| **P1 查看器骨架** | 2 周 | 文件打开、Three.js 场景、结构树、显隐、视图 | 能顺畅查看 20 MB 装配 |
| **P2 精确测量** | 2 周 | 内核 Worker、吸附、6 类测量、标注 | 黄金值全部通过 |
| **P3 爆炸图 + 显示** | 1.5 周 | 5 种爆炸模式、动画、滑杆、显示模式 | 2000 零件 45 fps |
| **P4 性能与健壮性** | 1.5 周 | 大文件降级、取消、错误处理、内存优化 | 50 MB / 15 s；无崩溃 |
| **P5 Web 发布** | 1 周 | PWA、文档、示例、i18n | 浏览器可访问 |

### 9.2 人力（iOS 优先）

| 角色 | 投入 | 职责 |
| --- | --- | --- |
| iOS / SwiftUI | 1.0 FTE | 原生 UI、WKWebView、文件/分享、上架 |
| Android / Compose | 0.5 FTE（后段） | Android 壳、WebView、JNI |
| OCCT / C++ | 1.0 FTE | xcframework/.so、C API、测量封装 |
| Web / 3D | 0.5 FTE | Three.js 视口、RPC、标注 |
| 设计 / QA | 0.3–0.5 FTE | iPhone/iPad/Android 适配、测试 |

单人开发：iOS 约 20–26 周；Android 再 +10–14 周。

### 9.3 成本

| 项 | 年成本 |
| --- | --- |
| 软件 / 库 | 0（全部开源） |
| Apple Developer | 99 美元 |
| Google Play | 25 美元（一次性） |
| 域名 / 文档站 | ~12–60 美元 |
| CI（macOS + Android） | 0–100 美元/月（按用量） |
| **合计** | **< 1,500 美元 / 年**（主要是开发时间） |

### 9.4 iOS 优先路线（当前主计划）

| 阶段 | 周期 | 交付 |
| --- | --- | --- |
| **I0 原型** | 2 周 | SwiftUI 壳 + WKWebView + Three.js 示例网格 + 文件选择 |
| **I1 原生内核** | 4–5 周 | OCCT xcframework + C API + 树/网格/测距 |
| **I2 功能** | 3–4 周 | 显隐/隔离、爆炸动画、测量标注、截图/分享 |
| **I3 打磨** | 2–3 周 | iPad 布局、性能/内存、文件关联、TestFlight |
| **I4 上架** | 1–2 周 | App Store 审核、隐私、许可、文案 |
| **A0–A2 Android** | 6–8 周 | Compose 壳 + 同一 3D 视口 + JNI OCCT，功能子集 |

> 详细拆解、桥接协议、性能预算见 [MOBILE-STRATEGY.md](MOBILE-STRATEGY.md)。

---

## 10. 风险与对策

| 风险 | 影响 | 概率 | 对策 |
| --- | --- | --- | --- |
| WKWebView 大网格内存 | 渲染进程被杀 | 高 | 原生解析 + 网格缓存 + LOD + 只加载可见零件；超过 200 万三角形上 Metal |
| 原生 OCCT 构建/桥接复杂 | iOS/Android 延期 | 高 | 先做最小 C API；只用 STEP+XCAF+测量+网格化子集；CI 缓存 |
| 面/边 ID 跨原生与 Web 不一致 | 测量错面 | 中 | 统一遍历顺序 + 几何指纹；黄金值测试 |
| 网格化出现空洞/破面 | 显示“透视” | 中 | 调整弦高；`BRepMesh` 重试；提示跳过面数 |
| 精确测量性能差 | 点击后卡顿 | 中 | 近似先出、精确异步；缓存；复杂曲面可取消 |
| 拾取点与真实曲面偏差 | 点对点测量不准 | 中 | 投影到曲面；偏差超阈值提示 |
| iOS LGPL 合规 | 上架/法律风险 | 中 | 动态 framework 或提供 relinkable 材料；开源+许可证；必要时商业许可 |
| 大装配绘制调用过多 | 帧率低 | 高 | BatchedMesh/InstancedMesh；边线降级；LOD |
| iOS/Android WebView 差异 | 3D 显示异常 | 中 | 真机回归；关键路径降级；WebGL2 能力检测 |
| 用户对“精确”预期过高 | 投诉 | 中 | 明确 exact/approx 标识与精度说明 |
| 范围蔓延 | 延期 | 高 | iOS 先锁 5 个核心功能；Android 只做子集 |

---

## 11. 开源与许可

### 11.1 许可结构

| 组件 | 许可 | 义务 |
| --- | --- | --- |
| AssemView 自有代码 | GPL-3.0-only | 分发修改版时提供对应源码并继续使用 GPL-3.0-only |
| OCCT | LGPL-2.1-only + OCCT Exception 1.0 | 允许动态链接；修改 OCCT 需开源修改部分；静态链接需可重链接材料 |
| occt-import-js（仅 Web 可选） | LGPL-2.1 | 同上；保留 LICENSE |
| opencascade.js（仅 Web 可选） | LGPL-2.1 | 同上；保留 LICENSE |
| Three.js | MIT | 保留声明 |
| SwiftUI / Compose / Kotlin | 平台 SDK 许可 | 保留声明 |

合规做法：

- 自有代码以 **GPL-3.0-only** 发布，每次二进制发布同时提供完整对应源码和构建脚本；
- iOS 优先用**动态 framework**；如静态链接 OCCT，提供可重链接的目标文件/源码/构建脚本；
- Android 用 `.so` 动态链接；随包附 OCCT 许可证；
- Web/WASM 作为独立模块动态加载，不静态编进主 bundle；
- 随应用提供 `THIRD-PARTY-NOTICES.md` 与各库完整许可证文本；
- 提供 OCCT 源码获取地址与构建脚本；
- 不修改 OCCT 源码；如修改，公开修改部分；
- “关于”页面列出所有开源组件；
- App Store 二进制由版权人按单独条款发布；外部贡献必须先完成可支持再许可的 CLA 或版权转让；
- 若闭源商业发行或上架限制严格的商店，向 Open Cascade SAS 购买商业许可，或做专项法律评估。

> 以上为工程建议，不构成法律意见；正式发布前建议做一次开源合规审查。

### 11.2 免费如何持续

- 核心永久免费、开源；
- GitHub Sponsors / 爱发电 / Open Collective；
- 可选付费（不影响核心）：团队标注共享、批量报告、私有部署支持、定制开发；
- 不卖用户数据，不做默认遥测；
- 如果商业化，优先“服务”而不是“功能锁”。

### 11.3 社区

- 仓库含 `CONTRIBUTING.md`、`CODE_OF_CONDUCT.md`、issue 模板；
- 提供 3 个示例 STEP（ Cube、法兰装配、减速箱）；
- 公开 roadmap 与性能基准；
- 每个 release 附 changelog 与已知问题。

---

## 12. 下一步（立即可做）

### 12.1 本周

- [ ] 确认关键决策：iOS 最低版本 / 是否首版支持 iPad / 最大文件 / 是否需要 AP242 PMI；
- [ ] 建仓库骨架：`core/`（C++）+ `viewer/`（TS）+ `ios/`（SwiftUI）+ `android/`（后接）；
- [ ] 用 OCCT 8.0.2 编译 iOS 最小 xcframework（STEP + XCAF + 测量 + 网格化）；
- [ ] 写最小 C API：`open / tree / tessellate / measure`；
- [ ] SwiftUI 壳 + WKWebView + Three.js 载入示例网格；
- [ ] 用 `as1_pe_203.stp` 跑通“打开 → 树 → 测距 → 爆炸”；
- [ ] 验证 50 MB 装配在 iPhone/iPad 的内存与帧率 → **Go / No-Go**。

### 12.2 预研问题清单（iOS 优先）

1. OCCT 8.0.2 的 iOS xcframework 体积、构建时间、arm64 模拟器切片是否正常？
2. WKWebView + Three.js 在 iPhone 15 / iPad 上渲染 100 万三角形时的内存与帧率？
3. 原生 OCCT 解析 50 MB / 2000 件装配的耗时与内存峰值？
4. C API 桥接 + 二进制网格缓存的吞吐如何？大网格是否必须走本地 URL？
5. `BRepExtrema_DistShapeShape` 对自由曲面的耗时分布？
6. 爆炸图在 2000 零件下用逐对象 position 更新是否足够？
7. iOS LGPL 静态/动态链接的合规路径是否确定？
8. Android 16 KB 页 + arm64 的 OCCT `.so` 构建是否顺利？

### 12.3 建议的第一个里程碑（iOS 2 周 demo）

**可演示内容：**

- iPhone 上从 Files 选择 STEP → 3 秒内看到模型；
- SwiftUI 结构树可展开、隐藏零件；
- 点击两个面 → 显示最短距离与 3D 尺寸线；
- 点击“爆炸” → 动画展开，滑杆可调；
- 全程无网络请求；
- TestFlight 内测包。

这个 demo 足以验证 iOS 产品价值与全部技术风险。

---

## 附录 A：关键代码草图

### A.1 精确测量 Worker 接口

```ts
// kernel.worker.ts（示意）
import initOpenCascade from 'opencascade.js';

let oc: any;
let doc: any;

self.onmessage = async (e) => {
  const msg = e.data;

  if (msg.type === 'load') {
    oc ??= await initOpenCascade();
    // 构造器/方法可能带 _1、_2 等重载后缀，以实际绑定为准
    const reader = new oc.STEPCAFControl_Reader();
    reader.SetNameMode(true);
    reader.SetColorMode(true);
    // reader.ReadFile(...) / reader.ReadStream(...)
    // reader.Transfer(doc)  →  TDocStd_Document
    // 建立 label → shape 映射，并缓存面/边遍历顺序
    self.postMessage({ type: 'ready', faceCount: /* ... */ });
    return;
  }

  if (msg.type === 'measure') {
    const { a, b } = msg;
    const shapeA = resolveShape(a);
    const shapeB = b ? resolveShape(b) : null;

    const dist = new oc.BRepExtrema_DistShapeShape(shapeA, shapeB);
    dist.Perform();

    if (!dist.IsDone()) {
      self.postMessage({ type: 'result', id: msg.id, error: 'MEASURE_FAILED' });
      return;
    }

    self.postMessage({
      type: 'result',
      id: msg.id,
      value: dist.Value(),
      p1: toArray(dist.PointOnShape1(1)),
      p2: toArray(dist.PointOnShape2(1)),
      exact: true,
    });
  }
};
```

### A.2 结构树三态显隐

```ts
function getNodeState(node: AssemblyNode, hidden: Set<NodeId>): 'on' | 'off' | 'mixed' {
  if (hidden.has(node.id)) return 'off';
  const childStates = node.children.map((c) => getNodeState(nodes[c], hidden));
  if (childStates.length === 0) return 'on';
  const on = childStates.filter((s) => s === 'on').length;
  if (on === 0) return 'off';
  return on === childStates.length ? 'on' : 'mixed';
}

function setSubtreeVisible(node: AssemblyNode, visible: boolean, hidden: Set<NodeId>) {
  visible ? hidden.delete(node.id) : hidden.add(node.id);
  node.children.forEach((c) => setSubtreeVisible(nodes[c], visible, hidden));
}
```

### A.3 面区间二分查找

```ts
function findFaceIndex(faces: MeshRecord['faces'], triangleIndex: number): number {
  let lo = 0;
  let hi = faces.length - 1;
  while (lo <= hi) {
    const mid = (lo + hi) >> 1;
    const f = faces[mid];
    if (triangleIndex < f.first) hi = mid - 1;
    else if (triangleIndex > f.last) lo = mid + 1;
    else return mid;
  }
  return -1;
}
```

---

## 附录 B：参考资料

- OpenCascade Technology：<https://www.opencascade.com/>
- occt-import-js：<https://github.com/kovacsv/occt-import-js>
- opencascade.js：<https://github.com/donalffons/opencascade.js>
- Three.js：<https://threejs.org/>
- three-mesh-bvh：<https://github.com/gkjohnson/three-mesh-bvh>
- OCCT 测量 API：`BRepExtrema_DistShapeShape`、`BRepGProp`、`BRepAdaptor_Surface`
- STEP AP242：<https://www.iso.org/standard/66654.html>

---

## 附录 C：待确认事项

| # | 问题 | 默认建议 |
| --- | --- | --- |
| 1 | 先做 iOS 还是 Android？ | iOS 优先，Android 后补 6–8 周 |
| 2 | iOS 最低版本 / 是否支持 iPad？ | iOS 16+；首版支持 iPad 分栏 |
| 3 | 是否需要 AP242 PMI？ | V1 先列表展示，不画 3D 标注 |
| 4 | 是否要支持 IGES/BREP？ | 复用内核，V1 低成本加入 |
| 5 | 界面语言？ | 英文默认，简体中文本地化 |
| 6 | 是否允许匿名崩溃统计？ | 默认关闭，设置中可选 |
| 7 | 自有代码许可证？ | GPL-3.0-only |
| 8 | App 名称是否可用？ | 发布前做商标与域名检索 |

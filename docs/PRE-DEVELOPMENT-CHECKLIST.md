# 正式编码前的准备清单

> 版本：v0.1 · 2026-12-04  
> 前提：**iOS 优先，Android 次要，不做桌面端**；OCCT 8.0.2 源码已就位；3D 用 Three.js + WKWebView；几何用原生 OCCT。

---

## 0. 先看结论

正式写业务代码前，先把三件事定下来，否则后面会返工：

1. **产品边界**：最大文件、最大三角形、iOS 最低版本、iPad 是否首版支持、MVP 到底做哪几个功能；
2. **账号与法务**：Apple Developer、Bundle ID、App 名称、OCCT LGPL 分发方式、隐私政策；
3. **技术预研 Go/No-Go**：OCCT iOS xcframework 能编出来、50 MB 装配能在真机打开、WKWebView 能跑 100 万三角形。

建议先做 **1–2 周预研**，通过后再进入正式编码。

---

## 1. 产品决策（P0，1–2 天）

| 决策 | 建议默认值 | 影响 |
| --- | --- | --- |
| App 名称 | AssemView（待商标/商店检索） | Bundle ID、App Store、域名 |
| Bundle ID | `com.<你的团队>.assemview` | 签名、推送、App Store |
| iOS 最低版本 | **iOS 16+** | SwiftUI/WKWebView API、设备覆盖 |
| iPad | **首版支持**，三栏布局 | 设计、测试、上架截图 |
| Android | iOS 稳定后 6–8 周 | 人力、Play Console |
| 最大文件 | **50 MB / 2000 零件** | 内存、性能、错误提示 |
| 最大三角形 | iPhone 100 万 / iPad 200 万 | LOD、渲染方案 |
| MVP 功能 | 打开、树、显隐/隔离、测距/长度/半径/角度、包围盒、爆炸、截图/分享 | 范围冻结 |
| 非目标 | 编辑、原生 CAD 格式、云、桌面、BOM/报告（V1） | 防止蔓延 |
| 单位 | 内部 mm，显示 mm/cm/m/in | 测量、UI |
| 语言 | 英文默认 + 简体中文本地化 | 文案、截图 |
| AP242 PMI | V1 只列表，不画 3D 标注 | 范围 |

**产出：**

- 一页《MVP 范围冻结》；
- 一页《验收标准》（打开 50 MB ≤15 s、测距 ≤300 ms、100 万三角形 ≥30 fps 等）；
- 一份《非目标清单》。

---

## 2. 账号、法务与商务（P0，越早越好）

### 2.1 Apple

- [ ] 注册 **Apple Developer Program**（个人 99 美元/年；公司需要 D-U-N-S，周期更长）；
- [ ] 确认 Team ID、Bundle ID、App Store Connect 访问权限；
- [ ] 准备分发证书 / Provisioning Profile / App Store Connect API Key；
- [ ] 确认税务、银行账户信息（付费 App 才需要，免费也要填）；
- [ ] 在 App Store Connect 先占一个 App 记录（名称、Bundle ID、SKU）。

### 2.2 名称与商标

- [ ] 检索 “AssemView” 商标、域名、App Store 是否重名；
- [ ] 确定 App 图标、主色、启动屏；
- [ ] 准备隐私政策 URL、支持 URL、可选营销 URL。

### 2.3 OCCT 许可（关键）

- [ ] 决定 iOS 用 **动态 framework** 还是 **静态链接 + relinkable 材料**；
- [ ] 决定 Android 用 `.so` 动态链接；
- [ ] 准备 `THIRD_PARTY_LICENSES.md`、OCCT LGPL 文本、源码获取地址、构建脚本；
- [ ] 如果闭源商业发行，评估 OCCT 商业许可；
- [ ] 正式上架前做一次开源合规审查（工程建议，不构成法律意见）。

### 2.4 隐私与合规

- [ ] 隐私政策：不采集、不上传模型、无账号、无默认遥测；
- [ ] App Store 隐私清单（Privacy Manifest）：不跟踪、不采集；
- [ ] 加密出口合规（无自定义加密，按豁免回答）；
- [ ] Android Data Safety（后补）。

**产出：**

- Apple 账号可用、Bundle ID 已占；
- LGPL 分发方案书面化；
- 隐私政策/支持页初稿。

---

## 3. 技术预研（P0，1–2 周）

### 3.1 OCCT iOS 构建

- [ ] 用 CMake + Xcode 编译最小子集：`TKernel/TKMath/TKG2d/TKG3d/TKGeomBase/TKBRep/TKTopAlgo/TKMesh/TKDESTEP/TKXCAF`；
- [ ] 产出 **xcframework**：arm64 真机 + arm64 模拟器；
- [ ] 记录：编译时间、xcframeworks 体积、链接后 App 体积增量；
- [ ] 写最小 C API：`open / tree / tessellate / measure / close`；
- [ ] 用 `as1_pe_203.stp` 验证：18 solids、160 faces、名称/层级、测距；
- [ ] 用立方体/圆柱验证：10.000、R5、体积 1000。

### 3.2 WKWebView + Three.js

- [ ] SwiftUI 壳 + `UIViewRepresentable(WKWebView)`；
- [ ] 载入 100 万三角形测试网格，记录 iPhone/iPad 帧率、内存；
- [ ] 验证自定义 scheme `assemview://mesh/<id>` 读取二进制；
- [ ] 验证 JS → 原生测距 RPC、原生 → JS 标注；
- [ ] 验证 WebGL2 能力、上下文丢失恢复。

### 3.3 大文件

- [ ] 50 MB / 2000 件装配：原生解析耗时、内存峰值；
- [ ] 100 MB / 5000 件：是否能给出进度/取消；
- [ ] 空网格/OOM/破面检测；
- [ ] 二次打开缓存命中时间。

### 3.4 桥接与数据

- [ ] 网格二进制格式 v0（magic/version/positions/normals/indices/face ranges）；
- [ ] JSON schema v0（树、测量结果、错误码）；
- [ ] 线程模型：一文档一 job，OCCT 调用串行化；
- [ ] 取消、进度、错误传播；
- [ ] 大网格不走 Bridge 的验证。

### 3.5 Go/No-Go 标准

| 项 | 通过标准 |
| --- | --- |
| OCCT iOS 构建 | 真机可链接、可读 STEP、可测距 |
| App 体积增量 | ≤ 80 MB（未压缩） |
| 50 MB 装配 | ≤ 15 s 打开，≤ 1.2 GB 内存 |
| WKWebView | 100 万三角形 ≥ 30 fps |
| 桥接 | 100 MB 网格数据不卡死、不爆内存 |
| LGPL | 动态/静态方案可执行 |

> 任何一项不通过，先调整方案（缩小文件上限、换渲染、换链接方式），不要带着风险进入正式编码。

---

## 4. 工具链与环境（P0）

### iOS

- [ ] macOS + Xcode（固定版本，写入 README）；
- [ ] CMake（固定最低版本）；
- [ ] Swift 版本/语言模式（Swift 6 严格并发 vs Swift 5，先定）；
- [ ] SwiftLint / swift-format；
- [ ] 真机：至少一台 iPhone、一台 iPad（模拟器不能验证内存/GPU）。

### Android（后补）

- [ ] Android Studio + JDK；
- [ ] SDK + **NDK r28+**（16 KB 页）；
- [ ] Gradle / AGP 版本；
- [ ] 中端真机一台；
- [ ] Play Console 账号（25 美元）。

### 3D / Web

- [ ] Node 20+ / pnpm；
- [ ] Three.js / three-mesh-bvh 版本锁定；
- [ ] Vitest + Playwright（viewer 包）；
- [ ] 本地静态服务器/自定义 scheme 调试方案。

### CI

- [ ] GitHub Actions：macOS runner 编 iOS、Android runner 编 AAB；
- [ ] OCCT 构建缓存（源码 + CMake 产物）；
- [ ] 代码签名密钥/证书安全存储；
- [ ] TestFlight 上传（fastlane 或 xcrun altool）；
- [ ] 单元测试、黄金值测试、构建校验。

---

## 5. 架构与接口（P0，与预研并行）

- [ ] ADR-001：iOS = SwiftUI + WKWebView + 原生 OCCT；
- [ ] ADR-002：3D 视口用 Three.js，不写 Metal（首版）；
- [ ] ADR-003：网格走二进制缓存 + 自定义 scheme；
- [ ] C API v0 契约：函数、参数、返回值、内存所有权、错误码；
- [ ] JSON schema v0 + 版本号；
- [ ] 网格二进制格式 v0 + 版本号；
- [ ] 实体 ID 规则：节点路径 + 面/边序号 + 几何指纹；
- [ ] 坐标系与单位：内部 mm、右手系、Y-up 还是 Z-up（与 STEP/Three.js 对齐）；
- [ ] 线程模型：串行 OCCT 调用、后台 job、取消；
- [ ] 缓存目录/Key/失效/清理策略；
- [ ] 错误分类与用户文案（解析失败、OOM、破面、无测量结果、不支持）；
- [ ] WKWebView 安全：只加载本地资源、禁止远程导航、自定义 scheme 校验；
- [ ] 状态持久化：最近文件、设置、测量标注；
- [ ] 日志：本地、可导出、不含模型数据。

---

## 6. 设计与 UX（P0/P1）

- [ ] iPhone 线框图：3D 全屏、底部工具条、树 Sheet、测量卡片、爆炸滑杆；
- [ ] iPad 线框图：三栏、检查器、Pencil/键鼠；
- [ ] 首次打开/空状态/加载/错误/权限提示；
- [ ] 文件打开流程（Files、分享、最近文件）；
- [ ] 测量流程（选实体→预览→精确值→固定/删除）；
- [ ] 显隐/隔离/幽灵模式；
- [ ] 爆炸动画与滑杆；
- [ ] 设置（单位、精度、主题、语言）；
- [ ] 设计 token：颜色、字号、间距、圆角、图标；
- [ ] 深色/浅色、动态字体、VoiceOver 标签；
- [ ] 中文/英文术语表（结构树、爆炸图、隔离、包围盒、精确/近似、装配、实例、面、边、顶点、吸附）；
- [ ] 触觉反馈规范；
- [ ] 手势规范：单指旋转、双指缩放/平移、长按菜单、放大镜。

---

## 7. 测试资产（P0）

### 7.1 STEP 语料

| 文件 | 用途 | 来源/许可 |
| --- | --- | --- |
| `as1_pe_203.stp` | AP203 装配、树、颜色、测距 | occt-import-js 测试集 |
| AP214 装配（`as1-oc-214.stp`） | 颜色/实例 | occt-import-js |
| AP242 样本 | AP242 兼容性 | 需找可再分发样本 |
| 10 mm 立方体 | 距离/体积/包围盒黄金值 | 自建 |
| R5 圆柱 | 半径/面积/体积 | 自建 |
| 英寸单位文件 | 单位换算 | 自建/公开 |
| 单零件 | 爆炸提示 | 自建 |
| 破面/空文件/非 STEP | 错误处理 | 自建 |
| 50 MB / 2000 件 | 性能/内存 | 公开装配或客户授权 |
| 自由曲面件（叶轮等） | 精确测距/性能 | 公开样本 |

- [ ] 所有样本确认可再分发/仅内部测试；
- [ ] 大文件不提交 Git，放外部存储或下载脚本；
- [ ] 记录每个文件的预期：零件数、面数、包围盒、关键测量值。

### 7.2 黄金值

- [ ] 10 mm 立方体：距离 10.000、体积 1000.000；
- [ ] R5 圆柱：半径 5.000；
- [ ] 90° 两面：90.000°；
- [ ] 英寸→mm：25.4；
- [ ] `as1`：18 solids / 160 faces、最小正距离 151.911（参考）。

### 7.3 设备矩阵

- [ ] iPhone SE（小屏/低内存）；
- [ ] iPhone 15/16（主力）；
- [ ] iPad（10 代或 Air）；
- [ ] iPad Pro（大屏/性能）；
- [ ] 中端 Android（后补）。

---

## 8. 发布素材（P1，编码中准备）

- [ ] App 图标 1024×1024、启动屏；
- [ ] App Store 截图（iPhone 6.9"/6.5"，iPad 13"，按当前要求）；
- [ ] App Preview 视频（可选）；
- [ ] 标题、副标题、描述、关键词；
- [ ] 分类：Productivity / Graphics & Design；
- [ ] 年龄分级 4+；
- [ ] 隐私政策/支持 URL；
- [ ] TestFlight 内测说明、审核备注、示例 STEP；
- [ ] Android Play 素材（后补）；
- [ ] 版本号/构建号规则。

---

## 9. 工程规范（P1）

- [ ] 仓库结构：`core/`、`viewer/`、`ios/`、`android/`、`proto/`、`docs/`；
- [ ] 分支策略（trunk-based 或 main + feature）；
- [ ] PR 模板、Issue 模板、ADR 目录；
- [ ] SwiftLint / ktlint / ESLint / clang-format；
- [ ] Conventional Commits；
- [ ] 版本号与 CHANGELOG；
- [ ] Definition of Done：测试、性能、可访问性、许可、文案；
- [ ] 大文件/密钥不入库；
- [ ] 备份与远程仓库。

---

## 10. 团队与计划（P0）

| 角色 | 投入 | 关键职责 |
| --- | --- | --- |
| iOS / SwiftUI | 1.0 | 原生壳、WKWebView、文件/分享、上架 |
| C++ / OCCT | 1.0 | xcframework、C API、测量、性能 |
| Web / 3D | 0.5 | Three.js 视口、RPC、标注 |
| 设计 / QA | 0.3–0.5 | iPhone/iPad 设计、真机测试 |

- [ ] 固定每周节奏：周一计划、周五 demo；
- [ ] 风险登记表（内存、LGPL、审核、构建、范围）；
- [ ] 预算：Apple 99、Google 25、CI、法务、设备。

---

## 11. 正式编码前的 Go/No-Go 清单

全部打勾再开始业务代码：

- [ ] MVP 范围冻结，非目标写清楚；
- [ ] App 名称/Bundle ID/Apple 账号可用；
- [ ] LGPL 分发方案确定（动态 framework 或 relinkable）；
- [ ] 隐私政策/支持页初稿；
- [ ] OCCT iOS xcframework 真机可链接、可读 STEP、可测距；
- [ ] 50 MB / 2000 件装配在真机打开 ≤15 s、内存 ≤1.2 GB；
- [ ] WKWebView 100 万三角形 ≥30 fps；
- [ ] 自定义 scheme 大网格读取通过；
- [ ] C API v0 + JSON/二进制格式 v0 冻结；
- [ ] STEP 语料 + 黄金值 + 设备矩阵就绪；
- [ ] iPhone/iPad 真机可用；
- [ ] CI/TestFlight 可跑通；
- [ ] iPhone/iPad 核心流程线框图评审通过。

---

## 12. 建议的两周预研排期

| 天 | 任务 |
| --- | --- |
| D1–D2 | Apple 账号/名称/Bundle ID；LGPL 方案；范围冻结 |
| D3–D4 | OCCT iOS 最小构建 + xcframework |
| D5–D6 | C API + `as1` 读树/测距；立方体/圆柱黄金值 |
| D7–D8 | SwiftUI + WKWebView + Three.js 100 万三角形真机测试 |
| D9–D10 | 自定义 scheme 网格读取 + 测量 RPC |
| D11–D12 | 50 MB 装配解析/内存/缓存 |
| D13 | 设计评审、测试语料核对 |
| D14 | Go/No-Go 评审：通过则进入 I0/I1 |

---

## 13. 可以后补的

- Android Play Console 与 Compose UI（iOS 稳定后）；
- 剖面、报告、BOM、面级隐藏；
- 崩溃统计/分析（默认关闭，需隐私评估）；
- 英文以外语言；
- Web/PWA 入口；
- 营销站、视频、Community。

> 原则：**先把“打开-树-量-炸”在真机上跑通，再谈扩展。**

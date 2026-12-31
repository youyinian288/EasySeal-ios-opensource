<div align="center">

# EasySeal（电子公章大师）

**100% 本地离线运行的 iOS / iPadOS / Mac Catalyst 电子印章制作与 PDF 盖章签名应用 · 核心代码 GPL-3.0 开源可审计**

[English](README.md) | **简体中文** | [日本語](README.ja.md)

[![Web 在线版](https://img.shields.io/badge/Web%20在线版-seal.oncebench.com-CA2C1D?logo=googlechrome&logoColor=white)](https://seal.oncebench.com/)
[![App Store](https://img.shields.io/badge/App%20Store-Download-0D96F6?logo=apple&logoColor=white)](https://apps.apple.com/app/id1539241240)
[![iOS Build Check](https://github.com/youyinian288/EasySeal-ios-opensource/actions/workflows/ios-build.yml/badge.svg)](https://github.com/youyinian288/EasySeal-ios-opensource/actions/workflows/ios-build.yml)
[![License: GPL v3](https://img.shields.io/badge/License-GPLv3-blue.svg)](LICENSE)
[![Platform](https://img.shields.io/badge/Platform-iOS%20%7C%20iPadOS%2018.0%2B%20%7C%20Mac%20Catalyst-lightgrey.svg)](https://developer.apple.com/ios/)
[![Languages](https://img.shields.io/badge/Languages-8%20(incl.%20RTL)-orange.svg)](#多语言与多端适配)
[![Version](https://img.shields.io/badge/Version-1.5.6-red.svg)](CHANGELOG.md)

</div>

---

## 目录

- [应用截图（中 / 英 / 日）](#应用截图--screenshots--スクリーンショット)
- [为什么开源与隐私审计指南](#为什么开源与隐私审计指南)
- [开源版 vs App Store 官方版](#开源版-vs-app-store-官方版)
- [核心功能一览](#核心功能一览)
- [技术栈与架构](#技术栈与架构)
- [编译与运行](#编译与运行)
- [常见问题（FAQ）](#常见问题faq)
- [相关项目与生态](#相关项目与生态)
- [开源协议与版权声明](#开源协议与版权声明)

---

## 应用截图 / Screenshots / スクリーンショット

> 点击任意截图即可前往 App Store 下载官方发行版 / Click any screenshot to open on the App Store / 画像をクリックすると App Store が開きます

### 简体中文 · [前往 App Store 下载](https://apps.apple.com/cn/app/id1539241240)

<table>
  <tr>
    <td align="center" width="25%">
      <a href="https://apps.apple.com/cn/app/id1539241240">
        <img src="docs/screenshots/zh-Hans/01-home.png" alt="我的印章" width="210" />
      </a>
      <br /><sub><b>我的印章</b></sub>
    </td>
    <td align="center" width="25%">
      <a href="https://apps.apple.com/cn/app/id1539241240">
        <img src="docs/screenshots/zh-Hans/02-templates.png" alt="印章模板库" width="210" />
      </a>
      <br /><sub><b>多行业印章模板</b></sub>
    </td>
    <td align="center" width="25%">
      <a href="https://apps.apple.com/cn/app/id1539241240">
        <img src="docs/screenshots/zh-Hans/03-editor.png" alt="印章精细编辑" width="210" />
      </a>
      <br /><sub><b>参数精细编辑</b></sub>
    </td>
    <td align="center" width="25%">
      <a href="https://apps.apple.com/cn/app/id1539241240">
        <img src="docs/screenshots/zh-Hans/05-signed.png" alt="PDF 合同盖章" width="210" />
      </a>
      <br /><sub><b>PDF 离线盖章签署</b></sub>
    </td>
  </tr>
</table>

### English · [Download on the App Store](https://apps.apple.com/us/app/id1539241240)

<table>
  <tr>
    <td align="center" width="25%">
      <a href="https://apps.apple.com/us/app/id1539241240">
        <img src="docs/screenshots/en-US/01-home.png" alt="My Stamps" width="210" />
      </a>
      <br /><sub><b>My Stamps</b></sub>
    </td>
    <td align="center" width="25%">
      <a href="https://apps.apple.com/us/app/id1539241240">
        <img src="docs/screenshots/en-US/02-templates.png" alt="Stamp Templates" width="210" />
      </a>
      <br /><sub><b>Industry Stamp Library</b></sub>
    </td>
    <td align="center" width="25%">
      <a href="https://apps.apple.com/us/app/id1539241240">
        <img src="docs/screenshots/en-US/03-editor.png" alt="Stamp Editor" width="210" />
      </a>
      <br /><sub><b>Custom Table &amp; Ink Editor</b></sub>
    </td>
    <td align="center" width="25%">
      <a href="https://apps.apple.com/us/app/id1539241240">
        <img src="docs/screenshots/en-US/05-signed.png" alt="PDF Stamping" width="210" />
      </a>
      <br /><sub><b>Offline PDF Stamping</b></sub>
    </td>
  </tr>
</table>

### 日本語 · [App Store でダウンロード](https://apps.apple.com/jp/app/id1539241240)

<table>
  <tr>
    <td align="center" width="25%">
      <a href="https://apps.apple.com/jp/app/id1539241240">
        <img src="docs/screenshots/ja/01-home.png" alt="マイ印鑑" width="210" />
      </a>
      <br /><sub><b>マイ印鑑</b></sub>
    </td>
    <td align="center" width="25%">
      <a href="https://apps.apple.com/jp/app/id1539241240">
        <img src="docs/screenshots/ja/02-templates.png" alt="印鑑テンプレート" width="210" />
      </a>
      <br /><sub><b>和暦日付印・ビジネス印</b></sub>
    </td>
    <td align="center" width="25%">
      <a href="https://apps.apple.com/jp/app/id1539241240">
        <img src="docs/screenshots/ja/03-editor.png" alt="印鑑エディタ" width="210" />
      </a>
      <br /><sub><b>細かな文字・書体調整</b></sub>
    </td>
    <td align="center" width="25%">
      <a href="https://apps.apple.com/jp/app/id1539241240">
        <img src="docs/screenshots/ja/05-signed.png" alt="PDF 押印" width="210" />
      </a>
      <br /><sub><b>PDF 契約書へのオフライン押印</b></sub>
    </td>
  </tr>
</table>

---

## 为什么开源与隐私审计指南

电子印章与合同 PDF 签署高度敏感。EasySeal 将全部核心实现公开在 GPL-3.0 协议下，方便任何个人或企业安全团队直接审计代码：

| 审计维度 | 实现方式 | 代码定位 |
|---|---|---|
| **零云端上传** | 印章制作、图像扣底、PDF 盖章、骑缝章、手写签名均在设备端完成，无任何远端业务 API 调用 | [`ESDataManager.swift`](EasySeal/Classes/Data/ESDataManager.swift) |
| **纯本地沙盒存储** | 所有印章 `.png`/`.json` 与 PDF 均原子落盘于应用沙盒 `Library/ESAppData/` | [`FileBasedItem.swift`](EasySeal/Classes/Data/FileBasedItem.swift) |
| **无追踪 / 无广告 SDK** | 仅引用 6 个公开 MIT 协议 UI/排版 Swift Package，无任何统计、崩溃上报或广告框架 | [`Package.resolved`](EasySeal.xcodeproj/project.xcworkspace/xcshareddata/swiftpm/Package.resolved) · [`NOTICE`](NOTICE) |
| **局域网直连边界** | Wi-Fi 互传基于 Apple `Network.framework`（`NWListener`）仅在本地 Wi-Fi 网卡监听，退出界面即关闭 | [`SettingView.swift`](EasySeal/Classes/Views/SettingView.swift) |
| **权限最小化** | 仅声明相机（扫描纸质合同）与本地网络（Wi-Fi 互传），不请求通讯录/定位/IDFA | [`Info.plist`](EasySeal/Resources/Info.plist) · [`EasySeal.entitlements`](EasySeal/EasySeal.entitlements) |

详细安全策略与漏洞报告方式见 [SECURITY.md](SECURITY.md)。

---

## 开源版 vs App Store 官方版

| 对比项 | 本开源版（自行编译） | [App Store 官方版](https://apps.apple.com/app/id1539241240) |
|---|---|---|
| 全部核心功能（印章制作、篆刻、PDF 盖章、骑缝章、手写签名、文档扫描、Wi-Fi 互传） | ✅ 无限制全部开放 | ✅ 完整支持 |
| 实拍印章/签名扣底算法 | 纯本地传统光照背景估计 + 色度/亮度扣底算法 | 端侧 CoreML 模型增强 + 传统算法 |
| 安装方式 | 需要 Mac + Xcode 自行签名安装 | App Store 一键安装、自动更新，支持 iPhone / iPad / Mac |
| 支持项目持续维护 | 欢迎 Star / PR / Issue | 通过 App Store 订阅/买断支持持续迭代 |

👉 **[前往 App Store 下载官方版](https://apps.apple.com/app/id1539241240)** · **[中国区 (CN)](https://apps.apple.com/cn/app/id1539241240)** · **[美国区 (US)](https://apps.apple.com/us/app/id1539241240)** · **[日本区 (JP)](https://apps.apple.com/jp/app/id1539241240)** · **[台湾区 (TW)](https://apps.apple.com/tw/app/id1539241240)** · **[香港区 (HK)](https://apps.apple.com/hk/app/id1539241240)** · **[德国区 (DE)](https://apps.apple.com/de/app/id1539241240)** · **[法国区 (FR)](https://apps.apple.com/fr/app/id1539241240)** · **[韩国区 (KR)](https://apps.apple.com/kr/app/id1539241240)**

---

## 核心功能一览

### 1. 多形制专业印章与国风篆刻
- **五大基础形制**：圆形、椭圆形、方形、矩形、三角形，支持真实毫米物理尺寸（mm）配置与 PNG DPI 元数据写入。
- **行业模板库**：按 **企业行政、财税金融、工程品控、物流仓储、文化篆刻** 等分类预置本地化模板，包含：
  - 中国企业公章 / 合同专用章 / 发票章 / 报关章 / 双语双环章
  - 欧美工程审图表格章（AEC Submittal Review）、财务核准表格章（AP Coding）、日期签收章、自增编号章
  - 日本认印、和历日付印（令和）、调剂济/承认济/受领济等商务印鉴
  - 国风闲章、朱文/白文篆刻、有机石框、竹梅云水纹饰与自定义中心 Logo
- **小篆字形引擎与印泥做旧**：
  - 内置 CNS11643「全字库说文解字」小篆字体（`ebas927.ttf`），按「直接字形 → 日文新旧字体/异体字映射 → ICU 简繁转换 → 书法回退」四级解析。
  - 支持 **朱文（阳刻）/ 白文（阴刻）** 与可控参数印泥做旧纹理。

### 2. 照片 / 文件导入印章扣底
- 支持从相册或“文件”导入实拍印章或手写签名图片。
- 支持拖拽框选裁剪、2D 形态学闭运算纸面光照估计、纯本地背景去除、原色/纯红/纯蓝/纯黑印色切换以及墨迹浓淡（Gamma）实时调节。

### 3. PDF 盖章、骑缝章、手写签名与扫描
- **多页 PDF 盖章**：基于 `PDFKit`，精准处理页面 `CropBox`、页面旋转角度与真实物理尺寸缩放，支持拖拽、缩放、删除与原子写回。
- **多页骑缝章**：自动将印章等分切条并对齐铺设至多页边缘，支持整体联动上下拖动与整组删除。
- **手写签名库**：独立「签名」标签页，支持压感/流畅手写绘制、多色笔迹与本地复用。
- **纸质文档扫描**：集成 `VisionKit` 文档扫描仪，拍照自动纠偏并保存为本地 PDF。

### 4. 局域网 Wi-Fi 互传
- 基于 `Network.framework` 内置轻量本地 HTTP 控制台，同一 Wi-Fi 下电脑浏览器打开局域网地址即可双向传输 PDF 文档与透明 PNG 印章，无需数据线、不经过任何云端服务器。

### 多语言与多端适配
- **8 种语言**：简体中文（`zh-Hans`）、繁體中文（`zh-Hant`）、English（`en`）、日本語（`ja`）、한국어（`ko`）、Deutsch（`de`）、Français（`fr`）、العربية（`ar`，完整支持 **RTL 从右到左布局**）。
- **多端支持**：iPhone、iPad、Mac Catalyst（最低窗口尺寸自适应与快捷键支持）。

---

## 技术栈与架构

- **UI 框架**：SwiftUI + UIKit 混合架构（`PDFKit`、`VisionKit`、`PhotosUI`、`Network`）
- **绘图与排版**：CoreGraphics / CoreText / SwiftUI Canvas + `PathText`（弧形排版）+ `XFVerticalLabel`（竖排文字）
- **本地存储**：`FileManager` 原子写回 + 独立串行磁盘队列（`org.easyseal.app.diskIO`）
- **依赖管理**：Swift Package Manager（共 6 个 MIT 协议包，详见 [NOTICE](NOTICE)）

完整目录结构与核心设计模式请参阅 **[架构指南 (docs/ARCHITECTURE.md)](docs/ARCHITECTURE.md)**。

---

## 编译与运行

### 环境要求
- macOS with **Xcode 16+**（iOS 18.0+ SDK）
- 运行系统：**iOS / iPadOS 18.0+**（或 Mac Catalyst）

### 快速开始
1. 克隆仓库：
   ```bash
   git clone https://github.com/youyinian288/EasySeal-ios-opensource.git
   cd EasySeal-ios-opensource
   ```
2. 使用 Xcode 打开 `EasySeal.xcodeproj`。
3. 等待 Xcode 自动拉取 Swift Package Manager 依赖。
4. 若需安装到真机：
   - 在 `Signing & Capabilities` 中选择你自己的 **Team**；
   - 将 **Bundle Identifier**（默认 `org.easyseal.app`）修改为你自己的唯一标识符。
5. 选择目标设备或 iOS Simulator，按 `⌘R` 运行。

### 命令行免签名构建（与 CI 一致）
```bash
xcodebuild build-for-testing \
  -project EasySeal.xcodeproj \
  -scheme EasySeal \
  -destination 'generic/platform=iOS Simulator' \
  CODE_SIGNING_ALLOWED=NO
```

---

## 常见问题（FAQ）

<details>
<summary><b>1. 为什么开源版不包含 CoreML 模型文件？</b></summary>

为确保本仓库所有代码与资源拥有清晰、无争议的开源许可归属，开源版移除了二进制模型权重，采用纯代码实现的传统形态学背景光照估计与色度/亮度扣底算法（详见 [`SealImageExtraction.swift`](EasySeal/Classes/Data/SealType/SealImageExtraction.swift)）。如需端侧 AI 增强扣底，可下载 [App Store 官方版](https://apps.apple.com/app/id1539241240)。
</details>

<details>
<summary><b>2. 为什么需要本地网络权限（NSLocalNetworkUsageDescription）？</b></summary>

仅用于「设置 → Wi-Fi 互传」功能，在你的手机与同一局域网下的电脑浏览器之间直连传 PDF 和印章图片。不使用该功能时不会开启任何监听端口，也绝不会连接任何外部服务器。
</details>

<details>
<summary><b>3. 可以把代码改名换壳直接上架 App Store 吗？</b></summary>

不可以闭源换壳上架。本仓库采用 **GPL-3.0** 协议，任何分发修改版本的行为均必须继续以 GPL-3.0 开源全部修改后的源码；同时「EasySeal」「电子公章大师」名称、图标与商店素材保留商标/版权所有权（详见 [NOTICE](NOTICE)）。
</details>

---

## 相关项目与生态

- **Easy Seal 免费在线网页版（100% 浏览器本地运行，Win/Mac 免安装）**：[https://seal.oncebench.com/](https://seal.oncebench.com/)（[English](https://seal.oncebench.com/en) · [繁體中文](https://seal.oncebench.com/zh-tw) · [日本語](https://seal.oncebench.com/ja)）
  - [公司公章在线制作生成器（40/42mm）](https://seal.oncebench.com/templates/company-seal) · [PDF 本地盖章与骑缝章](https://seal.oncebench.com/pdf) · [红章抠图去底色](https://seal.oncebench.com/stamp-background-remover) · [公章标准尺寸对照表](https://seal.oncebench.com/guides/seal-size-guide) · [台灣公司大小章 & 香港印章](https://seal.oncebench.com/zh-tw/templates/taiwan-company-seal)
- **EasySeal Web 开源版（浏览器本地运行 + MCP / Agent Skill）**：[youyinian288/easy-seal-opensource](https://github.com/youyinian288/easy-seal-opensource)
- **EasySeal iOS / iPadOS / Mac 官方发行版（App Store 各区）**：[Global](https://apps.apple.com/app/id1539241240) · [CN](https://apps.apple.com/cn/app/id1539241240) · [US](https://apps.apple.com/us/app/id1539241240) · [JP](https://apps.apple.com/jp/app/id1539241240) · [TW](https://apps.apple.com/tw/app/id1539241240) · [HK](https://apps.apple.com/hk/app/id1539241240) · [DE](https://apps.apple.com/de/app/id1539241240) · [FR](https://apps.apple.com/fr/app/id1539241240) · [KR](https://apps.apple.com/kr/app/id1539241240)

---

## 参与贡献

欢迎通过 [Issues](https://github.com/youyinian288/EasySeal-ios-opensource/issues) 反馈问题、提出建议或提交 Pull Request！提交前请阅读 [CONTRIBUTING.md](CONTRIBUTING.md) 与 [CODE_OF_CONDUCT.md](CODE_OF_CONDUCT.md)。

---

## 开源协议与版权声明

- 本仓库源代码依据 **[GNU General Public License v3.0 (GPL-3.0)](LICENSE)** 发布。
- 版权所有者保留以双重授权（Dual Licensing）方式在 App Store 发布商业版本的权利；「EasySeal」「电子公章大师」名称、应用图标及 App Store 商店素材保留所有权。
- 内置小篆字体 `ebas927.ttf` 采用 **CNS11643 中文标准交换码全字库「全字庫說文解字」**（依台湾政府资料开放授权条款第 1 版使用）。完整第三方依赖清单与致谢请见 [NOTICE](NOTICE)。

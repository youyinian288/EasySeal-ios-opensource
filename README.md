# EasySeal（电子公章大师）

> **100% 本地离线运行的 iOS / iPadOS / Mac Catalyst 电子印章制作与 PDF 盖章签名应用 · 核心代码 GPL-3.0 开源可审计**  
> **100% Local & Offline iOS / iPadOS / Mac Catalyst Seal Maker & PDF Signing App · Auditable Open Source (GPL-3.0)**  
> **100% ローカル・オフライン動作の電子印鑑作成 & PDF 押印・署名アプリ（GPL-3.0 オープンソース）**

[![App Store](https://img.shields.io/badge/App%20Store-Download-0D96F6?logo=apple&logoColor=white)](https://apps.apple.com/app/id1539241240)
[![License: GPL v3](https://img.shields.io/badge/License-GPLv3-blue.svg)](LICENSE)
[![Platform](https://img.shields.io/badge/Platform-iOS%20%7C%20iPadOS%2018.0%2B%20%7C%20Mac%20Catalyst-lightgrey.svg)](https://developer.apple.com/ios/)
[![Version](https://img.shields.io/badge/Version-1.5.6-red.svg)](#编译与运行--building-from-source)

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

## 为什么开源 / Why Open Source?

电子印章与合同 PDF 签署高度依赖隐私安全。EasySeal 将全部核心实现开源，供社区自由审计：
- **零云端上传**：印章制作、图片扣底、PDF 盖章、骑缝章与手写签名 **100% 在设备本地完成**，不上传任何文档或印章数据。
- **无第三方统计/广告 SDK**：纯本地沙盒存储（`Library/ESAppData`），断网环境下全部功能同样可用；局域网 Wi-Fi 互传仅在本地局域网直连。

Electronic seals and contract signing demand strong privacy guarantees. By open-sourcing EasySeal, anyone can inspect the codebase and verify that **all stamp generation, background extraction, PDF signing, cross-page stamping, and handwritten signing happen 100% offline on-device** with zero server uploads or third-party analytics SDKs.

---

## 不想用 Xcode 自己编译？/ Prefer Not to Build From Source?

开源版本包含完整核心功能（需使用 Mac + Xcode 自行编译签名安装）。如果您希望免编译直接在 iPhone / iPad / Mac 上使用并支持项目持续维护，欢迎直接从 App Store 下载官方发行版：

👉 **[在 App Store 下载 EasySeal（电子公章大师）](https://apps.apple.com/app/id1539241240)** · **[English (US)](https://apps.apple.com/us/app/id1539241240)** · **[日本語 (JP)](https://apps.apple.com/jp/app/id1539241240)**

---

## 核心功能 / Features

- **多形制专业印章与国风篆刻**
  - 支持 **圆形、椭圆形、方形、矩形、三角形** 5 大印章形制，覆盖企业行政、财税金融、工程品控、物流仓储、文化篆刻等多行业模板（含中英文双语双环章、表格工程审图章、日本和历日付印、自增编号章等）。
  - 支持自由调整物理尺寸（mm）、主/副标题、编码/税号、日期、字号、字距、行距、弧形排版、中心图案/自定义 Logo、有机石框与竹梅云纹等装饰风格。
- **小篆雕刻与真实印泥做旧引擎**
  - 内置 CNS11643「全字库说文解字」小篆字体（`ebas927.ttf`），支持 **朱文（阳刻） / 白文（阴刻）** 与多层印泥做旧纹理。
  - 自动处理日文新旧字体及经典异体字映射，缺字自动以传统书法字体平滑补全。
- **照片 / 文件导入印章扣底（纯本地传统图像算法）**
  - 支持从相册或文件导入实拍印章/签名图片，支持框选裁剪、光照背景估计去底、原色/红/蓝/黑印色切换与墨迹浓淡实时调节。
  - 注：开源版本采用纯传统图像处理算法实现离线扣底，不包含额外机器学习模型权重文件。
- **PDF 盖章、骑缝章、手写签名与文档扫描**
  - 基于 Apple `PDFKit` 打开多页 PDF，支持拖拽移动、缩放、旋转页面适配、**多页骑缝章**、**独立手写签名库与画板**，以及通过相机（`VisionKit`）直接扫描纸质合同生成 PDF。
  - 支持按真实物理毫米尺寸导出透明 PNG 印章、原子写回 PDF 文件，并通过系统分享菜单导出或直接打印。
- **局域网 Wi-Fi 互传**
  - 内置轻量本地 HTTP 服务（基于 `Network.framework`），同一 Wi-Fi 下通过电脑浏览器即可双向传输 PDF 与印章图片，全程不经过外网服务器。
- **8 语种本地化与多端适配**
  - 完整适配 **简体中文、繁體中文、English、日本語、한국어、Deutsch、Français、العربية（含 RTL 镜像布局）**，支持 **iPhone、iPad 与 Mac Catalyst**。

---

## 编译与运行 / Building From Source

### 环境要求 / Requirements
- macOS with **Xcode 16+**（iOS 18.0+ SDK）
- 支持运行环境：**iOS / iPadOS 18.0+**（支持 Mac Catalyst）

### 步骤 / Steps
1. 克隆本仓库：
   ```bash
   git clone https://github.com/youyinian288/EasySeal-ios-opensource.git
   cd EasySeal-ios-opensource
   ```
2. 使用 Xcode 打开 `EasySeal.xcodeproj`。
3. Xcode 会自动拉取 Swift Package Manager 依赖（详见 [NOTICE](NOTICE)）。
4. 若需安装到真机：
   - 在 `Signing & Capabilities` 中选择你自己的 **Team**；
   - 将 **Bundle Identifier**（默认 `org.easyseal.app`）修改为你自己的唯一标识符。
5. 选择目标设备或 iOS Simulator，按 `⌘R` 运行，或运行命令行免签名测试构建：
   ```bash
   xcodebuild build-for-testing \
     -project EasySeal.xcodeproj \
     -scheme EasySeal \
     -destination 'generic/platform=iOS Simulator' \
     CODE_SIGNING_ALLOWED=NO
   ```

更多架构细节请参阅 [架构指南 (docs/ARCHITECTURE.md)](docs/ARCHITECTURE.md)。

---

## 开源协议与声明 / License & Notice

- 本仓库源代码依据 **[GNU General Public License v3.0 (GPL-3.0)](LICENSE)** 发布。
- 版权所有者保留以双重授权（Dual Licensing）方式在 App Store 发布商业版本的权利；「EasySeal」「电子公章大师」名称、应用图标及 App Store 商店素材保留所有权，请勿用于冒充官方版本或未经授权闭源换壳上架。
- 内置小篆字体 `ebas927.ttf` 采用 **CNS11643 中文标准交换码全字库「全字庫說文解字」**（依政府資料開放授權條款第 1 版使用）。完整第三方依赖清单请见 [NOTICE](NOTICE)。

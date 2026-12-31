<div align="center">

# EasySeal — Local & Offline iOS Stamp Maker & PDF Signer

**100% On-Device Electronic Seal Maker, Handwritten Signature Pad & PDF Stamping App for iOS / iPadOS / Mac Catalyst · Auditable Open Source (GPL-3.0)**

**English** | [简体中文](README.zh-CN.md) | [日本語](README.ja.md)

[![Web Online Version](https://img.shields.io/badge/Web%20Version-seal.oncebench.com-CA2C1D?logo=googlechrome&logoColor=white)](https://seal.oncebench.com/en)
[![App Store](https://img.shields.io/badge/App%20Store-Download-0D96F6?logo=apple&logoColor=white)](https://apps.apple.com/us/app/id1539241240)
[![iOS Build Check](https://github.com/youyinian288/EasySeal-ios-opensource/actions/workflows/ios-build.yml/badge.svg)](https://github.com/youyinian288/EasySeal-ios-opensource/actions/workflows/ios-build.yml)
[![License: GPL v3](https://img.shields.io/badge/License-GPLv3-blue.svg)](LICENSE)
[![Platform](https://img.shields.io/badge/Platform-iOS%20%7C%20iPadOS%2018.0%2B%20%7C%20Mac%20Catalyst-lightgrey.svg)](https://developer.apple.com/ios/)
[![Languages](https://img.shields.io/badge/Languages-8%20(incl.%20RTL)-orange.svg)](#localization--platforms)
[![Version](https://img.shields.io/badge/Version-1.5.6-red.svg)](CHANGELOG.md)

</div>

---

## Screenshots

> Click any screenshot to view EasySeal on the App Store.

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

Also available in [Chinese screenshots](README.zh-CN.md#简体中文--前往-app-store-下载) and [Japanese screenshots](README.ja.md#スクリーンショット).

---

## Why Open Source? (Privacy Audit Checklist)

Contracts, company seals, and handwritten signatures are highly sensitive. EasySeal open-sources its full core codebase under GPL-3.0 so anyone can audit it:

- **Zero Cloud Uploads**: All stamp rendering, background extraction, PDF stamping, cross-page stamping, and signature drawing run 100% locally on-device ([`ESDataManager.swift`](EasySeal/Classes/Data/ESDataManager.swift)).
- **Sandbox-Only Persistence**: Stamps and PDFs are atomically stored inside `Library/ESAppData/` with no remote backend ([`FileBasedItem.swift`](EasySeal/Classes/Data/FileBasedItem.swift)).
- **Zero Analytics / Ad SDKs**: Only 6 open-source MIT Swift Packages for UI/text layout ([`Package.resolved`](EasySeal.xcodeproj/project.xcworkspace/xcshareddata/swiftpm/Package.resolved), [`NOTICE`](NOTICE)).
- **LAN-Only Wi-Fi Transfer**: Built-in `NWListener` HTTP console runs strictly on your local Wi-Fi interface while the sheet is open ([`SettingView.swift`](EasySeal/Classes/Views/SettingView.swift)).

See [SECURITY.md](SECURITY.md) for the full security policy.

---

## Prefer Not to Build From Source?

The open-source edition includes all core features unlocked (requires macOS + Xcode to build and sign). If you want instant installation, automatic updates, and on-device CoreML cutout enhancement while supporting ongoing development:

👉 **[Download EasySeal on the App Store](https://apps.apple.com/app/id1539241240)** — [US (English)](https://apps.apple.com/us/app/id1539241240) · [JP (日本語)](https://apps.apple.com/jp/app/id1539241240) · [CN (简体中文)](https://apps.apple.com/cn/app/id1539241240) · [TW (繁體中文)](https://apps.apple.com/tw/app/id1539241240) · [HK (香港)](https://apps.apple.com/hk/app/id1539241240) · [DE (Deutsch)](https://apps.apple.com/de/app/id1539241240) · [FR (Français)](https://apps.apple.com/fr/app/id1539241240) · [KR (한국어)](https://apps.apple.com/kr/app/id1539241240)  
🌐 **[Try Easy Seal Web Version Free in Browser (Zero Uploads)](https://seal.oncebench.com/en)** — [Company Seal Maker](https://seal.oncebench.com/en/templates/company-seal) · [APPROVED/PAID Stamps](https://seal.oncebench.com/en/templates/dynamic-approval-stamp) · [Local PDF Stamper](https://seal.oncebench.com/en/pdf) · [Image & Logo to Stamp](https://seal.oncebench.com/en/stamp-background-remover) · [简体中文版](https://seal.oncebench.com/) · [繁體中文版](https://seal.oncebench.com/zh-tw) · [日本語版](https://seal.oncebench.com/ja)

---

## Key Features

- **Professional Multi-Shape Stamp Maker**
  - **Round, Oval, Square, Rectangular, and Triangular** stamps with real-world physical dimensions (mm) and PNG physical DPI metadata.
  - Industry templates across **Corporate, Finance, Engineering (AEC Submittal Review / AP Coding tables), Logistics, and Traditional Seal Carving**, plus bilingual dual-ring seals, auto-incrementing serial stamps, and Japanese era date hanko.
  - Fine-grained customization for typography, arc text, custom center logos, distressed ink aging, organic stone borders, and traditional motifs.
- **Seal-Script Engraving Engine**
  - Bundled CNS11643 seal-script font (`ebas927.ttf`) with relief (Zhuwen) / intaglio (Baiwen) carving styles and automatic CJK/Japanese variant glyph fallback.
- **Offline Photo / File Stamp Cutout (Classical Algorithm)**
  - Crop and extract real-world stamps or signatures from photos/files using 2D morphological illumination estimation and chromaticity matting, with Original / Red / Blue / Black ink modes and real-time ink density tuning.
- **PDF Stamping, Cross-Page Seals, Handwritten Signatures & Scanner**
  - Built on Apple `PDFKit` with accurate crop-box, rotation, and physical-size geometry.
  - **Cross-page seal (骑缝章)**: splits a stamp cleanly across consecutive pages with synchronized vertical drag and group deletion.
  - Dedicated **Handwritten Signature** library & canvas plus **VisionKit** paper document scanner.
- **Local LAN Wi-Fi Transfer**
  - Transfer PDFs and transparent PNG stamps between your computer browser and iPhone/iPad over local Wi-Fi — zero cables, zero cloud servers.

### Localization & Platforms
- **8 Languages**: English, Simplified Chinese, Traditional Chinese, Japanese, Korean, German, French, and **Arabic (full RTL layout)**.
- **Platforms**: iPhone, iPad, and **Mac Catalyst** (iOS / iPadOS 18.0+).

---

## Building From Source

### Requirements
- macOS with **Xcode 16+** (iOS 18.0+ SDK)
- Target: **iOS / iPadOS 18.0+** or Mac Catalyst

### Steps
1. Clone the repository:
   ```bash
   git clone https://github.com/youyinian288/EasySeal-ios-opensource.git
   cd EasySeal-ios-opensource
   ```
2. Open `EasySeal.xcodeproj` in Xcode.
3. Let Xcode resolve the 6 Swift Package Manager dependencies (see [NOTICE](NOTICE)).
4. To deploy to a physical device, select your **Team** in `Signing & Capabilities` and change the **Bundle Identifier** (`org.easyseal.app`) to your own unique identifier.
5. Press `⌘R`, or run a command-line Simulator build:
   ```bash
   xcodebuild build-for-testing \
     -project EasySeal.xcodeproj \
     -scheme EasySeal \
     -destination 'generic/platform=iOS Simulator' \
     CODE_SIGNING_ALLOWED=NO
   ```

See [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md) for architecture details and [CHANGELOG.md](CHANGELOG.md) for release history.

---

## Related Projects

- **Easy Seal Web (Browser-Local · Zero Uploads)**: [seal.oncebench.com](https://seal.oncebench.com/) ([English](https://seal.oncebench.com/en) · [日本語](https://seal.oncebench.com/ja) · [繁體中文](https://seal.oncebench.com/zh-tw) · [Company Seal](https://seal.oncebench.com/templates/company-seal) · [PDF Stamper](https://seal.oncebench.com/pdf))
- **EasySeal Web Open Source (MIT + MCP / Agent Skill)**: [youyinian288/easy-seal-opensource](https://github.com/youyinian288/easy-seal-opensource)
- **EasySeal on the App Store (iOS / iPadOS / Mac)**: [Global](https://apps.apple.com/app/id1539241240) · [US](https://apps.apple.com/us/app/id1539241240) · [JP](https://apps.apple.com/jp/app/id1539241240) · [CN](https://apps.apple.com/cn/app/id1539241240) · [TW](https://apps.apple.com/tw/app/id1539241240) · [HK](https://apps.apple.com/hk/app/id1539241240) · [DE](https://apps.apple.com/de/app/id1539241240) · [FR](https://apps.apple.com/fr/app/id1539241240) · [KR](https://apps.apple.com/kr/app/id1539241240)

---

## License & Notice

- Source code is licensed under **[GPL-3.0](LICENSE)**.
- The copyright holder reserves dual-licensing rights for commercial App Store distribution, as well as trademark/branding rights to "EasySeal", app icons, and store assets. See [NOTICE](NOTICE) for full third-party and font attributions.

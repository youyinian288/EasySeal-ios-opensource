# Changelog

All notable changes to the **EasySeal iOS Open-Source Edition** are documented in this file.

## [1.5.6] - 2026-12-26

### Added
- **Arabic (`ar`) localization & full RTL layout support** across tabs, seal editor, templates, and PDF viewer (8 languages total: `zh-Hans`, `zh-Hant`, `en`, `ja`, `ko`, `de`, `fr`, `ar`).
- **Local LAN Wi-Fi Transfer** (`WiFiTransferServer` via `Network.framework`): transfer PDFs and transparent PNG stamps between your computer browser and iPhone/iPad strictly over local Wi-Fi with zero cloud servers.
- **Dedicated Handwritten Signature Tab & Canvas** (`SignaturePadView`): create, manage, and reuse handwritten signatures directly on PDFs.
- **Expanded Traditional & Business Seal Styles**:
  - Bilingual dual-ring round/oval seals, custom center logos, and real-world millimeter (mm) sizing with PNG DPI metadata.
  - Organic stone frames, Guofeng motifs (bamboo, plum, cloud, wave), and enhanced distressed ink rendering.
  - AEC Engineering Submittal Review & AP Coding table stamps, Japanese Reiwa era date stamps, and auto-incrementing serial stamps.
- **Cross-Page Seal (骑缝章)** (`CrossPageSeal`): split a seal cleanly across consecutive PDF pages with synchronized vertical drag and group deletion.
- **Document Scanner** (`DocumentScanner`): scan physical paper contracts directly into local PDFs via `VisionKit`.
- **Mac Catalyst support**: minimum window constraints, keyboard shortcuts, and desktop-friendly layout.

### Changed
- **Classical Offline Stamp Extraction** (`SealImageExtraction`): replaced bundled ML weights with a pure classical separable 2D morphological background-illumination & chromaticity matting engine supporting Original / Red / Blue / Black ink color modes and real-time gamma density control.
- **PDF Stamping Geometry**: hardened crop-box origin, page rotation, `UserUnit` handling, and atomic disk persistence on a dedicated serial I/O queue.
- **Open-Source Packaging**: removed all in-app purchase gating, commercial/private identifiers, and personal sample assets; added zh-Hans / en-US / ja screenshots, security policy, and GitHub Actions CI.

## [1.5.3] - 2026-12-03

- Initial GPL-3.0 open-source snapshot with 5 seal shapes, CNS11643 seal-script rendering (`ebas927.ttf`), classical red-ink cutout, PDFKit stamping, and 4-language support (`zh-Hans`, `zh-Hant`, `ja`, `ko`).

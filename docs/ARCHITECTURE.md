# EasySeal Architecture Guide

## Directory Structure

```text
EasySeal/
├── Classes/
│   ├── AppDelegate.swift                  # UIKit application lifecycle
│   ├── SceneDelegate.swift                # Window scene, Mac Catalyst sizing, and launch overlay
│   ├── Common/                            # Reusable UIKit/SwiftUI utilities & font helpers
│   │   ├── FontManager/                   # Seal-script font registration, variant mapping & preload
│   │   ├── DocumentPicker.swift           # System file importer
│   │   ├── DocumentScanner.swift          # VisionKit paper-to-PDF camera scanner
│   │   ├── ImagePicker.swift              # Photo/image selection bridge
│   │   ├── SwiftUISnapshot.swift          # High-DPI SwiftUI rasterization & PNG physical DPI writer
│   │   └── ...
│   ├── Data/                              # Domain models & local sandbox persistence
│   │   ├── ESDataManager.swift            # Singleton data manager for seals & PDFs (serial disk I/O)
│   │   ├── FileBasedItem.swift            # Base class for JSON + asset persistence in Library/ESAppData
│   │   ├── SealItem.swift                 # Seal metadata, disk image cache & thumbnail loader
│   │   ├── PDFFileItem.swift              # PDF document wrapper, atomic writer & async thumbnail cache
│   │   ├── SealDemos.swift                # Multi-locale industry & seal-script template factory
│   │   ├── SealShape.swift                # Seal shape, domain categories & localized enums
│   │   └── SealType/                      # Protocol-oriented seal models & image extraction
│   │       ├── SealType.swift             # SealType protocol, text/logo/table/physical-size config
│   │       ├── AnySeal.swift              # Type-erased Codable wrapper
│   │       ├── RoundSeal.swift / EllipseSeal.swift / SquareSeal.swift / RectSeal.swift / TriangleSeal.swift
│   │       ├── ImportSeal.swift           # Imported raster seal model
│   │       └── SealImageExtraction.swift  # Classical morphological illumination & ink matting engine
│   └── Views/                             # SwiftUI & UIKit views
│       ├── ESTabContentView.swift         # Main 4-tab layout (Seals, Signatures, Files, Settings)
│       ├── SealListView.swift             # Seal library grid (ASCollectionView) & quick stamp flow
│       ├── SealTypeSelectView.swift       # Template browser with industry/shape filtering
│       ├── SealDetailView.swift           # Seal preview, physical mm readout, PNG export & signing
│       ├── SealImportView.swift           # Photo/file import, crop, background removal & ink tuning
│       ├── SealEditView/                  # Parameter editors (general, text, fonts, logos, colors)
│       ├── SealView/                      # Vector seal renderers & carved/distressed art styles
│       ├── SignaturePadView.swift         # Handwritten signature canvas & local signature library
│       ├── DocumentListView.swift         # PDF document library, import & camera scan entry
│       ├── FileDetailView.swift           # PDF reader, drag/resize stamps, cross-page seal & signatures
│       ├── FileSignView.swift             # Single-seal quick signing view
│       ├── CrossPageSeal.swift            # Multi-page split cross-page seal (骑缝章) generator
│       ├── PDFFileViewer.swift            # PDFKit bridge with gesture-driven stamp manipulation
│       ├── SealPDFAnnotation.swift        # Custom PDFAnnotation for crisp stamp rendering
│       └── SettingView.swift              # Settings, local LAN Wi-Fi transfer server & OSS credits
└── Resources/
    ├── Assets.xcassets/                   # App icons, colors & launch animation assets
    ├── Fonts/ebas927.ttf                  # CNS11643 Shuowen seal-script font
    └── *.lproj/                           # 8-language localization (zh-Hans, zh-Hant, en, ja, ko, de, fr, ar)
```

## Core Design Patterns

1. **Protocol + Type-Erased Persistence (`SealType` + `AnySeal`)**
   - `SealType` defines the shared rendering contract, stroke geometry, physical dimensions (mm), and editable text/table fields for each seal shape; `AnySeal` wraps heterogeneous concrete models for `Codable` JSON persistence.
2. **100% Local Sandbox Storage (`FileBasedItem` + `ESDataManager`)**
   - Seals (`.png` + `.json`) and PDFs (`.pdf` + `.json`) are stored strictly inside `Library/ESAppData/` using atomic temporary-file replacement on a dedicated serial I/O queue, with zero cloud dependency.
3. **Seal-Script Glyph Resolution & Distressed Art Engine (`SealScriptSupport` + `SealArtStyle`)**
   - Uses bundled `ebas927.ttf` with a 4-tier fallback chain (`direct glyph -> Japanese/variant map -> ICU Traditional/Simplified conversion -> calligraphic fallback`), combined with Zhuwen (relief) / Baiwen (intaglio), organic stone frames, traditional motifs, and deterministic distressed ink textures.
4. **Classical Background-Difference Matting (`SealImageExtraction`)**
   - Estimates uneven paper illumination via separable 2D morphological closing (`estimateBackgroundIllumination`), computes luminance/chromaticity absorption masks with dominant-span framing, and renders unmixed original or pure ink colors with real-time gamma density tuning.
5. **PDF Stamping & Cross-Page Seals (`SealPDFAnnotation` + `CrossPageSeal` + `PDFFileViewer`)**
   - Built on Apple `PDFKit` with full handling of page crop boxes, page rotations, and real-world mm-to-point scaling. Cross-page seals split a stamp cleanly across consecutive pages while allowing synchronized vertical drag and group deletion.
6. **Local LAN Wi-Fi Transfer (`WiFiTransferServer`)**
   - Uses `Network.framework` (`NWListener`) to serve a self-contained browser console strictly over the local Wi-Fi interface for bidirectional PDF and seal image transfer without touching external servers.

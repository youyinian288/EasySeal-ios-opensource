<div align="center">

# EasySeal（はんこ作成 / 電子印鑑メーカー）

**100% ローカル・オフライン動作の iOS / iPadOS / Mac Catalyst 電子印鑑作成 & PDF 押印・手書き署名アプリ（GPL-3.0 オープンソース）**

[English](README.md) | [简体中文](README.zh-CN.md) | **日本語**

[![Web版（無料・ブラウザ完結）](https://img.shields.io/badge/Web%E7%89%88-seal.oncebench.com-CA2C1D?logo=googlechrome&logoColor=white)](https://seal.oncebench.com/ja)
[![App Store](https://img.shields.io/badge/App%20Store-Download-0D96F6?logo=apple&logoColor=white)](https://apps.apple.com/jp/app/id1539241240)
[![iOS Build Check](https://github.com/youyinian288/EasySeal-ios-opensource/actions/workflows/ios-build.yml/badge.svg)](https://github.com/youyinian288/EasySeal-ios-opensource/actions/workflows/ios-build.yml)
[![License: GPL v3](https://img.shields.io/badge/License-GPLv3-blue.svg)](LICENSE)
[![Platform](https://img.shields.io/badge/Platform-iOS%20%7C%20iPadOS%2018.0%2B%20%7C%20Mac%20Catalyst-lightgrey.svg)](https://developer.apple.com/ios/)
[![Version](https://img.shields.io/badge/Version-1.5.6-red.svg)](CHANGELOG.md)

</div>

---

## スクリーンショット

> 画像をクリックすると App Store の公式ページが開きます。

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

## オープンソースにする理由（プライバシー保証）

契約書や見積書への押印・署名は高い機密性が求められます。EasySeal はコア実装を GPL-3.0 で公開しており、誰でも以下をコードレベルで検証できます：

- **クラウド送信ゼロ**：印鑑生成、画像切り抜き、PDF 押印、割印（跨ページ印）、手書き署名は **100% デバイス内オフライン** で完結します。
- **広告・トラッキング SDK ゼロ**：外部サーバーへの通信や分析 SDK を一切含まず、データはすべて端末のサンドボックス（`Library/ESAppData`）に保存されます。
- **ローカル Wi-Fi 転送**：同一 Wi-Fi 内の PC ブラウザとのみ直接通信し、外部サーバーを経由しません。

---

## Xcode でのビルド不要で今すぐ使いたい方へ

ご自身でビルドする手間なく、iPhone / iPad / Mac でそのまま利用してプロジェクトの継続開発を支援いただける場合は、App Store から公式版をダウンロードいただけます：

👉 **[App Store で EasySeal をダウンロード](https://apps.apple.com/jp/app/id1539241240)**（[JP](https://apps.apple.com/jp/app/id1539241240) · [US](https://apps.apple.com/us/app/id1539241240) · [CN](https://apps.apple.com/cn/app/id1539241240) · [TW](https://apps.apple.com/tw/app/id1539241240) · [HK](https://apps.apple.com/hk/app/id1539241240) · [DE](https://apps.apple.com/de/app/id1539241240) · [FR](https://apps.apple.com/fr/app/id1539241240) · [KR](https://apps.apple.com/kr/app/id1539241240)）  
🌐 **[ブラウザ完結の無料 Web 版を使う（登録不要・サーバー非送信）](https://seal.oncebench.com/ja)** — [認印作成](https://seal.oncebench.com/ja/templates/mitomein) · [会社角印](https://seal.oncebench.com/ja/templates/kakuin) · [令和日付印](https://seal.oncebench.com/ja/templates/date-stamp) · [印鑑透過ツール](https://seal.oncebench.com/ja/stamp-background-remover) · [PDF 直接押印](https://seal.oncebench.com/ja/pdf) · [English](https://seal.oncebench.com/en) · [简体中文](https://seal.oncebench.com/) · [繁體中文](https://seal.oncebench.com/zh-tw)

---

## 主な機能

- **本格的な電子印鑑・はんこ作成**
  - **丸印・楕円印・角印・長方形印・三角印** の 5 形状に対応し、実寸（mm）指定や透明 PNG 書き出しが可能。
  - **認印・和暦日付印（令和対応）・データネーム・承認済/領収済/調剤済/社外秘** などのビジネス印鑑テンプレートを多数収録。
  - CNS11643 小篆フォント（`ebas927.ttf`）内蔵、朱文/白文・かすれ質感加工、新旧字体自動マッピングに対応。
- **実物のはんこ・署名写真の透過切り抜き**
  - 写真やファイルから印影を取り込み、トリミング・背景透過（従来型画像処理アルゴリズム）・インク色（元の色/朱/青/黒）と濃淡のリアルタイム調整に対応。
- **PDF 押印・割印・手書き署名・書類スキャン**
  - Apple `PDFKit` ベースで複数ページの PDF にドラッグ配置・拡大縮小・割印（複数ページ跨ぎ印）・手書き署名を自由に追加して保存。
  - `VisionKit` による紙書類のカメラ PDF スキャン機能を搭載。
- **ローカル Wi-Fi ファイル転送**
  - PC ブラウザから同じ Wi-Fi 経由で PDF や印鑑 PNG を双方向送受信可能。
- **8 言語・マルチデバイス対応**
  - 日本語・簡体字中国語・繁体字中国語・英語・韓国語・ドイツ語・フランス語・アラビア語（RTL 対応）、iPhone / iPad / Mac Catalyst 対応。

---

## ビルド方法

### 動作環境
- macOS + **Xcode 16+**（iOS 18.0+ SDK）
- 対応 OS：**iOS / iPadOS 18.0+**（Mac Catalyst 対応）

### 手順
```bash
git clone https://github.com/youyinian288/EasySeal-ios-opensource.git
cd EasySeal-ios-opensource
open EasySeal.xcodeproj
```
実機インストール時は `Signing & Capabilities` でご自身の **Team** を設定し、**Bundle Identifier**（デフォルト `org.easyseal.app`）を変更してください。

コマンドラインでのシミュレータビルド確認：
```bash
xcodebuild build-for-testing \
  -project EasySeal.xcodeproj \
  -scheme EasySeal \
  -destination 'generic/platform=iOS Simulator' \
  CODE_SIGNING_ALLOWED=NO
```

---

## 関連プロジェクト・ライセンス

- **Web 版オープンソース**：[youyinian288/easy-seal-opensource](https://github.com/youyinian288/easy-seal-opensource)
- **ライセンス**：ソースコードは **[GPL-3.0](LICENSE)** で公開されています。商用配布権・商標・アイコンおよびフォント/サードパーティ依存の帰属については [NOTICE](NOTICE) をご確認ください。

# Contributing to EasySeal

Thank you for your interest in contributing to **EasySeal**!

## Reporting Issues

- Please check existing issues before opening a new one.
- Include your iOS/iPadOS version, device/simulator model, Xcode version, and steps to reproduce.

## Pull Requests

1. Fork the repository and create a branch from `open-source`.
2. Keep changes focused and preserve existing localization keys (`zh-Hans`, `zh-Hant`, `ja`, `ko`) when modifying UI strings.
3. Verify the project builds cleanly for iOS Simulator before opening a PR:
   ```bash
   xcodebuild build-for-testing \
     -project EasySeal.xcodeproj \
     -scheme EasySeal \
     -destination 'generic/platform=iOS Simulator' \
     CODE_SIGNING_ALLOWED=NO
   ```
4. Ensure no personal identifiers, signing certificates, API keys, or private test documents are committed.

## License

By submitting a contribution, you agree that your contribution will be licensed under the **GNU General Public License v3.0 (GPL-3.0)** as specified in [LICENSE](LICENSE).

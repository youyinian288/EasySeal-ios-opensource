# Security & Privacy Policy

## Local-First Privacy Architecture

EasySeal is designed so sensitive documents, company seals, and handwritten signatures never leave your device:

- **No Cloud Backend**: All seal rendering, image cutout, PDF stamping, cross-page stamping, and signature drawing execute 100% locally on-device.
- **No Analytics or Telemetry**: No third-party tracking, crash-reporting, or advertising SDKs are included.
- **Local Sandbox Storage**: Files are persisted strictly inside the app container (`Library/ESAppData/`) using atomic file replacement.
- **LAN-Only Wi-Fi Transfer**: The optional Wi-Fi Transfer console binds to your local Wi-Fi interface (`Network.framework`) only while the transfer sheet is actively open, and stops immediately when dismissed.

## Supported Versions

Security fixes are applied to the latest release on the `main` branch:

| Version | Supported |
|---|---|
| 1.5.x | ✅ Yes |
| < 1.5 | ❌ No |

## Reporting a Vulnerability

If you discover a security or privacy issue (for example, path traversal in the local Wi-Fi Transfer server, unintended data persistence, or PDF handling vulnerabilities):

1. **Please do not open a public GitHub issue** with exploit details.
2. Use GitHub's **Private Vulnerability Reporting** ([Security Advisories](https://github.com/youyinian288/EasySeal-ios-opensource/security/advisories/new)) on this repository.
3. Include reproduction steps, affected files/versions, and suggested remediation if available.

We will acknowledge reports as promptly as possible and coordinate disclosure once a fix is ready.

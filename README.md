<div align="center">

# ⚡ Environment Deep Cleaner

### One toolkit. Two cleaners. One complete system auditor.

<p>
  <a href="https://github.com/Dr-SuBZeRo/Environment-Deep-Cleaner/releases"><img src="https://img.shields.io/github/v/release/Dr-SuBZeRo/Environment-Deep-Cleaner?display_name=tag&style=for-the-badge&color=2563eb" alt="Latest release"></a>
  <a href="https://github.com/Dr-SuBZeRo/Environment-Deep-Cleaner/blob/main/LICENSE"><img src="https://img.shields.io/github/license/Dr-SuBZeRo/Environment-Deep-Cleaner?style=for-the-badge&color=0f766e" alt="Apache 2.0 license"></a>
  <a href="https://github.com/Dr-SuBZeRo/Environment-Deep-Cleaner/stargazers"><img src="https://img.shields.io/github/stars/Dr-SuBZeRo/Environment-Deep-Cleaner?style=for-the-badge" alt="GitHub stars"></a>
  <a href="https://github.com/Dr-SuBZeRo/Environment-Deep-Cleaner/issues"><img src="https://img.shields.io/github/issues/Dr-SuBZeRo/Environment-Deep-Cleaner?style=for-the-badge" alt="Issues"></a>
</p>

**Designed and maintained by [SuBZeRo](https://github.com/Dr-SuBZeRo)**

[Download latest release](https://github.com/Dr-SuBZeRo/Environment-Deep-Cleaner/releases) · [Report a bug](https://github.com/Dr-SuBZeRo/Environment-Deep-Cleaner/issues/new) · [View source](https://github.com/Dr-SuBZeRo/Environment-Deep-Cleaner)

</div>

---

## System audit — Windows 11 System Auditor v1.0.1

Before removing software or files, understand what is installed and where storage is being used. The System Auditor creates a read-only inventory for review and AI-assisted analysis.

**Audit coverage**
- Windows edition, build, boot time, CPU, RAM, BIOS and graphics adapters
- Physical disks, volumes, partitions, capacity and free space
- Installed applications from Windows uninstall registry entries
- Signed driver inventory and present devices reporting non-OK status
- Complete Windows services inventory: running/stopped state, startup type, account, executable path and advisory review classification
- Startup entries, Windows services and scheduled tasks
- Known temporary/cache locations with file counts and size estimates
- Large files (500 MB+) and folder metadata on selected fixed drives
- Developer tools and common SDK locations
- Recent Windows hotfixes and recent critical/error System events

### Run the auditor

Download `scripts/Windows11-System-Auditor-v1.0.1.ps1` and run:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File ".\\Windows11-System-Auditor-v1.0.0.ps1"
```

Reports are written to `Desktop\\Windows-System-Audit\\` in both JSON and Markdown formats.

Optional examples:

```powershell
# Limit the file scan to selected drives
.\\Windows11-System-Auditor-v1.0.0.ps1 -ScanRoots C:\\,G:\\

# Skip the recursive file/folder metadata scan
.\\Windows11-System-Auditor-v1.0.0.ps1 -SkipFileScan

# Include full local paths instead of replacing the user profile with %USERPROFILE%
.\\Windows11-System-Auditor-v1.0.0.ps1 -IncludeFullPaths
```

**Read-only guarantee:** The auditor does not delete files, uninstall apps, disable services, change drivers, repair Windows or modify registry settings. File scanning reads metadata only; it never opens file contents. Protected Windows and Program Files directories are excluded from recursive file enumeration to avoid excessive and risky system-wide crawling.

**Privacy:** By default, user-profile paths are replaced with `%USERPROFILE%`. Reports still contain installed app names, device information, filenames, software versions, event messages and other potentially identifying metadata. Inspect both reports before uploading them to an AI service. Avoid `-IncludeFullPaths` unless you specifically need full paths and are comfortable sharing them.

**Interpretation warning:** Empty folders, old cache files, large files, services and startup entries are evidence for review — not proof that something is unnecessary. Service classifications are advisory only; do not disable a service without verifying dependencies, the feature it supports and vendor guidance. Do not uninstall or delete anything based solely on a folder name or automated guess.

## Choose your cleaner

<table>
  <tr>
    <td width="50%" valign="top">
      <h3>🧹 Windows 11 Deep Cleaner</h3>
      <p><strong>v2.0.1</strong> · General Windows cleanup</p>
      <p>Clear temporary files, Windows and graphics caches, supported browser caches, old crash reports and optionally empty Recycle Bin.</p>
      <ul>
        <li>Windows and user temp folders</li>
        <li>DirectX and NVIDIA shader caches</li>
        <li>Chrome, Edge, Brave, Vivaldi and Firefox cache folders</li>
        <li>Old Windows Error Reporting files and crash dumps</li>
        <li>Application-leftover discovery (review only)</li>
      </ul>
      <p><a href="https://github.com/Dr-SuBZeRo/Environment-Deep-Cleaner/releases/tag/v2.0.1">Get Windows cleaner v2.0.1 →</a></p>
      <p><a href="scripts/Windows11-Deep-Cleaner-v2.0.1.ps1">View script</a></p>
    </td>
    <td width="50%" valign="top">
      <h3>🛠️ Developer Environment Deep Cleaner</h3>
      <p><strong>v3.0.1</strong> · Developer tools and build caches</p>
      <p>Clean selected disposable caches and logs for popular development tools, with optional package-cache and project build-output maintenance.</p>
      <ul>
        <li>VS Code, Visual Studio and Antigravity caches</li>
        <li>ChatGPT/OpenAI desktop cache locations</li>
        <li>IDE and Codex log / crash-report cleanup</li>
        <li>Optional npm, pnpm, Yarn, pip, NuGet and Gradle caches</li>
        <li>Project build-output and dependency review</li>
      </ul>
      <p><a href="https://github.com/Dr-SuBZeRo/Environment-Deep-Cleaner/releases/tag/v3.0.1">Get developer cleaner v3.0.1 →</a></p>
      <p><a href="scripts/Developer-Environment-Deep-Cleaner.ps1">View script</a></p>
    </td>
  </tr>
</table>

> **Release status:** The scripts are committed to the repository. GitHub Release pages must be published separately; use the release links above to check publication status.

## ✨ Highlights

<table>
  <tr>
    <td width="33%" align="center">
      <h3>🛡️ Safety-first</h3>
      <p>Known cache targets, explicit confirmations and review-only discovery for uncertain leftovers.</p>
    </td>
    <td width="33%" align="center">
      <h3>📋 Transparent</h3>
      <p>Console summaries and timestamped reports help you understand what was scanned or removed.</p>
    </td>
    <td width="33%" align="center">
      <h3>⚙️ PowerShell</h3>
      <p>Native Windows scripting. No third-party cleaner application or account required.</p>
    </td>
  </tr>
</table>

## 🚀 Quick start

1. Open the [Releases page](https://github.com/Dr-SuBZeRo/Environment-Deep-Cleaner/releases).
2. Download the script for the cleanup job you want.
3. Close the applications whose caches you intend to clean.
4. Open PowerShell. Run as Administrator when system-wide temporary folders need access.
5. Start the script from its download location.

### Developer cleaner

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File ".\Developer-Environment-Deep-Cleaner.ps1"
```

### Windows cleaner

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File ".\Windows11-Deep-Cleaner-v2.0.1.ps1"
```

**Always inspect the script and start with its preview/dry-run option where available.** Do not run cleanup scripts obtained from sources you do not trust.

## 🧭 Developer cleaner menu

| Option | Operation |
|:---:|---|
| 1 | IDE application caches |
| 2 | Old IDE / Codex logs and crash reports |
| 3 | Windows and user temporary files |
| 4 | Optional package-manager caches |
| 5 | Project build outputs and dependencies scan |
| 6 | Project build-output cleanup |
| 7 | Recommended cleanup |
| 8 | Full cleanup |
| 9 | Exit |

## 🧰 Windows cleaner menu

| Feature | What it targets |
|---|---|
| Temporary files | User and Windows temporary directories |
| Windows / graphics caches | DirectX shader, NVIDIA and selected Windows caches |
| Browser caches | Cache folders for supported Chromium browsers and Firefox |
| Old reports | Eligible old WER reports and crash dumps |
| Recycle Bin | Recycle Bin on detected local fixed drives |
| Leftover review | Candidate folders for manual review; no automatic app uninstall |

## 🔐 Safety and exclusions

These utilities are designed to target disposable files, but no cleanup operation is risk-free. Read the script and review the selected paths before proceeding.

**Developer cleaner is designed to preserve:**
- Project source files and Git repositories
- IDE settings, profiles, extensions and account credentials
- Android SDK installations and Gradle wrapper distributions
- `node_modules`, Python virtual environments and project package directories
- ChatGPT conversations and Codex configuration/session data

**Windows cleaner is designed to preserve:**
- Browser passwords, cookies and browsing history
- Installed applications and registry entries
- Windows Update components
- Unrelated personal documents and project files

Locked or protected files may be skipped. Package-manager cache cleanup can trigger large downloads on future builds. Project build folders should only be removed when you are comfortable regenerating them.

## 📁 Repository layout

```text
Environment-Deep-Cleaner/
├── scripts/
│   ├── Developer-Environment-Deep-Cleaner.ps1
│   └── Windows11-Deep-Cleaner-v2.0.1.ps1
├── docs/
│   └── index.html
├── CHANGELOG.md
├── RELEASE_NOTES.md
├── LICENSE
└── README.md
```

## 📊 Reports

The scripts write reports to folders on the current user's Desktop:

- `Developer-Cleaner-Reports`
- `DeepCleaner-Reports`

Review reports before sharing them. They can contain local usernames, paths, machine details or other identifying information.

## 🧪 Compatibility and limitations

- Intended for Windows 11; PowerShell 5.1+.
- Some cleanup targets depend on the installed application and its version.
- Run with elevated permissions only when necessary.
- Cache folder names and contents can change between application releases.
- Estimated recovered space may differ from the actual change reported by Windows.
- These scripts are not a substitute for backups or a tested endpoint-management policy.

## 🤝 Contributing

Issues, bug reports and carefully reviewed improvements are welcome.

When reporting a problem, include your Windows version, PowerShell version, cleaner version and the relevant error output. Redact usernames, personal paths, tokens and machine-specific information.

## 📜 License

Released under the [Apache License 2.0](LICENSE).

<div align="center">

---

**Built with care by [SuBZeRo](https://github.com/Dr-SuBZeRo)**

<sub>Clean responsibly. Keep your development environment under control.</sub>

</div>

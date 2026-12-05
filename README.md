<div align="center">

# Environment Deep Cleaner

### Three focused PowerShell tools. One clear purpose each.

[![Latest Release](https://img.shields.io/github/v/release/Dr-SuBZeRo/Environment-Deep-Cleaner?style=for-the-badge)](https://github.com/Dr-SuBZeRo/Environment-Deep-Cleaner/releases)
[![License](https://img.shields.io/github/license/Dr-SuBZeRo/Environment-Deep-Cleaner?style=for-the-badge)](LICENSE)
[![Stars](https://img.shields.io/github/stars/Dr-SuBZeRo/Environment-Deep-Cleaner?style=for-the-badge)](https://github.com/Dr-SuBZeRo/Environment-Deep-Cleaner/stargazers)

**Maintained by [SuBZeRo](https://github.com/Dr-SuBZeRo)**

[Releases](https://github.com/Dr-SuBZeRo/Environment-Deep-Cleaner/releases) · [Issues](https://github.com/Dr-SuBZeRo/Environment-Deep-Cleaner/issues) · [Documentation](docs/)

</div>

---

## Choose the right script

| Script | Current version | Purpose |
|---|---:|---|
| [Windows 11 System Auditor](scripts/Windows11-System-Auditor-v1.0.3.ps1) | **1.0.3** | Read-only inventory and JSON/Markdown reports |
| [Windows 11 Deep Cleaner](scripts/Windows11-Deep-Cleaner-v2.0.1.ps1) | **2.0.1** | Windows temporary files and supported caches |
| [Developer Environment Deep Cleaner](scripts/Developer-Environment-Deep-Cleaner.ps1) | **3.0.1** | IDE, developer-tool and build caches |

Each utility has one maintained script in `scripts/`. Older System Auditor copies have been removed to prevent users downloading the wrong version.

## 1. Windows 11 System Auditor v1.0.3

Use this first when you want to understand your PC before deciding what to remove.

**Inventory includes**
- Windows version/build, computer model, CPU, RAM, BIOS and graphics
- Physical disks, partitions, volumes, capacity and free space
- Installed applications from uninstall registry entries
- Signed drivers and present devices with non-OK status
- All Windows services, including running, stopped, manual and disabled services
- Service state, startup mode, account, process ID, description, executable path and advisory classification
- Startup entries and scheduled tasks
- Known temporary/cache locations, file counts, sizes and old-file counts
- Large files (500 MB+) and selected folder metadata
- Developer tools and common SDK locations
- Recent hotfixes and critical/error System events

**Run**

Download the [System Auditor v1.0.3](scripts/Windows11-System-Auditor-v1.0.3.ps1), open PowerShell in the download folder, and run:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File ".\Windows11-System-Auditor-v1.0.3.ps1"
```

Reports are saved to `Desktop\Windows-System-Audit\` as timestamped JSON and Markdown files.

Optional parameters:

```powershell
# Scan selected drives only
.\Windows11-System-Auditor-v1.0.3.ps1 -ScanRoots C:\,G:\

# Skip recursive file/folder metadata enumeration
.\Windows11-System-Auditor-v1.0.3.ps1 -SkipFileScan

# Skip scheduled tasks
.\Windows11-System-Auditor-v1.0.3.ps1 -SkipScheduledTasks

# Include full user-profile paths in reports
.\Windows11-System-Auditor-v1.0.3.ps1 -IncludeFullPaths

# Change output directory
.\Windows11-System-Auditor-v1.0.3.ps1 -OutputDirectory "D:\Audit-Reports"
```

**Read-only:** The auditor does not delete, uninstall, stop services, change startup settings, modify drivers, repair Windows or edit registry values. File enumeration reads metadata only; it does not open file contents. Protected Windows, Program Files and other system directories are excluded from recursive file enumeration, while installed apps, drivers and services are inventoried through Windows management interfaces.

**Service warning:** Service classifications are heuristic review hints, not safe-to-disable recommendations. Stopped or Manual services may be required on demand. Verify dependencies, Windows features and vendor guidance before changing any service.

**Privacy:** User-profile paths are redacted by default. Reports can still include software names, hardware details, filenames, event messages and other identifying metadata. Review both reports before sharing them. Avoid `-IncludeFullPaths` unless needed.

Full details: [System Auditor documentation](docs/SYSTEM-AUDITOR.md).

## 2. Windows 11 Deep Cleaner v2.0.1

For general Windows housekeeping:
- User and Windows temporary folders
- Selected Windows, DirectX and NVIDIA caches
- Supported Chromium and Firefox browser cache folders
- Eligible old Windows Error Reporting files and crash dumps
- Recycle Bin cleanup when selected
- Application-leftover discovery is review-only

Run:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File ".\Windows11-Deep-Cleaner-v2.0.1.ps1"
```

Inspect the script and its preview/confirmation prompts before allowing cleanup. Close applications whose caches are being cleared.

## 3. Developer Environment Deep Cleaner v3.0.1

For developer workstations:
- VS Code, Visual Studio and Antigravity cache locations
- ChatGPT/OpenAI application cache locations
- Old IDE/Codex logs and crash reports
- Optional npm, pnpm, Yarn, pip, NuGet and Gradle cache cleanup
- Project build-output and dependency-folder review

Run:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File ".\Developer-Environment-Deep-Cleaner.ps1"
```

Use Preview Only first. Package-cache cleanup can cause future builds to download dependencies again.

**Designed to preserve:** project source, Git repositories, IDE settings/extensions, Android SDK installations, Gradle wrapper distributions, project dependencies, Python virtual environments, ChatGPT conversations and Codex configuration/session data. Review the script for the exact scope.

## Safety guidance

- Read the script before running it. Use scripts only from this repository or a release you trust.
- Start with preview/dry-run modes where available.
- Run elevated only when a specific operation requires it.
- Keep a current backup of important files.
- Do not treat large files, old caches, empty folders or service classifications as proof that something is unnecessary.
- Do not disable Windows services based solely on an audit report.
- Cleanup can cause applications or build tools to recreate caches or download packages again.

## Compatibility

- Windows 11
- Windows PowerShell 5.1 or later
- Some targets depend on installed software, permissions and application versions.
- Locked or protected files may be skipped.
- These scripts are maintenance utilities, not a substitute for backups or managed endpoint policies.

## Repository layout

```text
Environment-Deep-Cleaner/
├── scripts/
│   ├── Windows11-System-Auditor-v1.0.3.ps1
│   ├── Windows11-Deep-Cleaner-v2.0.1.ps1
│   └── Developer-Environment-Deep-Cleaner.ps1
├── docs/
│   ├── index.html
│   └── SYSTEM-AUDITOR.md
├── CHANGELOG.md
├── RELEASE_NOTES.md
├── RELEASE_NOTES_SYSTEM_AUDITOR_v1.0.3.md
├── LICENSE
└── README.md
```

## Reports and privacy

- System Auditor: `Desktop\Windows-System-Audit\` (JSON + Markdown)
- Windows cleaner: `DeepCleaner-Reports\`
- Developer cleaner: `Developer-Cleaner-Reports\`

Inspect reports before sharing. Paths, filenames, app inventories, device details and event messages may identify your system or reveal personal information.

## Contributing

Bug reports and carefully reviewed improvements are welcome. Include Windows version, PowerShell version, script version and the relevant error output. Redact usernames, personal paths, device identifiers and secrets.

## License

Apache License 2.0. See [LICENSE](LICENSE).

<div align="center">

**Built and maintained by [SuBZeRo](https://github.com/Dr-SuBZeRo)**

Clean responsibly. Keep your environment under control.

</div>

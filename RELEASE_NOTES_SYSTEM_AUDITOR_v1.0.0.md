# Windows 11 System Auditor v1.0.1

A read-only Windows system inventory tool that creates JSON and Markdown reports for technical review and AI-assisted system analysis.

## Audit coverage

- Windows edition, version, build, boot time and hotfix inventory
- CPU, RAM modules, BIOS, graphics adapters and computer model
- Physical disks, partitions, drive capacity and free space
- Installed applications from Windows uninstall registry entries
- Signed driver inventory and present devices reporting non-OK status
- Complete Windows services inventory, including running, stopped, automatic, manual and disabled services
- Service descriptions, startup mode, logon account, process ID, service type, exit code, executable path and advisory review classification
- Startup entries, Windows services and scheduled tasks
- Known temporary/cache folder counts, sizes and old-file counts
- Metadata-only large-file scan (500 MB+) and directory inventory
- Common developer tools and SDK locations
- Recent critical/error events from the System event log

## Output

Creates both files in Desktop\Windows-System-Audit:
- `Windows-System-Audit-<timestamp>.json`
- `Windows-System-Audit-<timestamp>.md`

## Run

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File ".\Windows11-System-Auditor-v1.0.0.ps1"
```

Optional:
- `-ScanRoots C:\\,G:\\` to choose file scan roots
- `-SkipFileScan` to skip recursive file/folder metadata scanning
- `-SkipScheduledTasks` to skip task inventory
- `-IncludeFullPaths` to include unredacted local paths
- `-MaxFiles 500` to limit large-file entries in the report

## Safety and privacy

This utility is read-only. It does not delete files, uninstall applications, change services, modify drivers, repair Windows or edit registry values. File scanning reads metadata only and does not open file contents. Windows, Program Files, ProgramData and protected system folders are excluded from recursive file enumeration; installed software, drivers and services are inventoried through Windows management interfaces.

User-profile paths are redacted by default. However, report data can still include app inventory, device identifiers, filenames, folder names, event messages and software versions. Review the JSON and Markdown before uploading. Do not share reports publicly without inspecting and redacting them.

Empty folders, large files, old caches, non-OK device states and service classifications are review signals, not proof of a problem or safe-to-remove item. Never disable services based only on the report; verify dependencies and vendor guidance first.

**License:** Apache License 2.0

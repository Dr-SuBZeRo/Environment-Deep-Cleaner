# Windows 11 System Auditor v1.0.3

A read-only Windows inventory utility that generates timestamped JSON and Markdown reports.

## Changes

- Fixed PowerShell 5.1 parsing in Markdown report generation.
- Retained the full Windows services inventory, including stopped and disabled services.
- Retained advisory service classifications and explicit warnings against disabling services based on classifications alone.
- Consolidated the repository to one current System Auditor script.
- Updated usage documentation and privacy guidance.

## Run

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File ".\Windows11-System-Auditor-v1.0.3.ps1"
```

Reports are saved by default to `Desktop\Windows-System-Audit\` as JSON and Markdown.

## Safety

This script is read-only with respect to the system. It does not delete files, uninstall applications, modify registry settings, change drivers or alter Windows services. It creates report files. File scanning reads metadata only and excludes protected system directories from recursive enumeration.

Service classifications are advisory heuristics, not instructions to disable services. Review the report for personal and device-specific information before sharing.

**Compatibility:** Windows 11, Windows PowerShell 5.1 or later.

**License:** Apache License 2.0.

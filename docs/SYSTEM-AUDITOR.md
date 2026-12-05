# Windows 11 System Auditor v1.0.3

A read-only PowerShell inventory utility for Windows 11. It produces timestamped JSON and Markdown reports to support manual review and AI-assisted analysis before cleanup decisions.

## Current script

`scripts/Windows11-System-Auditor-v1.0.3.ps1`

Only this version is maintained in the repository. Earlier 1.0.0, 1.0.1 and 1.0.2 copies are superseded and have been removed from `scripts/`.

## Requirements

- Windows 11
- Windows PowerShell 5.1 or later
- Administrator rights are not required for every section, but elevated access may improve inventory completeness.
- File scan roots must exist and be accessible.

## Run

From the folder containing the script:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File ".\Windows11-System-Auditor-v1.0.3.ps1"
```

The default output folder is:

```text
Desktop\Windows-System-Audit\
```

Two timestamped files are created:
- `Windows-System-Audit-<timestamp>.json`
- `Windows-System-Audit-<timestamp>.md`

## Parameters

| Parameter | Purpose |
|---|---|
| `-ScanRoots C:\,G:\` | Restrict recursive file metadata enumeration to selected roots. |
| `-MaxFiles 500` | Maximum number of large-file entries included in the report (valid range 50-5000). |
| `-OldTempDays 7` | Age threshold used for old-file counts in known temporary/cache locations (valid range 1-3650). |
| `-IncludeFullPaths` | Include unredacted user-profile and computer paths in reports. |
| `-SkipFileScan` | Skip recursive file/folder metadata enumeration. |
| `-SkipScheduledTasks` | Skip scheduled-task inventory. |
| `-OutputDirectory "D:\Audit-Reports"` | Choose a different report output directory. |

## Inventory coverage

- Windows edition, version, build, architecture and last boot time
- Computer manufacturer/model, CPU, memory modules, BIOS and graphics adapters
- Physical disks, partitions and fixed logical volumes
- Installed applications from Windows uninstall registry entries
- Signed Plug and Play driver inventory and present devices with non-OK status
- Startup registry entries and Win32 startup commands
- All Windows services, including stopped and disabled services
- Service description, state, startup mode, logon account, process ID, service type, exit code, executable path and advisory classification
- Scheduled tasks and available last-run information
- Known temporary/cache locations with file counts, sizes and old-file counts
- Large files (500 MB+) and direct folder metadata
- Developer command-line tools and common SDK directories
- Recent hotfixes and critical/error events from the System event log

## File scan scope and limitations

The recursive scan reads filesystem metadata only. It does not open file contents. To avoid expensive and risky crawling, it excludes protected/system locations including Windows, Program Files, ProgramData, Recovery, the Recycle Bin and System Volume Information. Installed apps, drivers and services are inventoried separately through Windows management interfaces.

Folder sizes in the report are direct-file totals, not recursive subtree totals. Access-denied locations may be skipped. A scan is therefore an inventory aid, not a forensic or guaranteed complete disk catalogue.

## Service interpretation

Service classifications are heuristic review hints only. They are not Microsoft recommendations and do not determine whether a service is safe to disable. A stopped or Manual service may be started on demand, required by a Windows feature, hardware, security product or application dependency. Check the service's purpose, dependencies, event logs and vendor documentation before making changes.

The auditor never stops, starts, disables, enables or reconfigures services.

## Read-only behaviour

The auditor does not:
- Delete files or folders
- Uninstall applications
- Stop or change services
- Modify drivers or device settings
- Repair Windows
- Edit registry values
- Change startup entries or scheduled tasks

It creates the report directory and writes the JSON and Markdown reports. File enumeration reads metadata only.

## Privacy

User-profile paths are redacted to `%USERPROFILE%` by default. The reports can still contain installed application names, hardware/device identifiers, filenames, folder names, software versions, event messages, task details and local paths outside the user profile.

Review both reports before uploading or sharing them. Do not publish reports without removing personal and device-specific information. Use `-IncludeFullPaths` only when you deliberately need unredacted paths.

## Troubleshooting

- If PowerShell reports a parser error, confirm you downloaded the current v1.0.3 script from this repository rather than copying source from a formatted webpage.
- If some sections are empty, rerun with appropriate permissions and inspect the warnings in the JSON/Markdown report.
- If the recursive scan takes too long, use `-ScanRoots` or `-SkipFileScan`.
- If the report contains sensitive paths, rerun without `-IncludeFullPaths`.

## License

Apache License 2.0.

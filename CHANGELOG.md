# Changelog

## v1.0.1 — Windows 11 System Auditor

- Expanded service inventory to include all services, including stopped and disabled entries.
- Added service state, startup mode, logon account, process ID, service type, exit code, description and executable path.
- Added conservative advisory classifications and review notes; no service changes are performed.
- Added a complete services table and review notes to the Markdown report.


## v1.0.0 — Windows 11 System Auditor

- Added read-only system inventory for Windows edition/build, hardware, memory and graphics.
- Added physical disk, volume and partition inventory.
- Added installed application inventory from Windows uninstall registry entries.
- Added signed driver inventory and present devices with non-OK status.
- Added startup entries, services and scheduled tasks.
- Added known temp/cache folder size and age inventory.
- Added metadata-only large-file and folder scan for selected fixed drives.
- Added developer tool and common SDK directory discovery.
- Added recent hotfix and System event summary.
- Added JSON and Markdown report generation with user-profile path redaction by default.
- No delete, uninstall, repair, service modification, driver change or registry modification operations.

## v3.0.1 — Developer Environment Deep Cleaner

- Fixed NuGet cleanup detection so `dotnet nuget locals` is only invoked when a .NET SDK is installed.
- Added standalone `nuget.exe` detection.
- Added clearer skip messages when NuGet tooling is unavailable.
- Updated project-root selection to prompt the operator instead of embedding machine-specific project paths.
- Corrected the menu version label.

## v3.0.0 — Developer Environment Deep Cleaner

- Added cleanup options for VS Code, Visual Studio, Antigravity and ChatGPT/OpenAI cache locations.
- Added old IDE/Codex log and crash-report cleanup.
- Added optional package-manager cache cleanup.
- Added project build-output and dependency-folder review.
- Added text and CSV reports.

## v2.0.1 — Windows 11 Deep Cleaner

- Fixed incomplete `Join-Path` expressions in the application-leftovers scanner.
- Kept application-leftover discovery in review-only mode.
- Added/retained safe handling for locked and inaccessible files.
- Added browser-cache scanning for supported Chromium profiles and Firefox profiles.
- Added optional Recycle Bin cleanup and cleanup reporting.

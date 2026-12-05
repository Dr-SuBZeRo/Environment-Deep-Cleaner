# Changelog

All notable repository changes are documented here.

## Windows 11 System Auditor v1.0.3

- Consolidated the auditor into one maintained script.
- Fixed Windows PowerShell 5.1 parsing in Markdown report generation by avoiding nested interpolated expressions in the affected output lines.
- Kept the complete services inventory, including running, stopped, manual and disabled services.
- Kept service classifications advisory only; the auditor does not change service configuration.
- Updated README and documentation with the correct filename, run commands, parameters, report locations and privacy guidance.
- Removed superseded v1.0.0, v1.0.1 and v1.0.2 script copies from the active scripts directory.

## Windows 11 System Auditor v1.0.1

- Expanded service inventory to include all services, including stopped and disabled entries.
- Added service state, startup mode, logon account, process ID, service type, exit code, description and executable path.
- Added conservative advisory classifications and review notes; no service changes are performed.

## Windows 11 System Auditor v1.0.0

- Added read-only inventory for Windows, hardware, storage, applications, drivers, startup entries, services and scheduled tasks.
- Added known temporary/cache folder inventory and metadata-only file scanning.
- Added developer tool discovery and recent Windows health/event summaries.
- Added JSON and Markdown report generation with user-profile path redaction by default.

## Developer Environment Deep Cleaner v3.0.1

- Fixed NuGet cleanup detection so `dotnet nuget locals` is only invoked when a .NET SDK is installed.
- Added standalone `nuget.exe` detection.
- Added clearer skip messages when NuGet tooling is unavailable.
- Replaced machine-specific project paths with operator-selected project roots.
- Corrected the menu version label.

## Developer Environment Deep Cleaner v3.0.0

- Added cleanup options for VS Code, Visual Studio, Antigravity and ChatGPT/OpenAI cache locations.
- Added old IDE/Codex log and crash-report cleanup.
- Added optional package-manager cache cleanup.
- Added project build-output and dependency-folder review.
- Added text and CSV reports.

## Windows 11 Deep Cleaner v2.0.1

- Fixed incomplete `Join-Path` expressions in the application-leftovers scanner.
- Kept application-leftover discovery in review-only mode.
- Added/retained safe handling for locked and inaccessible files.
- Added browser-cache scanning for supported Chromium and Firefox profiles.
- Added optional Recycle Bin cleanup and cleanup reporting.

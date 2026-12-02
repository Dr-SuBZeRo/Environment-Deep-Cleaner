# Changelog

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

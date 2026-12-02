# Developer Environment Deep Cleaner

A menu-driven PowerShell utility for Windows 11 that removes selected disposable caches, temporary files, old logs, crash reports and optionally selected project build outputs.

**Current version:** `v3.0.1`  
**Developer:** [SuBZeRo](https://github.com/Dr-SuBZeRo)  
**License:** Apache License 2.0

## Features

- Visual Studio Code and VS Code Insiders cache folders
- Visual Studio ComponentModel cache
- Antigravity IDE cache locations
- ChatGPT/OpenAI desktop cache locations where matching folders exist
- Old IDE/Codex log and crash-report files
- Windows and user temporary files
- Optional npm, pnpm, Yarn, pip, NuGet and Gradle cache cleanup
- Project build-output scan and optional cleanup
- Timestamped text reports and CSV project-folder review reports

## Requirements

- Windows 10/11
- Windows PowerShell 5.1 or PowerShell 7+
- Administrator terminal recommended for Windows-wide temporary locations
- Relevant package managers must already be installed to use their cleanup commands

## Quick start

1. Download `Developer-Environment-Deep-Cleaner.ps1` from the latest GitHub Release.
2. Open Windows Terminal or PowerShell. Run as Administrator if you want Windows-wide temporary cleanup.
3. Change to the folder containing the script.
4. Start it:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File ".\Developer-Environment-Deep-Cleaner.ps1"
```

For preview mode, which lists file/folder deletion candidates without deleting them:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File ".\Developer-Environment-Deep-Cleaner.ps1" -PreviewOnly
```

## Menu

| Option | Action |
|---|---|
| 1 | Clean IDE application caches |
| 2 | Clean old IDE/Codex logs and crash reports |
| 3 | Clean Windows and user temporary files |
| 4 | Clean optional package-manager caches |
| 5 | Scan project build outputs and dependencies (report only) |
| 6 | Clean selected project build outputs |
| 7 | Recommended cleanup (IDE caches, logs, temporary files) |
| 8 | Full cleanup (recommended cleanup plus optional package caches and project scan) |
| 9 | Exit |

## Project scan and build-output cleanup

Options 5 and 6 ask you to enter one or more project root directories separated by semicolons. Example:

```text
G:\Projects;D:\Work
```

The scanner reports folders named `build`, `bin`, `obj`, `.gradle`, `node_modules`, `.venv`, `venv`, and `packages`.

Only `build`, `bin`, `obj`, and project-local `.gradle` folders are eligible for the dedicated cleanup option. You must type the confirmation phrase shown by the script. Review the paths carefully before confirming.

## Important safety behaviour

The utility is intentionally conservative. It does not intentionally remove:

- Project source files or Git repositories
- IDE settings, profiles, extensions or account credentials
- Android SDK installations or Gradle wrapper distributions
- `node_modules`, Python virtual environments, or project `packages` directories
- ChatGPT conversations or Codex configuration/session data
- Browser passwords, cookies or browsing history
- Windows Update components or Windows Event Logs
- Registry entries or installed applications

Package-manager caches are optional. Removing them can cause future builds or installs to download packages again. The script checks for a .NET SDK before invoking `dotnet nuget`; it can use standalone `nuget.exe` if present.

Locked or inaccessible files may be skipped. Close the relevant IDEs and terminals before cleaning their caches.

## Reports

Reports are saved to:

```text
Desktop\Developer-Cleaner-Reports\
```

They include cleanup actions and, when project scanning finds candidates, a CSV review report.

## Limitations

- Cache folder locations vary by application version and installation method. Only known paths are checked.
- A folder name alone cannot prove that a project directory is disposable. Review scan results before deleting build outputs.
- The utility has not been independently validated across every Windows/IDE configuration. Test with `-PreviewOnly` first and review the output.
- Estimated recovered space is based on pre-deletion file sizes and may differ from actual disk-space changes.

## Contributing

Bug reports and improvements are welcome. Please include:
- Windows version and PowerShell version
- The menu option used
- Relevant error output with usernames, local paths and other personal information redacted

Do not submit cleanup reports containing personal paths or machine details unless you have reviewed and redacted them.

## License

Licensed under the Apache License, Version 2.0. See [LICENSE](LICENSE).

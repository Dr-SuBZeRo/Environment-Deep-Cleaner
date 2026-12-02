# Developer Environment Deep Cleaner v3.0.1

This release improves NuGet tool detection and removes machine-specific project paths from the public script.

## Highlights

- Detects an installed .NET SDK before using `dotnet nuget locals`.
- Detects standalone `nuget.exe` separately.
- Prompts users for project root folders rather than assuming a particular drive or personal project layout.
- Keeps dependency folders and project source out of automatic cleanup.

## Before running

Run with `-PreviewOnly` first, close IDEs before cache cleanup, and carefully review project build-output paths before confirming deletion.

This is a community utility. Cache paths and application behaviour differ by Windows and application version; test on your own system before relying on it.

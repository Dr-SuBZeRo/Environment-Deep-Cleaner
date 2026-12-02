#requires -Version 5.1
<#
Developer Environment Deep Cleaner v3.0.1
For Windows 11: VS Code, Visual Studio, Antigravity, ChatGPT/Codex,
and selected developer package/build caches.

SAFETY:
- Preserves IDE settings, extensions, accounts, credentials and project source.
- Does not delete node_modules, .venv, NuGet packages, Android SDKs,
  Git data, Codex sessions/configuration, or ChatGPT conversations.
- Package-manager caches and global Gradle caches are optional because
  clearing them can require large downloads on the next build.
- Project generated folders are listed first; only selected build-output
  folder names can be cleaned by the dedicated menu option.
#>

[CmdletBinding()]
param(
    [switch]$PreviewOnly,
    [ValidateRange(1,3650)][int]$OldLogDays = 30
)

$ErrorActionPreference = 'Continue'
$script:Totals = [ordered]@{
    Files = 0
    Folders = 0
    Skipped = 0
    Bytes = [int64]0
}
$script:ReportDir = Join-Path ([Environment]::GetFolderPath('Desktop')) 'Developer-Cleaner-Reports'
$script:ReportFile = $null
$script:Preview = [bool]$PreviewOnly

function Test-IsAdmin {
    $id = [Security.Principal.WindowsIdentity]::GetCurrent()
    $p = New-Object Security.Principal.WindowsPrincipal($id)
    return $p.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
}

function Format-Size([long]$N) {
    if ($N -ge 1GB) { return ('{0:N2} GB' -f ($N / 1GB)) }
    if ($N -ge 1MB) { return ('{0:N2} MB' -f ($N / 1MB)) }
    if ($N -ge 1KB) { return ('{0:N2} KB' -f ($N / 1KB)) }
    return "$N bytes"
}

function Add-Report([string]$Line) {
    if ($script:ReportFile) { Add-Content -LiteralPath $script:ReportFile -Value $Line -Encoding UTF8 }
}

function Get-ItemBytes([string]$Path) {
    try {
        if (Test-Path -LiteralPath $Path -PathType Leaf) {
            return [long](Get-Item -LiteralPath $Path -Force -ErrorAction Stop).Length
        }
        $v = (Get-ChildItem -LiteralPath $Path -File -Force -Recurse -ErrorAction SilentlyContinue |
            Measure-Object -Property Length -Sum).Sum
        if ($null -eq $v) { return [long]0 }
        return [long]$v
    } catch { return [long]0 }
}

function Remove-DeveloperItem([string]$Path) {
    if (-not (Test-Path -LiteralPath $Path)) { return }
    $item = Get-Item -LiteralPath $Path -Force -ErrorAction SilentlyContinue
    if (-not $item) { return }

    $bytes = Get-ItemBytes -Path $Path
    if ($script:Preview) {
        Write-Host ("  PREVIEW {0}" -f $Path) -ForegroundColor DarkYellow
        Add-Report ("PREVIEW`t{0}`t{1}" -f $bytes,$Path)
        return
    }

    try {
        Remove-Item -LiteralPath $Path -Recurse -Force -ErrorAction Stop
        if ($item.PSIsContainer) { $script:Totals.Folders++ } else { $script:Totals.Files++ }
        $script:Totals.Bytes += $bytes
        Add-Report ("REMOVED`t{0}`t{1}" -f $bytes,$Path)
    } catch {
        $script:Totals.Skipped++
        Add-Report ("SKIPPED`t{0}`t{1}" -f $_.Exception.Message,$Path)
    }
}

function Clear-CacheFolder([string]$Path) {
    if (-not (Test-Path -LiteralPath $Path -PathType Container)) { return }
    Write-Host "  $Path" -ForegroundColor DarkCyan
    $children = @(Get-ChildItem -LiteralPath $Path -Force -ErrorAction SilentlyContinue)
    foreach ($child in $children) { Remove-DeveloperItem -Path $child.FullName }
}

function Clear-OldFiles {
    param([string[]]$Roots, [string[]]$Extensions, [int]$Days = $OldLogDays)
    $cutoff = (Get-Date).AddDays(-$Days)
    foreach ($root in $Roots) {
        if (-not (Test-Path -LiteralPath $root -PathType Container)) { continue }
        Write-Host "  Scanning $root" -ForegroundColor DarkCyan
        $files = Get-ChildItem -LiteralPath $root -File -Force -Recurse -ErrorAction SilentlyContinue |
            Where-Object { $_.LastWriteTime -lt $cutoff -and $Extensions -contains $_.Extension.ToLowerInvariant() }
        foreach ($file in $files) { Remove-DeveloperItem -Path $file.FullName }
    }
}

function Get-EditorCacheTargets {
    $targets = New-Object 'System.Collections.Generic.List[string]'
    $appData = $env:APPDATA
    $local = $env:LOCALAPPDATA

    # VS Code stable and Insiders. Only disposable cache directories.
    $editorRoots = @(
        (Join-Path $appData 'Code'),
        (Join-Path $appData 'Code - Insiders'),
        (Join-Path $appData 'Antigravity')
    )
    foreach ($root in $editorRoots) {
        foreach ($leaf in @('Cache','CachedData','Code Cache','GPUCache','DawnCache')) {
            $p = Join-Path $root $leaf
            if (Test-Path -LiteralPath $p -PathType Container) { [void]$targets.Add($p) }
        }
        # Chromium/Electron cache folders sometimes live under Local AppData.
        $localRoot = Join-Path $local (Split-Path $root -Leaf)
        foreach ($leaf in @('Cache','Code Cache','GPUCache','DawnCache')) {
            $p = Join-Path $localRoot $leaf
            if (Test-Path -LiteralPath $p -PathType Container) { [void]$targets.Add($p) }
        }
    }
    return @($targets | Select-Object -Unique)
}

function Get-VisualStudioCacheTargets {
    $targets = New-Object 'System.Collections.Generic.List[string]'
    $vsRoot = Join-Path $env:LOCALAPPDATA 'Microsoft\VisualStudio'
    if (Test-Path -LiteralPath $vsRoot -PathType Container) {
        $instances = Get-ChildItem -LiteralPath $vsRoot -Directory -Force -ErrorAction SilentlyContinue
        foreach ($instance in $instances) {
            foreach ($leaf in @('ComponentModelCache')) {
                $p = Join-Path $instance.FullName $leaf
                if (Test-Path -LiteralPath $p -PathType Container) { [void]$targets.Add($p) }
            }
        }
    }
    $vsCommon = Join-Path $env:LOCALAPPDATA 'Microsoft\VSCommon'
    if (Test-Path -LiteralPath $vsCommon -PathType Container) {
        $targets.Add((Join-Path $vsCommon 'MEFCacheBackup')) | Out-Null
    }
    return @($targets | Where-Object { Test-Path -LiteralPath $_ -PathType Container } | Select-Object -Unique)
}

function Invoke-IDECacheCleanup {
    Write-Host "`n[ IDE APPLICATION CACHES ]" -ForegroundColor Yellow
    $targets = @()
    $targets += Get-EditorCacheTargets
    $targets += Get-VisualStudioCacheTargets
    foreach ($p in ($targets | Select-Object -Unique)) { Clear-CacheFolder -Path $p }

    # ChatGPT desktop app cache: only exact known cache directory names.
    # Do not touch account data, conversations, auth, or Codex config/session data.
    $chatRoots = @(
        (Join-Path $env:APPDATA 'ChatGPT'),
        (Join-Path $env:LOCALAPPDATA 'ChatGPT'),
        (Join-Path $env:APPDATA 'OpenAI'),
        (Join-Path $env:LOCALAPPDATA 'OpenAI')
    )
    foreach ($root in $chatRoots) {
        foreach ($leaf in @('Cache','Code Cache','GPUCache','DawnCache')) {
            $p = Join-Path $root $leaf
            if (Test-Path -LiteralPath $p -PathType Container) { Clear-CacheFolder -Path $p }
        }
    }
}

function Invoke-IDELogCleanup {
    Write-Host "`n[ OLD IDE / CODEX LOGS AND CRASH REPORTS ]" -ForegroundColor Yellow
    $roots = @(
        (Join-Path $env:APPDATA 'Code\logs'),
        (Join-Path $env:APPDATA 'Code - Insiders\logs'),
        (Join-Path $env:APPDATA 'Antigravity\logs'),
        (Join-Path $env:LOCALAPPDATA 'Antigravity\logs'),
        (Join-Path $env:LOCALAPPDATA 'Microsoft\VisualStudio'),
        (Join-Path $env:APPDATA '.codex\logs'),
        (Join-Path $env:USERPROFILE '.codex\logs'),
        (Join-Path $env:LOCALAPPDATA 'CrashDumps')
    )
    $extensions = @('.log','.old','.dmp','.mdmp','.etl','.wer')
    Clear-OldFiles -Roots ($roots | Select-Object -Unique) -Extensions $extensions
    Write-Host "  Only matching files older than $OldLogDays days are eligible." -ForegroundColor Gray
}

function Invoke-WindowsTempCleanup {
    Write-Host "`n[ WINDOWS / USER TEMP ]" -ForegroundColor Yellow
    $roots = @($env:TEMP,$env:TMP,(Join-Path $env:LOCALAPPDATA 'Temp'))
    if (Test-IsAdmin) { $roots += (Join-Path $env:windir 'Temp') }
    foreach ($root in ($roots | Where-Object { $_ } | Select-Object -Unique)) {
        Clear-CacheFolder -Path $root
    }
}

function Invoke-PackageCacheCleanup {
    Write-Host "`n[ OPTIONAL PACKAGE-MANAGER CACHES ]" -ForegroundColor Yellow
    Write-Warning 'This removes downloaded package caches, NOT project dependencies. Future builds/installations may download packages again.'
    $confirm = Read-Host 'Type CLEAR-CACHES to continue'
    if ($confirm -cne 'CLEAR-CACHES') {
        Write-Host 'Package cache cleanup cancelled.' -ForegroundColor Gray
        return
    }

    # npm cache
    if (Get-Command npm -ErrorAction SilentlyContinue) {
        if ($script:Preview) { Write-Host 'PREVIEW: npm cache clean --force' -ForegroundColor DarkYellow }
        else { npm cache clean --force }
    }

    # pnpm store prune removes unreferenced packages, not packages used by projects.
    if (Get-Command pnpm -ErrorAction SilentlyContinue) {
        if ($script:Preview) { Write-Host 'PREVIEW: pnpm store prune' -ForegroundColor DarkYellow }
        else { pnpm store prune }
    }

    # Yarn cache
    if (Get-Command yarn -ErrorAction SilentlyContinue) {
        if ($script:Preview) { Write-Host 'PREVIEW: yarn cache clean' -ForegroundColor DarkYellow }
        else { yarn cache clean }
    }

    # pip cache
    if (Get-Command pip -ErrorAction SilentlyContinue) {
        if ($script:Preview) { Write-Host 'PREVIEW: pip cache purge' -ForegroundColor DarkYellow }
        else { pip cache purge }
    }

    # NuGet global packages/cache. Only use dotnet's NuGet command when an SDK
    # is actually installed. A dotnet host/runtime without an SDK cannot run
    # "dotnet nuget locals".
    $dotnetCmd = Get-Command dotnet -ErrorAction SilentlyContinue
    $hasDotnetSdk = $false
    if ($dotnetCmd) {
        try {
            $sdkList = @(& $dotnetCmd.Source --list-sdks 2>$null)
            if ($LASTEXITCODE -eq 0 -and $sdkList.Count -gt 0) {
                $hasDotnetSdk = $true
            }
        } catch {
            $hasDotnetSdk = $false
        }
    }

    if ($hasDotnetSdk) {
        if ($script:Preview) {
            Write-Host 'PREVIEW: dotnet nuget locals all --clear' -ForegroundColor DarkYellow
        } else {
            Write-Host 'Clearing .NET NuGet caches...' -ForegroundColor DarkCyan
            & $dotnetCmd.Source nuget locals all --clear
            if ($LASTEXITCODE -ne 0) {
                Write-Warning 'NuGet cache cleanup returned an error. Continuing with other cleanup tasks.'
            }
        }
    } else {
        Write-Host 'Skipping .NET NuGet cleanup: no .NET SDK detected (dotnet host/runtime alone is insufficient).' -ForegroundColor Gray
    }

    # Standalone NuGet CLI, if installed separately. Avoid duplicating work
    # when the dotnet SDK path above already handled NuGet.
    $nugetCmd = Get-Command nuget -ErrorAction SilentlyContinue
    if (-not $hasDotnetSdk -and $nugetCmd) {
        if ($script:Preview) {
            Write-Host 'PREVIEW: nuget locals all -clear' -ForegroundColor DarkYellow
        } else {
            Write-Host 'Clearing standalone NuGet caches...' -ForegroundColor DarkCyan
            & $nugetCmd.Source locals all -clear
            if ($LASTEXITCODE -ne 0) {
                Write-Warning 'Standalone NuGet cache cleanup returned an error.'
            }
        }
    } elseif (-not $hasDotnetSdk) {
        Write-Host 'Skipping NuGet CLI cleanup: neither a .NET SDK nor standalone nuget.exe was found.' -ForegroundColor Gray
    }

    # Gradle caches: leave wrapper distributions intact so the Gradle launcher remains available.
    $gradleCaches = Join-Path $env:USERPROFILE '.gradle\caches'
    $gradleDaemon = Join-Path $env:USERPROFILE '.gradle\daemon'
    Clear-CacheFolder -Path $gradleCaches
    Clear-CacheFolder -Path $gradleDaemon

    Write-Host 'Package cache commands completed (where the tools were installed).' -ForegroundColor Green
}

function Get-ProjectRoots {
    $raw = Read-Host 'Enter project root folder path(s), separated by semicolons (blank to cancel)'
    if ([string]::IsNullOrWhiteSpace($raw)) {
        Write-Host 'Project scan cancelled.' -ForegroundColor Gray
        return @()
    }

    $valid = New-Object 'System.Collections.Generic.List[string]'
    foreach ($entry in ($raw -split ';')) {
        $candidate = $entry.Trim().Trim('"')
        if (Test-Path -LiteralPath $candidate -PathType Container) {
            if (-not $valid.Contains($candidate)) { [void]$valid.Add($candidate) }
        } else {
            Write-Warning "Project root does not exist or is inaccessible: $candidate"
        }
    }
    return @($valid)
}

function Invoke-ProjectArtifactScan {
    Write-Host "`n[ PROJECT GENERATED FILES / DEPENDENCY REVIEW ]" -ForegroundColor Yellow
    $roots = @(Get-ProjectRoots)
    if ($roots.Count -eq 0) {
        Write-Host 'No valid project root folders were selected or found.' -ForegroundColor Gray
        return
    }

    $folderNames = @('build','bin','obj','.gradle','node_modules','.venv','venv','packages')
    $found = New-Object System.Collections.Generic.List[object]
    foreach ($root in $roots) {
        Write-Host "  Scanning $root" -ForegroundColor DarkCyan
        foreach ($name in $folderNames) {
            $matches = Get-ChildItem -LiteralPath $root -Directory -Force -Recurse -ErrorAction SilentlyContinue |
                Where-Object { $_.Name -eq $name }
            foreach ($m in $matches) {
                $size = Get-ItemBytes -Path $m.FullName
                $found.Add([pscustomobject]@{
                    ProjectRoot = $root
                    Folder = $m.Name
                    Size = (Format-Size $size)
                    Path = $m.FullName
                    Classification = $(if ($m.Name -in @('build','bin','obj','.gradle')) { 'Generated/build cache - potentially removable' } else { 'Dependency/environment - preserve unless deliberately rebuilding' })
                })
            }
        }
    }
    if ($found.Count -eq 0) {
        Write-Host 'No matching generated/dependency folders found.' -ForegroundColor Green
        return
    }

    $found | Sort-Object ProjectRoot,Folder | Format-Table -Wrap -AutoSize
    New-Item -ItemType Directory -Path $script:ReportDir -Force | Out-Null
    $csv = Join-Path $script:ReportDir ("Project-Folder-Review-{0}.csv" -f (Get-Date -Format 'yyyyMMdd-HHmmss'))
    $found | Export-Csv -LiteralPath $csv -NoTypeInformation -Encoding UTF8
    Write-Host "Review report: $csv" -ForegroundColor Cyan
    Write-Host 'node_modules, .venv, venv and packages are report-only and are never removed by this script.' -ForegroundColor Gray
}

function Invoke-ProjectBuildCleanup {
    Write-Host "`n[ PROJECT BUILD OUTPUT CLEANUP ]" -ForegroundColor Yellow
    Write-Warning 'This removes only folders named build, bin, obj and project-local .gradle under the project roots you enter.'
    Write-Warning 'It does not remove node_modules, Python environments, source files or package folders.'
    $confirm = Read-Host 'Type CLEAN-BUILD-OUTPUTS to continue'
    if ($confirm -cne 'CLEAN-BUILD-OUTPUTS') {
        Write-Host 'Project build cleanup cancelled.' -ForegroundColor Gray
        return
    }
    foreach ($root in (Get-ProjectRoots)) {
        foreach ($name in @('build','bin','obj','.gradle')) {
            $matches = Get-ChildItem -LiteralPath $root -Directory -Force -Recurse -ErrorAction SilentlyContinue |
                Where-Object { $_.Name -eq $name }
            foreach ($m in $matches) { Remove-DeveloperItem -Path $m.FullName }
        }
    }
}

function Start-CleanerReport {
    New-Item -ItemType Directory -Path $script:ReportDir -Force | Out-Null
    $script:ReportFile = Join-Path $script:ReportDir ("Developer-Cleanup-{0}.txt" -f (Get-Date -Format 'yyyyMMdd-HHmmss'))
    @(
        'Developer Environment Deep Cleaner v3.0.1'
        "Date: $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')"
        "Computer: $env:COMPUTERNAME"
        "User: $env:USERNAME"
        "Administrator: $(Test-IsAdmin)"
        "Preview only: $script:Preview"
        "Old log retention days: $OldLogDays"
        '--- Actions ---'
    ) | Set-Content -LiteralPath $script:ReportFile -Encoding UTF8
}

function Show-Summary {
    Write-Host "`n============================================" -ForegroundColor DarkCyan
    Write-Host ' DEVELOPER CLEANER SUMMARY' -ForegroundColor Cyan
    Write-Host '============================================' -ForegroundColor DarkCyan
    Write-Host ("Files removed       : {0}" -f $script:Totals.Files)
    Write-Host ("Folders removed     : {0}" -f $script:Totals.Folders)
    Write-Host ("Items skipped       : {0}" -f $script:Totals.Skipped)
    Write-Host ("Estimated recovered : {0}" -f (Format-Size $script:Totals.Bytes)) -ForegroundColor Green
    if ($script:Preview) { Write-Host 'PREVIEW MODE: no files were deleted.' -ForegroundColor Yellow }
    Write-Host "Report: $script:ReportFile" -ForegroundColor Gray
    Write-Host '============================================' -ForegroundColor DarkCyan
}

function Show-Menu {
    Clear-Host
    Write-Host '====================================================' -ForegroundColor DarkCyan
    Write-Host '       DEVELOPER ENVIRONMENT DEEP CLEANER v3.0.1' -ForegroundColor Cyan
    Write-Host '====================================================' -ForegroundColor DarkCyan
    Write-Host ("User: {0} | Administrator: {1} | Preview: {2}" -f $env:USERNAME,(Test-IsAdmin),$script:Preview)
    Write-Host ''
    Write-Host '  1. Clean IDE caches (VS Code, Visual Studio, Antigravity, ChatGPT)'
    Write-Host '  2. Clean old IDE / Codex logs and crash reports'
    Write-Host '  3. Clean Windows and user temporary files'
    Write-Host '  4. Clean OPTIONAL package caches (Gradle, npm, pnpm, Yarn, pip, NuGet)'
    Write-Host '  5. Scan project build outputs and dependencies (report only)'
    Write-Host '  6. Clean project build outputs (build/bin/obj/.gradle only)'
    Write-Host '  7. Recommended cleanup (1 + 2 + 3)'
    Write-Host '  8. Full cleanup (1 + 2 + 3 + 4 + 5)'
    Write-Host '  9. Exit'
    Write-Host ''
    Write-Host 'Protected: settings, extensions, accounts, source code, Git, SDKs,' -ForegroundColor Gray
    Write-Host 'Codex sessions/config, ChatGPT conversations and project dependencies.' -ForegroundColor Gray
    Write-Host '====================================================' -ForegroundColor DarkCyan
}

Start-CleanerReport
if (-not (Test-IsAdmin)) {
    Write-Warning 'Not running as Administrator. Some Visual Studio/system locations may be inaccessible.'
}

do {
    Show-Menu
    $choice = Read-Host 'Select an option (1-9)'
    switch ($choice) {
        '1' { Invoke-IDECacheCleanup; Read-Host 'Press Enter to continue' }
        '2' { Invoke-IDELogCleanup; Read-Host 'Press Enter to continue' }
        '3' { Invoke-WindowsTempCleanup; Read-Host 'Press Enter to continue' }
        '4' { Invoke-PackageCacheCleanup; Read-Host 'Press Enter to continue' }
        '5' { Invoke-ProjectArtifactScan; Read-Host 'Press Enter to continue' }
        '6' { Invoke-ProjectBuildCleanup; Read-Host 'Press Enter to continue' }
        '7' {
            Invoke-IDECacheCleanup
            Invoke-IDELogCleanup
            Invoke-WindowsTempCleanup
            Show-Summary
            Read-Host 'Press Enter to continue'
        }
        '8' {
            Invoke-IDECacheCleanup
            Invoke-IDELogCleanup
            Invoke-WindowsTempCleanup
            Invoke-PackageCacheCleanup
            Invoke-ProjectArtifactScan
            Show-Summary
            Read-Host 'Press Enter to continue'
        }
        '9' { break }
        default { Write-Host 'Invalid selection.' -ForegroundColor Red; Start-Sleep -Seconds 1 }
    }
} while ($true)

Show-Summary
Write-Host 'Developer cleanup session ended.' -ForegroundColor Green

#requires -Version 5.1
<#
Windows 11 Deep Cleaner v2.0.1
Safe, menu-driven cleanup utility for Windows 11 / PowerShell 5.1+

Run from an elevated PowerShell window for best results.
Application leftovers are REPORT-ONLY; nothing is automatically uninstalled
and no registry entries are deleted.

Examples:
  .\Windows11-Deep-Cleaner-v2.0.1.ps1
  .\Windows11-Deep-Cleaner-v2.0.1.ps1 -WhatIf
#>

[CmdletBinding(SupportsShouldProcess = $true)]
param(
    [ValidateRange(1,3650)][int]$OldLogDays = 30
)

$ErrorActionPreference = 'Continue'
$script:Stats = [ordered]@{
    FilesRemoved = 0
    FoldersRemoved = 0
    Skipped = 0
    BytesEstimated = [int64]0
}
$script:ReportRoot = Join-Path ([Environment]::GetFolderPath('Desktop')) 'DeepCleaner-Reports'
$script:ReportPath = $null

function Test-Admin {
    $identity = [Security.Principal.WindowsIdentity]::GetCurrent()
    $principal = New-Object Security.Principal.WindowsPrincipal($identity)
    return $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
}

function Format-Bytes([long]$Bytes) {
    if ($Bytes -ge 1GB) { return ('{0:N2} GB' -f ($Bytes / 1GB)) }
    if ($Bytes -ge 1MB) { return ('{0:N2} MB' -f ($Bytes / 1MB)) }
    if ($Bytes -ge 1KB) { return ('{0:N2} KB' -f ($Bytes / 1KB)) }
    return "$Bytes bytes"
}

function Get-PathBytes([string]$Path) {
    try {
        if (Test-Path -LiteralPath $Path -PathType Leaf) {
            return [long](Get-Item -LiteralPath $Path -Force -ErrorAction Stop).Length
        }
        $sum = (Get-ChildItem -LiteralPath $Path -Force -File -Recurse -ErrorAction SilentlyContinue |
            Measure-Object -Property Length -Sum).Sum
        if ($null -eq $sum) { return [long]0 }
        return [long]$sum
    } catch { return [long]0 }
}

function Write-ReportLine([string]$Message) {
    if ($script:ReportPath) {
        Add-Content -LiteralPath $script:ReportPath -Value $Message -Encoding UTF8
    }
}

function Remove-ItemSafely {
    param(
        [Parameter(Mandatory)][string]$Path,
        [switch]$Recurse
    )
    if (-not (Test-Path -LiteralPath $Path)) { return }
    $item = Get-Item -LiteralPath $Path -Force -ErrorAction SilentlyContinue
    if (-not $item) { return }
    $size = Get-PathBytes -Path $Path
    $description = if ($item.PSIsContainer) { 'Delete cache/temp folder' } else { 'Delete cache/temp file' }

    if ($WhatIfPreference) { Write-Host ("WHATIF: {0} - {1}" -f $description,$Path) -ForegroundColor DarkYellow; return }
    if ($true) {
        try {
            if ($item.PSIsContainer -or $Recurse) {
                Remove-Item -LiteralPath $Path -Force -Recurse -ErrorAction Stop
            } else {
                Remove-Item -LiteralPath $Path -Force -ErrorAction Stop
            }
            if ($item.PSIsContainer) { $script:Stats.FoldersRemoved++ }
            else { $script:Stats.FilesRemoved++ }
            $script:Stats.BytesEstimated += $size
            Write-ReportLine ("REMOVED`t{0}`t{1}" -f $size,$Path)
        } catch {
            $script:Stats.Skipped++
            Write-ReportLine ("SKIPPED`t{0}`t{1}" -f $_.Exception.Message,$Path)
        }
    }
}

function Clear-DirectoryContents {
    param([string]$Path)
    if (-not (Test-Path -LiteralPath $Path -PathType Container)) { return }
    Write-Host "  -> $Path" -ForegroundColor DarkCyan
    $children = @(Get-ChildItem -LiteralPath $Path -Force -ErrorAction SilentlyContinue)
    foreach ($child in $children) {
        Remove-ItemSafely -Path $child.FullName -Recurse
    }
}

function Clear-OldLogFiles {
    param([string[]]$Roots)
    $cutoff = (Get-Date).AddDays(-$OldLogDays)
    $extensions = @('.log','.old','.dmp','.mdmp','.etl','.wer','.tmp')
    foreach ($root in $Roots) {
        if (-not (Test-Path -LiteralPath $root -PathType Container)) { continue }
        Write-Host "  -> Scanning old reports: $root" -ForegroundColor DarkCyan
        $files = Get-ChildItem -LiteralPath $root -File -Force -Recurse -ErrorAction SilentlyContinue |
            Where-Object { $_.LastWriteTime -lt $cutoff -and $extensions -contains $_.Extension.ToLowerInvariant() }
        foreach ($file in $files) {
            Remove-ItemSafely -Path $file.FullName
        }
    }
}

function Get-BrowserCachePaths {
    $paths = New-Object 'System.Collections.Generic.List[string]'
    $local = $env:LOCALAPPDATA

    # Chromium-based browser profile cache folders.
    $chromiumRoots = @(
        (Join-Path $local 'Google\Chrome\User Data'),
        (Join-Path $local 'Microsoft\Edge\User Data'),
        (Join-Path $local 'BraveSoftware\Brave-Browser\User Data'),
        (Join-Path $local 'Vivaldi\User Data'),
        (Join-Path $local 'Chromium\User Data')
    )
    foreach ($root in $chromiumRoots) {
        if (-not (Test-Path -LiteralPath $root -PathType Container)) { continue }
        $profiles = Get-ChildItem -LiteralPath $root -Directory -Force -ErrorAction SilentlyContinue |
            Where-Object { $_.Name -eq 'Default' -or $_.Name -match '^Profile \d+$' -or $_.Name -eq 'Guest Profile' }
        foreach ($profile in $profiles) {
            foreach ($leaf in @('Cache','Code Cache','GPUCache','DawnCache')) {
                $candidate = Join-Path $profile.FullName $leaf
                if (Test-Path -LiteralPath $candidate -PathType Container) { [void]$paths.Add($candidate) }
            }
            # Newer Chromium versions may store cache under Network\Cache.
            $networkCache = Join-Path $profile.FullName 'Network\Cache'
            if (Test-Path -LiteralPath $networkCache -PathType Container) { [void]$paths.Add($networkCache) }
        }
    }

    # Firefox: cache folders for all profiles, including profiles outside the default path.
    $firefoxRoots = @(
        (Join-Path $local 'Mozilla\Firefox\Profiles'),
        (Join-Path $env:APPDATA 'Mozilla\Firefox\Profiles')
    )
    foreach ($root in $firefoxRoots) {
        if (-not (Test-Path -LiteralPath $root -PathType Container)) { continue }
        $profiles = Get-ChildItem -LiteralPath $root -Directory -Force -ErrorAction SilentlyContinue
        foreach ($profile in $profiles) {
            foreach ($leaf in @('cache2','startupCache')) {
                $candidate = Join-Path $profile.FullName $leaf
                if (Test-Path -LiteralPath $candidate -PathType Container) { [void]$paths.Add($candidate) }
            }
        }
    }
    return @($paths | Select-Object -Unique)
}

function Invoke-TempCleanup {
    Write-Host "`n[ TEMPORARY FILES ]" -ForegroundColor Yellow
    $targets = @($env:TEMP, $env:TMP, (Join-Path $env:LOCALAPPDATA 'Temp'))
    if (Test-Admin) { $targets += (Join-Path $env:windir 'Temp') }
    foreach ($target in ($targets | Where-Object { $_ } | Select-Object -Unique)) {
        Clear-DirectoryContents -Path $target
    }
}

function Invoke-WindowsCacheCleanup {
    Write-Host "`n[ WINDOWS & GRAPHICS CACHE ]" -ForegroundColor Yellow
    $targets = @(
        (Join-Path $env:LOCALAPPDATA 'D3DSCache'),
        (Join-Path $env:LOCALAPPDATA 'NVIDIA\DXCache'),
        (Join-Path $env:LOCALAPPDATA 'NVIDIA\GLCache'),
        (Join-Path $env:LOCALAPPDATA 'Microsoft\Windows\INetCache')
    )
    foreach ($target in $targets) { Clear-DirectoryContents -Path $target }

    # Remove only thumbnail/icon database files from Explorer's cache folder.
    $explorerCache = Join-Path $env:LOCALAPPDATA 'Microsoft\Windows\Explorer'
    if (Test-Path -LiteralPath $explorerCache) {
        Get-ChildItem -LiteralPath $explorerCache -File -Force -ErrorAction SilentlyContinue |
            Where-Object { $_.Name -match '^(thumbcache|iconcache).*\.db$' } |
            ForEach-Object { Remove-ItemSafely -Path $_.FullName }
    }
}

function Invoke-BrowserCleanup {
    Write-Host "`n[ BROWSER CACHE ]" -ForegroundColor Yellow
    $running = @(Get-Process -ErrorAction SilentlyContinue |
        Where-Object { $_.ProcessName -match '^(chrome|msedge|firefox|brave|vivaldi)$' } |
        Select-Object -ExpandProperty ProcessName -Unique)
    if ($running.Count -gt 0) {
        Write-Warning ("Browsers are running: {0}. Close them first; locked files will be skipped." -f ($running -join ', '))
    }
    $paths = @(Get-BrowserCachePaths)
    if ($paths.Count -eq 0) { Write-Host 'No supported browser cache folders found.'; return }
    foreach ($path in $paths) { Clear-DirectoryContents -Path $path }
    Write-Host ("Detected {0} browser cache folders." -f $paths.Count) -ForegroundColor Gray
}

function Invoke-OldLogCleanup {
    Write-Host "`n[ OLD LOGS & CRASH REPORTS ]" -ForegroundColor Yellow
    $roots = @(
        (Join-Path $env:ProgramData 'Microsoft\Windows\WER\ReportArchive'),
        (Join-Path $env:ProgramData 'Microsoft\Windows\WER\ReportQueue'),
        (Join-Path $env:LOCALAPPDATA 'Microsoft\Windows\WER\ReportArchive'),
        (Join-Path $env:LOCALAPPDATA 'Microsoft\Windows\WER\ReportQueue'),
        (Join-Path $env:LOCALAPPDATA 'CrashDumps')
    )
    Clear-OldLogFiles -Roots $roots
    Write-Host "Only matching files older than $OldLogDays days are eligible." -ForegroundColor Gray
}

function Invoke-RecycleBinCleanup {
    Write-Host "`n[ RECYCLE BIN ]" -ForegroundColor Yellow
    $driveLetters = @(Get-CimInstance Win32_LogicalDisk -Filter 'DriveType=3' -ErrorAction SilentlyContinue |
        ForEach-Object { $_.DeviceID.TrimEnd(':') } | Where-Object { $_ })
    if ($driveLetters.Count -eq 0) {
        Write-Warning 'No local fixed drives were found.'
        return
    }
    foreach ($letter in $driveLetters) {
        if ($WhatIfPreference) { Write-Host "WHATIF: Empty Recycle Bin on ${letter}:" -ForegroundColor DarkYellow; continue }
        if ($true) {
            try {
                Clear-RecycleBin -DriveLetter $letter -Force -ErrorAction Stop
                Write-Host "  Emptied Recycle Bin on ${letter}:" -ForegroundColor Green
            } catch {
                Write-Warning "Could not empty Recycle Bin on ${letter}: $($_.Exception.Message)"
                Write-ReportLine ("RECYCLEBIN-SKIPPED`t{0}`t{1}" -f $letter,$_.Exception.Message)
            }
        }
    }
}

function Invoke-EmptyFolderCleanup {
    Write-Host "`n[ EMPTY TEMP FOLDERS ]" -ForegroundColor Yellow
    $roots = @($env:TEMP, (Join-Path $env:LOCALAPPDATA 'Temp'))
    if (Test-Admin) { $roots += (Join-Path $env:windir 'Temp') }
    foreach ($root in ($roots | Select-Object -Unique)) {
        if (-not (Test-Path -LiteralPath $root -PathType Container)) { continue }
        # Bottom-up, and only inside known temporary directories.
        $dirs = @(Get-ChildItem -LiteralPath $root -Directory -Force -Recurse -ErrorAction SilentlyContinue |
            Sort-Object { $_.FullName.Length } -Descending)
        foreach ($dir in $dirs) {
            $remaining = @(Get-ChildItem -LiteralPath $dir.FullName -Force -ErrorAction SilentlyContinue)
            if ($remaining.Count -eq 0) {
                Remove-ItemSafely -Path $dir.FullName
            }
        }
    }
}

function Invoke-LeftoverScan {
    Write-Host "`n[ APPLICATION LEFTOVERS - REVIEW ONLY ]" -ForegroundColor Yellow
    Write-Host 'Scanning common locations for folders that may belong to removed apps.' -ForegroundColor Gray
    Write-Host 'No folders or registry entries will be deleted by this scan.' -ForegroundColor Green

    $roots = @(
        (Join-Path $env:LOCALAPPDATA 'Programs'),
        (Join-Path $env:LOCALAPPDATA 'Packages'),
        $env:APPDATA,
        $env:LOCALAPPDATA,
        $env:ProgramFiles,
        ${env:ProgramFiles(x86)}
    ) | Where-Object { $_ -and (Test-Path -LiteralPath $_ -PathType Container) } | Select-Object -Unique

    $results = New-Object System.Collections.Generic.List[object]
    foreach ($root in $roots) {
        $children = Get-ChildItem -LiteralPath $root -Directory -Force -ErrorAction SilentlyContinue
        foreach ($folder in $children) {
            # Conservative candidates only: empty folders, or folders whose name
            # resembles common uninstall residue. This is not proof of an orphan.
            $isEmpty = $false
            try { $isEmpty = (@(Get-ChildItem -LiteralPath $folder.FullName -Force -ErrorAction Stop)).Count -eq 0 } catch {}
            if ($isEmpty) {
                $results.Add([pscustomobject]@{
                    Path = $folder.FullName
                    Size = 0
                    Reason = 'Empty folder - verify before deleting'
                })
            }
        }
    }

    if ($results.Count -eq 0) {
        Write-Host 'No empty candidate folders found in the scanned locations.' -ForegroundColor Green
    } else {
        $results | Format-Table -AutoSize
        Write-Host ("Found {0} empty candidate folders. Review the report before manual removal." -f $results.Count) -ForegroundColor Yellow
        $csv = Join-Path $script:ReportRoot ("Leftover-Review-{0}.csv" -f (Get-Date -Format 'yyyyMMdd-HHmmss'))
        New-Item -ItemType Directory -Path $script:ReportRoot -Force | Out-Null
        $results | Export-Csv -LiteralPath $csv -NoTypeInformation -Encoding UTF8
        Write-Host "Review CSV: $csv" -ForegroundColor Cyan
    }
}

function Show-Summary {
    Write-Host "`n============================================" -ForegroundColor DarkCyan
    Write-Host '             CLEANUP SUMMARY' -ForegroundColor Cyan
    Write-Host '============================================' -ForegroundColor DarkCyan
    Write-Host ("Files removed       : {0}" -f $script:Stats.FilesRemoved)
    Write-Host ("Folders removed     : {0}" -f $script:Stats.FoldersRemoved)
    Write-Host ("Items skipped       : {0}" -f $script:Stats.Skipped)
    Write-Host ("Estimated recovered : {0}" -f (Format-Bytes $script:Stats.BytesEstimated)) -ForegroundColor Green
    if ($script:ReportPath) { Write-Host "Report              : $script:ReportPath" -ForegroundColor Gray }
    Write-Host 'Cache files may be recreated by Windows and applications.' -ForegroundColor Gray
    Write-Host '============================================' -ForegroundColor DarkCyan
}

function Start-Report {
    New-Item -ItemType Directory -Path $script:ReportRoot -Force | Out-Null
    $script:ReportPath = Join-Path $script:ReportRoot ("Cleanup-{0}.txt" -f (Get-Date -Format 'yyyyMMdd-HHmmss'))
    @(
        'Windows 11 Deep Cleaner v2.0.1'
        "Started: $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')"
        "Computer: $env:COMPUTERNAME"
        "User: $env:USERNAME"
        "Old log retention days: $OldLogDays"
        "WhatIf: $WhatIfPreference"
        '--- Actions ---'
    ) | Set-Content -LiteralPath $script:ReportPath -Encoding UTF8
}

function Show-Menu {
    Clear-Host
    Write-Host '================================================' -ForegroundColor DarkCyan
    Write-Host '          WINDOWS 11 DEEP CLEANER v2.0.1' -ForegroundColor Cyan
    Write-Host '================================================' -ForegroundColor DarkCyan
    Write-Host ("User: {0}   Admin: {1}" -f $env:USERNAME,(Test-Admin))
    Write-Host ''
    Write-Host '  1. Quick cleanup (Temp + Windows/graphics cache)'
    Write-Host '  2. Browser cache (all detected profiles)'
    Write-Host '  3. Old logs and crash reports'
    Write-Host '  4. Empty temporary folders'
    Write-Host '  5. Empty Recycle Bin'
    Write-Host '  6. Scan possible application leftovers (report only)'
    Write-Host '  7. Full safe cleanup (1-5)'
    Write-Host '  8. Run all cleanup + leftover scan (1-6)'
    Write-Host '  9. Exit'
    Write-Host ''
    Write-Host 'Safety: no registry cleaning, app uninstalling, personal-file deletion,' -ForegroundColor Gray
    Write-Host 'browser cookies/password/history deletion, or Windows Update reset.' -ForegroundColor Gray
    Write-Host '================================================' -ForegroundColor DarkCyan
}

if (-not (Test-Admin)) {
    Write-Warning 'Not running as Administrator. Some system-wide locations may be inaccessible.'
}
Start-Report

do {
    Show-Menu
    $choice = Read-Host 'Select an option (1-9)'
    switch ($choice) {
        '1' {
            Invoke-TempCleanup
            Invoke-WindowsCacheCleanup
            Read-Host 'Press Enter to continue'
        }
        '2' {
            Invoke-BrowserCleanup
            Read-Host 'Press Enter to continue'
        }
        '3' {
            Invoke-OldLogCleanup
            Read-Host 'Press Enter to continue'
        }
        '4' {
            Invoke-EmptyFolderCleanup
            Read-Host 'Press Enter to continue'
        }
        '5' {
            Invoke-RecycleBinCleanup
            Read-Host 'Press Enter to continue'
        }
        '6' {
            Invoke-LeftoverScan
            Read-Host 'Press Enter to continue'
        }
        '7' {
            Invoke-TempCleanup
            Invoke-WindowsCacheCleanup
            Invoke-BrowserCleanup
            Invoke-OldLogCleanup
            Invoke-EmptyFolderCleanup
            Invoke-RecycleBinCleanup
            Show-Summary
            Read-Host 'Press Enter to continue'
        }
        '8' {
            Invoke-TempCleanup
            Invoke-WindowsCacheCleanup
            Invoke-BrowserCleanup
            Invoke-OldLogCleanup
            Invoke-EmptyFolderCleanup
            Invoke-RecycleBinCleanup
            Invoke-LeftoverScan
            Show-Summary
            Read-Host 'Press Enter to continue'
        }
        '9' { break }
        default {
            Write-Host 'Invalid selection.' -ForegroundColor Red
            Start-Sleep -Seconds 1
        }
    }
} while ($true)

Show-Summary
Write-Host "`nDeep Cleaner session ended." -ForegroundColor Green

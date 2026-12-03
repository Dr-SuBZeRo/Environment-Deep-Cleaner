#requires -Version 5.1
<#
Windows 11 System Auditor v1.0.3
Read-only inventory. Generates JSON and Markdown. Never deletes or modifies anything.
File scanning reads metadata only; file contents are never opened.
#>
[CmdletBinding()]
param(
 [string[]]$ScanRoots,
 [ValidateRange(50,5000)][int]$MaxFiles=500,
 [ValidateRange(1,3650)][int]$OldTempDays=7,
 [switch]$IncludeFullPaths,
 [switch]$SkipFileScan,
 [switch]$SkipScheduledTasks,
 [string]$OutputDirectory=(Join-Path ([Environment]::GetFolderPath('Desktop')) 'Windows-System-Audit')
)
$ErrorActionPreference='Continue'
$script:Warnings=New-Object 'System.Collections.Generic.List[string]'
$script:AccessDenied=0;$script:FilesScanned=0;$script:FoldersScanned=0
$script:UserRoot=[Environment]::GetFolderPath('UserProfile');$script:Started=Get-Date

function Convert-PathForReport([string]$Path){
 if([string]::IsNullOrWhiteSpace($Path)){return $Path}
 if(-not $IncludeFullPaths -and $script:UserRoot){$Path=[regex]::Replace($Path,[regex]::Escape($script:UserRoot),'%USERPROFILE%','IgnoreCase')}
 if(-not $IncludeFullPaths -and $env:COMPUTERNAME){$Path=$Path -replace [regex]::Escape($env:COMPUTERNAME),'%COMPUTERNAME%'}
 return $Path
}
function Size-Text([long]$N){
 if($N -ge 1TB){return ('{0:N2} TB' -f ($N/1TB))}
 if($N -ge 1GB){return ('{0:N2} GB' -f ($N/1GB))}
 if($N -ge 1MB){return ('{0:N2} MB' -f ($N/1MB))}
 if($N -ge 1KB){return ('{0:N2} KB' -f ($N/1KB))}
 return "$N bytes"
}
function Get-Apps {
 $keys=@('HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\*','HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\*','HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\*')
 $list=New-Object System.Collections.Generic.List[object]
 foreach($key in $keys){foreach($a in (Get-ItemProperty -Path $key -ErrorAction SilentlyContinue)){
  if($a.DisplayName){$list.Add([pscustomobject]@{Name=$a.DisplayName;Version=$a.DisplayVersion;Publisher=$a.Publisher;InstallDate=$a.InstallDate;InstallLocation=(Convert-PathForReport $a.InstallLocation);Scope=if($key -like 'HKCU:*'){'User'}else{'Machine'};UninstallEntryPresent=[bool]$a.UninstallString})}
 }}
 return @($list | Sort-Object Name,Version -Unique)
}
function Get-Hardware {
 $os=Get-CimInstance Win32_OperatingSystem -ErrorAction SilentlyContinue
 $cs=Get-CimInstance Win32_ComputerSystem -ErrorAction SilentlyContinue
 $bios=Get-CimInstance Win32_BIOS -ErrorAction SilentlyContinue
 $cpu=@(Get-CimInstance Win32_Processor -ErrorAction SilentlyContinue | ForEach-Object {[pscustomobject]@{Name=$_.Name;Cores=$_.NumberOfCores;Threads=$_.NumberOfLogicalProcessors;MaxMHz=$_.MaxClockSpeed}})
 $ram=@(Get-CimInstance Win32_PhysicalMemory -ErrorAction SilentlyContinue | ForEach-Object {[pscustomobject]@{CapacityBytes=[long]$_.Capacity;Capacity=(Size-Text ([long]$_.Capacity));SpeedMHz=$_.Speed;Manufacturer=$_.Manufacturer;PartNumber=$_.PartNumber}})
 $gpu=@(Get-CimInstance Win32_VideoController -ErrorAction SilentlyContinue | ForEach-Object {[pscustomobject]@{Name=$_.Name;DriverVersion=$_.DriverVersion;VideoMode=$_.VideoModeDescription}})
 return [pscustomobject]@{Manufacturer=$cs.Manufacturer;Model=$cs.Model;Architecture=$cs.SystemType;RAMBytes=[long]$cs.TotalPhysicalMemory;RAM=(Size-Text ([long]$cs.TotalPhysicalMemory));BIOS=[pscustomobject]@{Vendor=$bios.Manufacturer;Version=$bios.SMBIOSBIOSVersion;Date=$bios.ReleaseDate};OS=[pscustomobject]@{Name=$os.Caption;Version=$os.Version;Build=$os.BuildNumber;Architecture=$os.OSArchitecture;InstallDate=$os.InstallDate;LastBoot=$os.LastBootUpTime};CPU=$cpu;MemoryModules=$ram;GPU=$gpu}
}
function Get-Storage {
 $disks=@(Get-CimInstance Win32_DiskDrive -ErrorAction SilentlyContinue | ForEach-Object {[pscustomobject]@{Model=$_.Model;Interface=$_.InterfaceType;SizeBytes=[long]$_.Size;Size=(Size-Text ([long]$_.Size));Status=$_.Status}})
 $vols=@(Get-CimInstance Win32_LogicalDisk -Filter 'DriveType=3' -ErrorAction SilentlyContinue | ForEach-Object {[pscustomobject]@{Drive=$_.DeviceID;Label=$_.VolumeName;FileSystem=$_.FileSystem;SizeBytes=[long]$_.Size;FreeBytes=[long]$_.FreeSpace;Size=(Size-Text ([long]$_.Size));Free=(Size-Text ([long]$_.FreeSpace));FreePercent=if($_.Size -gt 0){[math]::Round(100*$_.FreeSpace/$_.Size,1)}else{$null}}})
 $parts=@(Get-Partition -ErrorAction SilentlyContinue | ForEach-Object {[pscustomobject]@{Disk=$_.DiskNumber;Partition=$_.PartitionNumber;DriveLetter=$_.DriveLetter;Type=$_.Type;SizeBytes=[long]$_.Size;Boot=$_.IsBoot;System=$_.IsSystem}})
 return [pscustomobject]@{Disks=$disks;Volumes=$vols;Partitions=$parts}
}
function Get-Drivers {
 $drivers=@(Get-CimInstance Win32_PnPSignedDriver -ErrorAction SilentlyContinue | ForEach-Object {[pscustomobject]@{Device=$_.DeviceName;Manufacturer=$_.Manufacturer;Provider=$_.DriverProviderName;Version=$_.DriverVersion;Date=$_.DriverDate;INF=$_.InfName;Signed=$_.IsSigned;DeviceID=$_.DeviceID}})
 $bad=@(Get-PnpDevice -PresentOnly -ErrorAction SilentlyContinue | Where-Object {$_.Status -ne 'OK'} | Select-Object -First 300 | ForEach-Object {[pscustomobject]@{Class=$_.Class;Name=$_.FriendlyName;Status=$_.Status;Problem=$_.Problem;InstanceID=$_.InstanceId}})
 return [pscustomobject]@{Drivers=$drivers;NonOKDevices=$bad}
}
function Get-Startup {
 $items=New-Object System.Collections.Generic.List[object]
 $keys=@('HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Run','HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Run','HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\Run','HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\RunOnce')
 foreach($key in $keys){$p=Get-ItemProperty -Path $key -ErrorAction SilentlyContinue;if($p){foreach($v in $p.PSObject.Properties){if($v.Name -notmatch '^PS'){$items.Add([pscustomobject]@{Source=$key;Name=$v.Name;Command=(Convert-PathForReport ([string]$v.Value))})}}}}
 Get-CimInstance Win32_StartupCommand -ErrorAction SilentlyContinue | ForEach-Object {$items.Add([pscustomobject]@{Source='StartupCommand';Name=$_.Name;Command=(Convert-PathForReport $_.Command);Location=$_.Location;User=$_.User})}
 return $items.ToArray()
}
function Get-Services {
 # Inventory ALL services, including stopped and disabled services.
 # Classification is advisory only; this script never changes service settings.
 $coreNames=@('RpcSs','DcomLaunch','RpcEptMapper','PlugPlay','Power','EventLog','Winmgmt','Schedule','ProfSvc','SamSs','LSM','gpsvc','BFE','MpsSvc','WinDefend','WdNisSvc','SecurityHealthService','wuauserv','BITS','CryptSvc','TrustedInstaller','Dhcp','Dnscache','NlaSvc','LanmanWorkstation','LanmanServer','AudioEndpointBuilder','Audiosrv','WlanSvc','Wcmsvc','W32Time','UserManager','TokenBroker','Appinfo','CoreMessagingRegistrar','StateRepository','BrokerInfrastructure','Themes','DeviceInstall','DsmSvc','WudfSvc','StorSvc','vss')
 $services=@(Get-CimInstance Win32_Service -ErrorAction SilentlyContinue | ForEach-Object {
   $class='Review required'
   $reason='Purpose depends on installed hardware, Windows features and workflow. Do not disable based on this report alone.'
   if($coreNames -contains $_.Name){
     $class='Critical / commonly required'
     $reason='Windows core, security, networking, device, update or user-session function. Keep enabled unless authoritative Microsoft/vendor guidance says otherwise.'
   } elseif($_.StartMode -eq 'Disabled'){
     $class='Already disabled'
     $reason='Currently configured as disabled. Do not change without understanding why.'
   } elseif($_.StartMode -eq 'Auto' -and $_.State -eq 'Stopped'){
     $class='Automatic but stopped - investigate'
     $reason='May be trigger-started, delayed, failed or waiting for a dependency. Stopped does not mean unnecessary.'
   } elseif($_.PathName -notmatch '(?i)\\Windows\\'){
     $class='Non-Windows executable path - review'
     $reason='May belong to an application, driver, security product or hardware utility. Identify its publisher and dependencies first.'
   } elseif($_.PathName -match '(?i)\\Windows\\System32\\|\\Windows\\SysWOW64\\'){
     $class='Windows component - review carefully'
     $reason='System directory location does not by itself prove whether the service is safe to disable.'
   }
   [pscustomobject]@{
     Name=$_.Name;DisplayName=$_.DisplayName;Description=$_.Description
     State=$_.State;StartMode=$_.StartMode;StartName=$_.StartName
     ProcessId=$_.ProcessId;ServiceType=$_.ServiceType;ExitCode=$_.ExitCode
     Path=(Convert-PathForReport $_.PathName)
     Classification=$class;ReviewReason=$reason
   }
 })
 return @($services | Sort-Object DisplayName,Name)
}
function Get-Tasks {
 if($SkipScheduledTasks){return @()}
 try{return @(Get-ScheduledTask -ErrorAction Stop | ForEach-Object {$t=$_;$i=$null;try{$i=$t | Get-ScheduledTaskInfo -ErrorAction Stop}catch{};[pscustomobject]@{Name=$t.TaskName;Path=$t.TaskPath;State=[string]$t.State;Author=$t.Author;Description=$t.Description;Actions=@($t.Actions | ForEach-Object {[pscustomobject]@{Program=(Convert-PathForReport $_.Execute);Arguments=$_.Arguments;WorkingDirectory=(Convert-PathForReport $_.WorkingDirectory)}});LastRun=if($i){$i.LastRunTime}else{$null};LastResult=if($i){$i.LastTaskResult}else{$null}}})}
 catch{$script:Warnings.Add("Scheduled task scan unavailable: $($_.Exception.Message)");return @()}
}
function Get-TempCaches {
 $roots=@($env:TEMP,(Join-Path $env:LOCALAPPDATA 'Temp'),(Join-Path $env:windir 'Temp'),(Join-Path $env:LOCALAPPDATA 'D3DSCache'),(Join-Path $env:LOCALAPPDATA 'NVIDIA\DXCache'),(Join-Path $env:LOCALAPPDATA 'NVIDIA\GLCache'),(Join-Path $env:LOCALAPPDATA 'Microsoft\Windows\INetCache'),(Join-Path $env:LOCALAPPDATA 'CrashDumps'),(Join-Path $env:ProgramData 'Microsoft\Windows\WER\ReportArchive'),(Join-Path $env:ProgramData 'Microsoft\Windows\WER\ReportQueue'),(Join-Path $env:APPDATA 'Code\Cache'),(Join-Path $env:APPDATA 'Code\CachedData'),(Join-Path $env:APPDATA 'Antigravity\Cache')) | Where-Object {$_} | Select-Object -Unique
 $out=New-Object System.Collections.Generic.List[object];$cut=(Get-Date).AddDays(-$OldTempDays)
 foreach($p in $roots){if(Test-Path -LiteralPath $p -PathType Container){$n=0;$bytes=[long]0;$old=0;Get-ChildItem -LiteralPath $p -File -Force -Recurse -ErrorAction SilentlyContinue | ForEach-Object {$n++;$bytes += [long]$_.Length;if($_.LastWriteTime -lt $cut){$old++}};$out.Add([pscustomobject]@{Path=(Convert-PathForReport $p);Files=$n;Bytes=$bytes;Size=(Size-Text $bytes);OldFiles=$old;ReviewOnly=$true})}}
 return $out.ToArray()
}
function Get-DevTools {
 $names=@('git','code','node','npm','npx','pnpm','yarn','python','py','pip','java','javac','gradle','dotnet','nuget','adb','fastboot','flutter','dart','go','rustc','cargo','cmake','docker','winget','choco','scoop')
 $found=New-Object System.Collections.Generic.List[object]
 foreach($n in $names){$c=Get-Command $n -ErrorAction SilentlyContinue | Select-Object -First 1;if($c){$ver=$null;try{$v=& $c.Source --version 2>&1 | Select-Object -First 1;if($v){$ver=[string]$v}}catch{};$found.Add([pscustomobject]@{Name=$n;Path=(Convert-PathForReport $c.Source);Version=$ver})}}
 $known=@((Join-Path $env:LOCALAPPDATA 'Android\Sdk'),(Join-Path $env:USERPROFILE '.gradle'),(Join-Path $env:USERPROFILE '.nuget\packages'),(Join-Path $env:APPDATA 'npm'),(Join-Path $env:LOCALAPPDATA 'Programs\Microsoft VS Code'),(Join-Path $env:ProgramFiles 'Microsoft Visual Studio'))
 return [pscustomobject]@{Commands=$found.ToArray();KnownDirectories=@($known | Where-Object {$_ -and (Test-Path -LiteralPath $_)} | ForEach-Object {Convert-PathForReport $_})}
}
function Get-FileMetadata {
 if($SkipFileScan){return [pscustomobject]@{Skipped=$true;FilesScanned=0;FoldersScanned=0;LargeFiles=@();LargestFolders=@();EmptyFolders=@();Notes=@('File scan skipped by parameter.','File contents are never read.')}}
 if(-not $ScanRoots -or $ScanRoots.Count -eq 0){$ScanRoots=@(Get-CimInstance Win32_LogicalDisk -Filter 'DriveType=3' -ErrorAction SilentlyContinue | ForEach-Object {$_.DeviceID+'\'} )}
 $large=New-Object System.Collections.Generic.List[object];$folderTotals=@{};$empty=New-Object System.Collections.Generic.List[string]
 $exclude=@('System Volume Information','$Recycle.Bin','Windows','Program Files','Program Files (x86)','ProgramData','Recovery','PerfLogs')
 foreach($r0 in $ScanRoots){$r=[Environment]::ExpandEnvironmentVariables($r0);if(-not(Test-Path -LiteralPath $r -PathType Container)){$script:Warnings.Add("Scan root missing: $r0");continue}
  Write-Host " Scanning file metadata: $r" -ForegroundColor DarkCyan
  $stack=New-Object 'System.Collections.Generic.Stack[string]';$stack.Push((Resolve-Path -LiteralPath $r).Path)
  while($stack.Count -gt 0){$p=$stack.Pop();try{$children=Get-ChildItem -LiteralPath $p -Force -ErrorAction Stop;$script:FoldersScanned++;$direct=[long]0;$count=0
   foreach($x in $children){$count++;if($x.PSIsContainer){if(($x.Attributes -band [IO.FileAttributes]::ReparsePoint) -ne 0){continue};if($exclude -contains $x.Name){continue};$stack.Push($x.FullName)}else{$script:FilesScanned++;$direct += [long]$x.Length;if($x.Length -ge 500MB){$large.Add([pscustomobject]@{Path=(Convert-PathForReport $x.FullName);Bytes=[long]$x.Length;Size=(Size-Text ([long]$x.Length));Modified=$x.LastWriteTime;Extension=$x.Extension})}}}
   $folderTotals[$p]=$direct;if($count -eq 0){$empty.Add((Convert-PathForReport $p))}
  }catch{$script:AccessDenied++}}
 }
 $largest=@($folderTotals.GetEnumerator() | Sort-Object Value -Descending | Select-Object -First 500 | ForEach-Object {[pscustomobject]@{Path=(Convert-PathForReport $_.Key);DirectBytes=[long]$_.Value;DirectSize=(Size-Text ([long]$_.Value))}})
 return [pscustomobject]@{Skipped=$false;Roots=@($ScanRoots | ForEach-Object {Convert-PathForReport $_});FilesScanned=$script:FilesScanned;FoldersScanned=$script:FoldersScanned;LargeFiles=@($large | Sort-Object Bytes -Descending | Select-Object -First $MaxFiles);LargestFolders=$largest;EmptyFolders=@($empty | Select-Object -First 500);Notes=@('File contents are never read.','Windows, Program Files, ProgramData, Recovery and protected system directories are excluded from recursive file enumeration.','Folder sizes are direct file totals, not recursive subtree totals.','Empty folders are candidates for manual review, not proof of leftovers.') }
}
function Get-WindowsEvents {
 $hotfix=@(Get-HotFix -ErrorAction SilentlyContinue | Sort-Object InstalledOn -Descending | Select-Object -First 20 | ForEach-Object {[pscustomobject]@{ID=$_.HotFixID;Description=$_.Description;Date=$_.InstalledOn}})
 $events=@();try{$events=@(Get-WinEvent -FilterHashtable @{LogName='System';Level=1,2;StartTime=(Get-Date).AddDays(-7)} -MaxEvents 100 -ErrorAction Stop | Select-Object -First 50 | ForEach-Object {$m=$_.Message -replace '[\r\n]+',' ';if($m.Length -gt 350){$m=$m.Substring(0,350)};[pscustomobject]@{Time=$_.TimeCreated;Provider=$_.ProviderName;ID=$_.Id;Level=$_.LevelDisplayName;Message=$m}})}catch{$script:Warnings.Add('System error event inventory unavailable.')}
 return [pscustomobject]@{RecentHotFixes=$hotfix;RecentSystemErrors=$events}
}
function New-Markdown($D) {
 $l=New-Object System.Collections.Generic.List[string]
 $l.Add('# Windows 11 System Audit');$l.Add('');$l.Add("- Generated: $($D.Metadata.GeneratedAt)");$l.Add("- Duration: $($D.Metadata.Duration)");$l.Add("- Host: $($D.Metadata.ComputerName)");$l.Add("- Full paths included: $($D.Metadata.IncludeFullPaths)");$l.Add('')
 $l.Add('> Read-only inventory. No files, applications, drivers or settings were modified.');$l.Add('');$l.Add('## Executive snapshot')
 $l.Add("- OS: $($D.Hardware.OS.Name), build $($D.Hardware.OS.Build)");$l.Add("- Model: $($D.Hardware.Manufacturer) $($D.Hardware.Model)");$l.Add("- CPU: $(($D.Hardware.CPU | ForEach-Object {$_.Name}) -join '; ')");$l.Add("- RAM: $($D.Hardware.RAM)");$l.Add("- Installed apps: $($D.InstalledApplications.Count)");$l.Add("- Drivers: $($D.Drivers.Drivers.Count)");$l.Add("- Files/folders scanned: $($D.FileSystem.FilesScanned)/$($D.FileSystem.FoldersScanned)");$l.Add('')
 $l.Add('## Storage');$l.Add('| Drive | Label | File system | Size | Free | Free % |');$l.Add('|---|---|---|---:|---:|---:|')
 foreach($v in $D.Storage.Volumes){$l.Add("| $($v.Drive) | $($v.Label) | $($v.FileSystem) | $($v.Size) | $($v.Free) | $($v.FreePercent) |")}
 $l.Add('');$l.Add('## Installed applications');$l.Add('| Application | Version | Publisher | Scope |');$l.Add('|---|---|---|---|')
 foreach($a in $D.InstalledApplications){$l.Add("| $($a.Name) | $($a.Version) | $($a.Publisher) | $($a.Scope) |")}
 $l.Add('');$l.Add('## Large files (500 MB+)');$l.Add('| Size | Modified | Path |');$l.Add('|---:|---|---|')
 foreach($f in $D.FileSystem.LargeFiles){$l.Add("| $($f.Size) | $($f.Modified) | $($f.Path) |")}
 $l.Add('');$l.Add('## Temporary/cache locations');$l.Add('| Path | Files | Size | Old files |');$l.Add('|---|---:|---:|---:|')
 foreach($t in $D.TempAndCaches){$l.Add("| $($t.Path) | $($t.Files) | $($t.Size) | $($t.OldFiles) |")}
 $l.Add('');$l.Add('## Device problems');foreach($d in $D.Drivers.NonOKDevices){$l.Add("- $($d.Name): $($d.Status), problem $($d.Problem)")}
 $l.Add('');$l.Add('## Complete Windows services inventory')
 $l.Add("Total services: $($D.Services.Count). Includes running, stopped, automatic, manual and disabled services.")
 $l.Add('> Advisory classifications only. Do not disable services based solely on this report. Verify purpose, dependencies, vendor documentation and whether you use the related feature.')
 $l.Add('| Service | Display name | State | Startup type | Classification | Executable path |')
 $l.Add('|---|---|---|---|---|---|')
 foreach($svc in $D.Services){
   $sn=([string]$svc.Name).Replace('|','\|');$dn=([string]$svc.DisplayName).Replace('|','\|')
   $path=([string]$svc.Path).Replace('|','\|');$cl=([string]$svc.Classification).Replace('|','\|')
   $l.Add("| $sn | $dn | $($svc.State) | $($svc.StartMode) | $cl | $path |")
 }
 $l.Add('');$l.Add('### Service review notes')
 foreach($svc in $D.Services){if($svc.Classification -ne 'Critical / commonly required'){$line = '- **{0} [{1}]** - {2}. {3}' -f $svc.DisplayName, $svc.Name, $svc.Classification, $svc.ReviewReason; [void]$l.Add($line)}}
 $l.Add('');$l.Add('## Startup entries');foreach($s in $D.Startup){$l.Add("- $($s.Name): $($s.Command)")}
 $l.Add('');$l.Add('## Developer tools');foreach($t in $D.DeveloperTools.Commands){$line = '- {0}: {1} - {2}' -f $t.Name, $t.Version, $t.Path; [void]$l.Add($line)}
 $l.Add('');$l.Add('## Recent system errors');foreach($e in $D.WindowsHealth.RecentSystemErrors){$l.Add("- $($e.Time) | $($e.Provider) | $($e.ID) | $($e.Message)")}
 $l.Add('');$l.Add('## Warnings and limitations');foreach($w in $D.Metadata.Warnings){$l.Add("- $w")};foreach($n in $D.FileSystem.Notes){$l.Add("- $n")}
 $l.Add('');$l.Add('## Privacy');$l.Add('Review before uploading. The report includes installed software, hardware details, file/folder names, versions, event messages and possibly personal paths. It does not intentionally collect file contents, passwords, cookies, tokens or product keys.')
 return ($l -join [Environment]::NewLine)
}

Write-Host '';Write-Host '============================================' -ForegroundColor DarkCyan
Write-Host '       WINDOWS 11 SYSTEM AUDITOR v1.0.3' -ForegroundColor Cyan
Write-Host '============================================' -ForegroundColor DarkCyan
Write-Host 'READ ONLY: no deletion, repair, uninstall or settings changes.' -ForegroundColor Green
Write-Host 'File scanning reads metadata only; it never opens file contents.' -ForegroundColor Gray
New-Item -ItemType Directory -Path $OutputDirectory -Force -ErrorAction Stop | Out-Null
$stamp=Get-Date -Format 'yyyyMMdd-HHmmss';$jsonPath=Join-Path $OutputDirectory "Windows-System-Audit-$stamp.json";$mdPath=Join-Path $OutputDirectory "Windows-System-Audit-$stamp.md"
Write-Host '[1/10] Hardware...' -ForegroundColor Yellow;$hardware=Get-Hardware
Write-Host '[2/10] Storage...' -ForegroundColor Yellow;$storage=Get-Storage
Write-Host '[3/10] Installed apps...' -ForegroundColor Yellow;$apps=@(Get-Apps)
Write-Host '[4/10] Drivers/devices...' -ForegroundColor Yellow;$drivers=Get-Drivers
Write-Host '[5/10] Startup...' -ForegroundColor Yellow;$startup=@(Get-Startup)
Write-Host '[6/10] Services...' -ForegroundColor Yellow;$services=@(Get-Services)
Write-Host '[7/10] Scheduled tasks...' -ForegroundColor Yellow;$tasks=@(Get-Tasks)
Write-Host '[8/10] Temp/cache folders...' -ForegroundColor Yellow;$temp=@(Get-TempCaches)
Write-Host '[9/10] Developer tools/filesystem metadata...' -ForegroundColor Yellow;$dev=Get-DevTools;$fs=Get-FileMetadata
Write-Host '[10/10] Updates and recent errors...' -ForegroundColor Yellow;$health=Get-WindowsEvents
$end=Get-Date
$data=[pscustomobject]@{
 Metadata=[pscustomobject]@{Product='Windows 11 System Auditor';Version='1.0.3';GeneratedAt=$script:Started.ToString('o');CompletedAt=$end.ToString('o');Duration=($end-$script:Started).ToString();ComputerName=if($IncludeFullPaths){$env:COMPUTERNAME}else{'%COMPUTERNAME%'};UserName=if($IncludeFullPaths){$env:USERNAME}else{'%USERNAME%'};IncludeFullPaths=[bool]$IncludeFullPaths;IsAdministrator=([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator);AccessDeniedCount=$script:AccessDenied;Warnings=@($script:Warnings);Scope='Read-only inventory; no system modifications'}
 Hardware=$hardware;Storage=$storage;InstalledApplications=$apps;Drivers=$drivers;Startup=$startup;Services=$services;ScheduledTasks=$tasks;TempAndCaches=$temp;DeveloperTools=$dev;FileSystem=$fs;WindowsHealth=$health
}
$data | ConvertTo-Json -Depth 10 | Set-Content -LiteralPath $jsonPath -Encoding UTF8
(New-Markdown $data) | Set-Content -LiteralPath $mdPath -Encoding UTF8
Write-Host '';Write-Host '============== AUDIT COMPLETED ==============' -ForegroundColor Green
Write-Host "Installed apps : $($apps.Count)";Write-Host "Drivers        : $($drivers.Drivers.Count)";Write-Host "Services       : $($services.Count)";Write-Host "Tasks          : $($tasks.Count)";Write-Host "Files scanned  : $($fs.FilesScanned)";Write-Host "Folders scanned: $($fs.FoldersScanned)"
Write-Host "JSON report    : $jsonPath" -ForegroundColor Cyan;Write-Host "Markdown report: $mdPath" -ForegroundColor Cyan
Write-Host 'Review personal information before uploading. No system changes were made.' -ForegroundColor Yellow

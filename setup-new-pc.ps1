<#
.SYNOPSIS
    One-click setup for a new Windows PC:
    1) Install AutoHotkey v2 (via winget if missing)
    2) Deploy rAlt.ahk (from local sibling or GitHub main)
    3) Register & start Scheduled Task ("rAlt - 管理员登录启动") with Highest (Admin) privileges
    4) Write kernel-level Registry Scancode Map: CapsLock (0x003A) -> Left Ctrl (0x001D)

.EXAMPLE
    # Run directly on a brand new PC:
    irm https://raw.githubusercontent.com/haozx1997/ahk/main/setup-new-pc.ps1 | iex

.EXAMPLE
    # Uninstall & restore default CapsLock:
    .\setup-new-pc.ps1 -Uninstall
#>
param(
    [string]$InstallDir = (Join-Path $env:USERPROFILE "Documents\ahk"),
    [switch]$Uninstall
)

$ErrorActionPreference = "Stop"

$RepoRawBase = "https://raw.githubusercontent.com/haozx1997/ahk/main"
# Task name: "rAlt - 管理员登录启动" (Unicode-escaped to stay 100% safe in PowerShell 5.1 without UTF-8 BOM)
$TaskName = "rAlt - " + ([char]0x7BA1) + ([char]0x7406) + ([char]0x5458) + ([char]0x767B) + ([char]0x5F55) + ([char]0x542F) + ([char]0x52A8)
$RegPath = "HKLM:\SYSTEM\CurrentControlSet\Control\Keyboard Layout"
$RegValueName = "Scancode Map"

function Test-IsAdmin {
    $identity = [Security.Principal.WindowsIdentity]::GetCurrent()
    $principal = New-Object Security.Principal.WindowsPrincipal($identity)
    return $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
}

# Auto-elevate with UAC (works for both local file execution and "irm ... | iex")
if (-not (Test-IsAdmin)) {
    Write-Host "Requesting Administrator privileges (UAC)..." -ForegroundColor Yellow
    $scriptPath = $PSCommandPath
    if ([string]::IsNullOrWhiteSpace($scriptPath) -or -not (Test-Path $scriptPath)) {
        $scriptPath = Join-Path $env:TEMP "setup-new-pc.ps1"
        Invoke-WebRequest -Uri "$RepoRawBase/setup-new-pc.ps1" -OutFile $scriptPath -UseBasicParsing
    }

    $argList = @("-NoProfile", "-ExecutionPolicy", "Bypass", "-NoExit", "-File", "`"$scriptPath`"", "-InstallDir", "`"$InstallDir`"")
    if ($Uninstall) {
        $argList += "-Uninstall"
    }
    Start-Process -FilePath "powershell.exe" -Verb RunAs -ArgumentList ($argList -join " ")
    exit 0
}

function Find-AutoHotkeyV2 {
    $candidates = @(
        (Join-Path $env:LOCALAPPDATA "Programs\AutoHotkey\v2\AutoHotkey64.exe"),
        "C:\Program Files\AutoHotkey\v2\AutoHotkey64.exe",
        "C:\Program Files\AutoHotkey\AutoHotkey64.exe"
    )
    foreach ($p in $candidates) {
        if (Test-Path $p) { return $p }
    }
    $cmd = Get-Command "AutoHotkey64.exe" -ErrorAction SilentlyContinue
    if ($cmd) { return $cmd.Source }
    return $null
}

function Stop-RunningRAlt {
    Get-CimInstance Win32_Process -ErrorAction SilentlyContinue |
        Where-Object {
            $_.Name -eq "rAlt.exe" -or
            ($_.Name -match "AutoHotkey" -and $_.CommandLine -match "rAlt\.ahk")
        } |
        ForEach-Object {
            Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue
        }
}

# Uninstall / Restore mode
if ($Uninstall) {
    Write-Host "=== Restoring default settings ===" -ForegroundColor Cyan

    Write-Host "[1/3] Stopping running rAlt processes..."
    Stop-RunningRAlt

    Write-Host "[2/3] Removing Scheduled Task ($TaskName)..."
    $task = Get-ScheduledTask -TaskName $TaskName -ErrorAction SilentlyContinue
    if ($task) {
        Unregister-ScheduledTask -TaskName $TaskName -Confirm:$false
        Write-Host "    Scheduled task removed." -ForegroundColor Green
    } else {
        Write-Host "    Scheduled task not found, skipped." -ForegroundColor DarkGray
    }

    Write-Host "[3/3] Removing Registry Scancode Map (restore default CapsLock)..."
    $prop = Get-ItemProperty -Path $RegPath -Name $RegValueName -ErrorAction SilentlyContinue
    if ($prop) {
        Remove-ItemProperty -Path $RegPath -Name $RegValueName -Force
        Write-Host "    Scancode Map removed. Please sign out or restart Windows to restore default CapsLock." -ForegroundColor Green
    } else {
        Write-Host "    Registry is already default, skipped." -ForegroundColor DarkGray
    }

    Write-Host "`nRestore complete!" -ForegroundColor Green
    exit 0
}

Write-Host "=== Setting up new PC (CapsLock -> LCtrl + rAlt Admin Auto-Start) ===" -ForegroundColor Cyan

# Step 1: Check or install AutoHotkey v2
Write-Host "[1/5] Checking AutoHotkey v2..." -ForegroundColor Cyan
$ahkExe = Find-AutoHotkeyV2
if (-not $ahkExe) {
    Write-Host "    AutoHotkey v2 not found. Installing via winget..." -ForegroundColor Yellow
    $winget = Get-Command winget -ErrorAction SilentlyContinue
    if (-not $winget) {
        throw "winget not found. Please install AutoHotkey v2 from https://www.autohotkey.com/ and re-run this script."
    }
    & winget install --id AutoHotkey.AutoHotkey --exact --source winget --silent --accept-source-agreements --accept-package-agreements
    Start-Sleep -Seconds 2
    $ahkExe = Find-AutoHotkeyV2
    if (-not $ahkExe) {
        throw "AutoHotkey64.exe not found after installation. Please check your AutoHotkey v2 install path."
    }
}
Write-Host "    Using AutoHotkey: $ahkExe" -ForegroundColor Green

# Step 2: Deploy rAlt.ahk
Write-Host "[2/5] Deploying rAlt.ahk to $InstallDir ..." -ForegroundColor Cyan
if (-not (Test-Path $InstallDir)) {
    New-Item -ItemType Directory -Path $InstallDir -Force | Out-Null
}
$targetAhk = Join-Path $InstallDir "rAlt.ahk"

$localSibling = $null
if (-not [string]::IsNullOrWhiteSpace($PSCommandPath)) {
    $candidate = Join-Path (Split-Path -Parent $PSCommandPath) "rAlt.ahk"
    if ((Test-Path $candidate) -and ($candidate -ne $targetAhk)) {
        $localSibling = $candidate
    }
}

Stop-RunningRAlt
Start-Sleep -Milliseconds 300

if ($localSibling) {
    Copy-Item -Path $localSibling -Destination $targetAhk -Force
    Write-Host "    Copied from local repo: $localSibling -> $targetAhk" -ForegroundColor Green
} else {
    Write-Host "    Downloading latest rAlt.ahk from GitHub..." -ForegroundColor Yellow
    Invoke-WebRequest -Uri "$RepoRawBase/rAlt.ahk" -OutFile $targetAhk -UseBasicParsing
    Write-Host "    Downloaded to: $targetAhk" -ForegroundColor Green
}

# Step 3: Register Scheduled Task (Admin Logon Auto-Start)
Write-Host "[3/5] Configuring Scheduled Task ($TaskName)..." -ForegroundColor Cyan
$action = New-ScheduledTaskAction -Execute $ahkExe -Argument "`"$targetAhk`"" -WorkingDirectory $InstallDir
$trigger = New-ScheduledTaskTrigger -AtLogOn -User $env:USERNAME
$principal = New-ScheduledTaskPrincipal -UserId $env:USERNAME -LogonType Interactive -RunLevel Highest
$settings = New-ScheduledTaskSettingsSet `
    -AllowStartIfOnBatteries `
    -DontStopIfGoingOnBatteries `
    -ExecutionTimeLimit ([TimeSpan]::Zero) `
    -MultipleInstances IgnoreNew

Register-ScheduledTask `
    -TaskName $TaskName `
    -Action $action `
    -Trigger $trigger `
    -Principal $principal `
    -Settings $settings `
    -Force | Out-Null

Write-Host "    Scheduled task registered (Admin Highest privilege, battery-safe)." -ForegroundColor Green

# Step 4: Start rAlt.ahk immediately
Write-Host "[4/5] Starting rAlt.ahk now..." -ForegroundColor Cyan
Start-ScheduledTask -TaskName $TaskName
Write-Host "    Started." -ForegroundColor Green

# Step 5: Write kernel-level Registry Scancode Map: CapsLock (0x003A) -> Left Ctrl (0x001D)
Write-Host "[5/5] Writing Registry Scancode Map (CapsLock -> Left Ctrl)..." -ForegroundColor Cyan
[byte[]]$scancodeMap = @(
    0x00, 0x00, 0x00, 0x00, # Header: Version (0)
    0x00, 0x00, 0x00, 0x00, # Header: Flags (0)
    0x02, 0x00, 0x00, 0x00, # Entry count: 1 mapping + 1 null terminator = 2
    0x1D, 0x00, 0x3A, 0x00, # Left Ctrl (0x001D) <- CapsLock (0x003A)
    0x00, 0x00, 0x00, 0x00  # Null terminator
)
New-ItemProperty -Path $RegPath -Name $RegValueName -PropertyType Binary -Value $scancodeMap -Force | Out-Null
Write-Host "    Scancode Map written successfully." -ForegroundColor Green

Write-Host ""
Write-Host "============================================================" -ForegroundColor Green
Write-Host "All done!" -ForegroundColor Green
Write-Host "1. rAlt.ahk deployed to: $targetAhk"
Write-Host "2. Scheduled Task registered & started: $TaskName"
Write-Host "3. CapsLock -> Left Ctrl written to Registry."
Write-Host "   >>> Please SIGN OUT or RESTART Windows for CapsLock remap to take effect! <<<" -ForegroundColor Yellow
Write-Host "4. To undo everything later, run: .\setup-new-pc.ps1 -Uninstall"
Write-Host "============================================================" -ForegroundColor Green

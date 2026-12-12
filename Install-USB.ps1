[CmdletBinding(DefaultParameterSetName='Install', SupportsShouldProcess)]
param(
    [Parameter(ParameterSetName='Install')]
    [switch]$SetHome,

    [Parameter(Mandatory, ParameterSetName='Verify')]
    [switch]$VerifyOnly
)

$ErrorActionPreference = 'Stop'
$apkFolder = Join-Path $PSScriptRoot 'apks'
$tvBox = 'io.github.co1dn1ght.cleantv.tvbox'
$manifest = Get-Content -LiteralPath (Join-Path $apkFolder 'sha256.json') -Raw | ConvertFrom-Json

function Get-ApkHash {
    param([string]$Path)
    # InputStream avoids the path lookup skipped by Windows PowerShell 5.1 under -WhatIf.
    $stream = [IO.File]::OpenRead($Path)
    try {
        (Get-FileHash -InputStream $stream -Algorithm SHA256).Hash
    } finally {
        $stream.Dispose()
    }
}

foreach ($name in 'TVBox.apk', 'CleanYourTV.apk', 'tvOS-Launcher.apk') {
    $path = Join-Path $apkFolder $name
    if ((Get-ApkHash -Path $path) -ne $manifest.$name) {
        throw "APK failed SHA-256 verification: $name"
    }
    Write-Host "Verified $name"
}
if ($VerifyOnly) { return }

. (Join-Path $PSScriptRoot 'Usb-Adb.ps1')
Connect-CleanTvUsb

$sdk = 0
$sdkText = (Invoke-CleanTvAdb -Arguments @('shell', 'getprop', 'ro.build.version.sdk') | Out-String).Trim()
if (-not [int]::TryParse($sdkText, [ref]$sdk) -or $sdk -lt 26) {
    throw "Android 8.0 (API 26) or newer is required. Device API: $sdkText"
}
$abis = (Invoke-CleanTvAdb -Arguments @('shell', 'getprop', 'ro.product.cpu.abilist') | Out-String).Trim()
if (-not $abis) {
    $abis = (Invoke-CleanTvAdb -Arguments @('shell', 'getprop', 'ro.product.cpu.abi') | Out-String).Trim()
}
if ($abis -notmatch '(?:^|,)(?:arm64-v8a|armeabi-v7a)(?:,|$)') {
    throw "The TVBox APK requires an ARM Android ABI. Device ABIs: $abis"
}
if (-not $PSCmdlet.ShouldProcess("$cleanTvSerial (API $sdk, $abis)", 'Install TVBox and CleanYourTV over USB')) { return }

$originalHome = Get-CleanTvHome
if ($originalHome -and $originalHome -notlike 'com.gathin.tvhome/*' -and
        -not (Test-Path -LiteralPath $cleanTvBackupPath -PathType Leaf)) {
    $backupDir = Split-Path -Parent $cleanTvBackupPath
    New-Item -ItemType Directory -Path $backupDir -Force | Out-Null
    $pending = Join-Path $backupDir ([guid]::NewGuid().ToString() + '.tmp')
    try {
        @{ homeActivity = $originalHome } | ConvertTo-Json | Set-Content -LiteralPath $pending -Encoding ascii
        try { [IO.File]::Move($pending, $cleanTvBackupPath) }
        catch [IO.IOException] {
            if (-not (Test-Path -LiteralPath $cleanTvBackupPath -PathType Leaf)) { throw }
        }
    } finally {
        if (Test-Path -LiteralPath $pending) { Remove-Item -LiteralPath $pending }
    }
}
if ($SetHome -and -not (Test-Path -LiteralPath $cleanTvBackupPath -PathType Leaf)) {
    Write-Warning 'The original Home could not be recorded. Skipping automatic Home selection.'
    $SetHome = $false
}

foreach ($name in 'TVBox.apk', 'CleanYourTV.apk') {
    $result = @(Invoke-CleanTvAdb -Arguments @('install', '-r', (Join-Path $apkFolder $name)))
    if ($result -notcontains 'Success') { throw "Install did not report success: $name ($result)" }
    Write-Host "Installed $name"
}

$playerQuery = @('shell', 'cmd', 'package', 'resolve-activity', '--brief', '-a',
    'android.intent.action.MAIN')
$player = @(foreach ($category in 'android.intent.category.LEANBACK_LAUNCHER', 'android.intent.category.LAUNCHER') {
    Invoke-CleanTvAdb -Arguments ($playerQuery + @('-c', $category, $tvBox))
})
if (-not ($player -match "^$([regex]::Escape($tvBox))/")) {
    throw 'TVBox installed, but Android did not report a launchable TVBox activity.'
}
$started = @(Invoke-CleanTvAdb -Arguments @('shell', 'am', 'start', '-W', '-n', $cleanTvLauncherActivity))
if ($started -notcontains 'Status: ok') { throw "CleanYourTV did not start: $started" }
if ($SetHome) {
    try {
        Set-CleanTvHome -Activity $cleanTvLauncherActivity
    } catch {
        Write-Warning "Home selection failed. Choose CleanYourTV in the Android Home app settings. $($_.Exception.Message)"
    }
}
Write-Host 'CleanYourTV has opened. Open TVBox CleanTV > Live to use the bundled playlist configuration.'

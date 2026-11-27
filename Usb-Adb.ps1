$cleanTvLauncherActivity = 'com.gathin.tvhome/.MainActivity'
$cleanTvHomeIntent = @('-a', 'android.intent.action.MAIN', '-c', 'android.intent.category.HOME')
$cleanTvComponentPattern = '^[A-Za-z0-9_]+(?:\.[A-Za-z0-9_]+)+/[A-Za-z0-9_.]+$'

function Connect-CleanTvUsb {
    $bundledAdb = Join-Path $PSScriptRoot 'platform-tools\adb.exe'
    $sdkAdb = Join-Path $env:LOCALAPPDATA 'Android\Sdk\platform-tools\adb.exe'
    if (Test-Path -LiteralPath $bundledAdb -PathType Leaf) {
        $script:cleanTvAdb = $bundledAdb
    } elseif (Test-Path -LiteralPath $sdkAdb -PathType Leaf) {
        $script:cleanTvAdb = $sdkAdb
    } else {
        $command = Get-Command adb.exe -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
        if (-not $command) { throw 'Install Android SDK Platform-Tools. See README.md.' }
        $script:cleanTvAdb = $command.Source
    }

    $state = @(& $script:cleanTvAdb -d get-state)
    if ($LASTEXITCODE -ne 0 -or $state -notcontains 'device') {
        & $script:cleanTvAdb devices -l | Write-Host
        throw 'Connect exactly one USB debugging device and accept its USB authorization prompt.'
    }
    $script:cleanTvSerial = (& $script:cleanTvAdb -d get-serialno | Out-String).Trim()
    if ($LASTEXITCODE -ne 0 -or -not $script:cleanTvSerial) { throw 'Could not identify the USB device.' }

    $sha = [Security.Cryptography.SHA256]::Create()
    try {
        $id = [BitConverter]::ToString($sha.ComputeHash([Text.Encoding]::UTF8.GetBytes($script:cleanTvSerial))).Replace('-', '')
    } finally { $sha.Dispose() }
    $script:cleanTvBackupPath = Join-Path $PSScriptRoot ".device-backups\$id.json"
}

function Invoke-CleanTvAdb {
    param([Parameter(Mandatory)][string[]]$Arguments)
    $output = @(& $script:cleanTvAdb -s $script:cleanTvSerial @Arguments)
    if ($LASTEXITCODE -ne 0) {
        throw ("ADB command failed ({0}): {1}" -f ($Arguments -join ' '), ($output -join ' '))
    }
    $output
}

function ConvertTo-CleanTvComponent {
    param([string]$Activity)
    if ($Activity -match $cleanTvComponentPattern) {
        $package, $class = $Activity -split '/', 2
        if ($class.StartsWith('.')) { $class = "$package$class" }
        "$package/$class"
    }
}

function Get-CleanTvHome {
    $argsForHome = @('shell', 'cmd', 'package', 'resolve-activity', '--brief', '--user', '0') + $cleanTvHomeIntent
    Invoke-CleanTvAdb -Arguments $argsForHome | Where-Object { $_ -match $cleanTvComponentPattern } |
        Select-Object -Last 1
}

function Set-CleanTvHome {
    param([Parameter(Mandatory)][string]$Activity)
    Invoke-CleanTvAdb -Arguments @('shell', 'cmd', 'package', 'set-home-activity', '--user', '0', $Activity) | Write-Host
    $actual = Get-CleanTvHome
    if ((ConvertTo-CleanTvComponent $actual) -cne (ConvertTo-CleanTvComponent $Activity)) {
        throw "Android did not confirm $Activity as Home. Open the device's Default apps > Home app settings."
    }
}

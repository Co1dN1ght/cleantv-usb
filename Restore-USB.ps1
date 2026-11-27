[CmdletBinding(SupportsShouldProcess)]
param(
    [ValidatePattern('^[A-Za-z0-9_]+(?:\.[A-Za-z0-9_]+)+/[A-Za-z0-9_.]+$')]
    [string]$HomeActivity,

    [switch]$ListHome
)

$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'Usb-Adb.ps1')
Connect-CleanTvUsb

$argsForHomes = @('shell', 'cmd', 'package', 'query-activities', '--components', '--user', '0') + $cleanTvHomeIntent
$candidates = @(Invoke-CleanTvAdb -Arguments $argsForHomes | Where-Object { $_ -match $cleanTvComponentPattern })
if ($ListHome) {
    $candidates
    return
}
if (-not $HomeActivity -and (Test-Path -LiteralPath $cleanTvBackupPath -PathType Leaf)) {
    $backup = Get-Content -LiteralPath $cleanTvBackupPath -Raw | ConvertFrom-Json
    $HomeActivity = [string]$backup.homeActivity
}
if (-not $HomeActivity) {
    throw 'There is no Home backup for this device. Run with -ListHome and pass the original component with -HomeActivity, or select it in Android settings.'
}
$canonicalHome = ConvertTo-CleanTvComponent $HomeActivity
$canonicalCandidates = @($candidates | ForEach-Object { ConvertTo-CleanTvComponent $_ })
if (-not $canonicalHome -or $canonicalHome -cnotin $canonicalCandidates -or $HomeActivity -like 'com.gathin.tvhome/*') {
    throw "The selected original Home is not an available launcher: $HomeActivity. Run with -ListHome."
}
if ($PSCmdlet.ShouldProcess($cleanTvSerial, "Restore Home to $HomeActivity")) {
    Set-CleanTvHome -Activity $HomeActivity
    Write-Host "Restored Home: $HomeActivity"
}

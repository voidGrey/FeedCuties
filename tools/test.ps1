param([string]$Godot = 'godot', [switch]$Import)

$ErrorActionPreference = 'Stop'
Push-Location "$PSScriptRoot/.."
$savedAppData = $env:APPDATA
$savedLocalData = $env:LOCALAPPDATA
try {
    if ($IsWindows -or $env:OS -eq 'Windows_NT') {
        $env:APPDATA = (New-Item -Force -ItemType Directory '.godot/test-data').FullName
        $env:LOCALAPPDATA = $env:APPDATA
    }
    if ($Import -or !(Test-Path '.godot/global_script_class_cache.cfg')) {
        & $Godot --headless --path . --recovery-mode --import | Out-Host
        if ($LASTEXITCODE) { exit $LASTEXITCODE }
    }
    & $Godot --headless --path . -s res://addons/gut/gut_cmdln.gd -gdir=res://tests -ginclude_subdirs -gexit | Out-Host
    exit $LASTEXITCODE
} finally {
    $env:APPDATA = $savedAppData
    $env:LOCALAPPDATA = $savedLocalData
    Pop-Location
}

param(
    [string]$Godot = 'godot',
    [switch]$Import,
    [string]$TestFile,
    [switch]$Detailed
)

$ErrorActionPreference = 'Stop'
Push-Location "$PSScriptRoot/.."
$savedAppData = $env:APPDATA
$savedLocalData = $env:LOCALAPPDATA
try {
    $selection = @('-gdir=res://tests', '-ginclude_subdirs')
    if ($TestFile) {
        $file = Get-Item -LiteralPath $TestFile
        $path = [IO.Path]::GetRelativePath($PWD.Path, $file.FullName).Replace('\', '/')
        if ($file.PSIsContainer -or $path -cnotmatch '^tests/([^/,]+/)*test_[^/,]+\.gd$') {
            throw 'tests/ altında bir test_*.gd dosyası seçin.'
        }
        $selection = @("-gtest=res://$path")
    }
    if ($IsWindows -or $env:OS -eq 'Windows_NT') {
        $env:APPDATA = (New-Item -Force -ItemType Directory '.godot/test-data').FullName
        $env:LOCALAPPDATA = $env:APPDATA
    }
    if ($Import -or !(Test-Path '.godot/global_script_class_cache.cfg')) {
        $importLog = & $Godot --headless --path . --recovery-mode --import 2>&1 | Out-String -Stream
        $importLog | Where-Object { $Detailed -or $LASTEXITCODE -ne 0 -or $_ -match 'warning|error|fail' } | Out-Host
        if ($LASTEXITCODE) { exit $LASTEXITCODE }
        if ($importLog -match 'SCRIPT ERROR:') { exit 1 }
    }
    # Windows'ta grafik uygulamasının kapanmasını beklemek için çıktıyı boru hattından oku.
    $output = & $Godot --headless --path . -s res://addons/gut/gut_cmdln.gd @selection -gexit 2>&1 | Out-String -Stream
    $code = $LASTEXITCODE
    if ($code -eq 0 -and (-not ($output -match 'Passing Tests\s+[1-9]') -or ($output -match 'SCRIPT ERROR:'))) {
        $code = 1
    }
    if ($Detailed -or $code -ne 0) {
        $output | Out-Host
    } else {
        $output | Where-Object { $_ -match 'Godot Engine|GUT version|warning|error|fail|pending|orphan|^\s*(Scripts|Tests|Passing Tests|Asserts|Time)\s|All tests passed' } | Out-Host
    }
    exit $code
} finally {
    $env:APPDATA = $savedAppData
    $env:LOCALAPPDATA = $savedLocalData
    Pop-Location
}

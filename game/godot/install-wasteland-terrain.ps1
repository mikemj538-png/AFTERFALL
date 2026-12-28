# Local, non-AI TIFF conversion. Does not alter the source files.
param(
    [string]$Source = 'D:\terrrain',
    [ValidateSet(2048,4096)][int]$ColorSize = 4096,
    [ValidateSet(12,18,24,30)][int]$HeightRange = 24
)
$ErrorActionPreference = 'Stop'
if (!(Test-Path -LiteralPath $Source -PathType Container)) { throw "Terrain folder not found: $Source" }
$output = Join-Path $PSScriptRoot 'public/assets/textures/wasteland'
if (Test-Path -LiteralPath $output) { throw "Already installed: $output. Back up that folder before reinstalling." }
if (Get-Command py -ErrorAction SilentlyContinue) { $python = 'py'; $pythonArgs = @('-3') }
elseif (Get-Command python -ErrorAction SilentlyContinue) { $python = 'python'; $pythonArgs = @() }
else { throw 'Python 3.10+ is required. Install Python from python.org, then rerun.' }
$venv = Join-Path $PSScriptRoot '.terrain-venv'
& $python @pythonArgs -m venv $venv
if ($LASTEXITCODE -ne 0) { throw 'Could not create Python environment.' }
$exe = Join-Path $venv 'Scripts/python.exe'
& $exe -m pip install --disable-pip-version-check numpy Pillow tifffile imagecodecs
if ($LASTEXITCODE -ne 0) { throw 'Could not install TIFF conversion dependencies.' }
& $exe (Join-Path $PSScriptRoot 'tools/convert_wasteland.py') --source $Source --output $output --color-size $ColorSize --height-range $HeightRange
if ($LASTEXITCODE -ne 0) { throw 'Conversion failed. Original files are unchanged.' }
Write-Host 'Terrain installed. Reopen Godot, wait for imports, then press F5.'

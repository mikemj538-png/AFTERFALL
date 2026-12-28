# Run from any directory; no admin rights are required.
param([switch]$TerrainOnly)
$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'
$root = Join-Path $PSScriptRoot 'public/assets'
$manifest = Get-Content (Join-Path $root 'starter_downloads.json') -Raw | ConvertFrom-Json
$errors = @()
foreach ($property in $manifest.files.PSObject.Properties) {
    $entry = $property.Value
    if ($TerrainOnly -and $entry.tier -ne 'terrain') { continue }
    $dest = Join-Path $root $property.Name
    if (Test-Path $dest) {
        if ((Get-FileHash $dest -Algorithm MD5).Hash -ieq $entry.md5) { continue }
        Write-Warning "Preserving changed local file: $dest (check its source manually)."
        $errors += $property.Name
        continue
    }
    if ($entry.url -notmatch '^https://dl\.polyhaven\.org/') { throw "Unexpected asset host" }
    New-Item -ItemType Directory -Path (Split-Path $dest) -Force | Out-Null
    $temp = "$dest.download"
    try {
        Write-Host "Downloading $($property.Name)"
        Invoke-WebRequest -Uri $entry.url -OutFile $temp -UseBasicParsing
        if ((Get-FileHash $temp -Algorithm MD5).Hash -ine $entry.md5) { throw "Checksum mismatch" }
        Move-Item -LiteralPath $temp -Destination $dest
    } catch {
        Remove-Item -LiteralPath $temp -Force -ErrorAction SilentlyContinue
        Write-Warning "Could not install $($property.Name): $_"
        $errors += $property.Name
    }
}
if ($errors.Count -gt 0) { throw "$($errors.Count) file(s) incomplete. Re-run after fixing the reported issues." }
Write-Host 'CC0 asset pack installed. Open Godot and wait for import. Manual model slots remain in ASSET_PIPELINE.md.'

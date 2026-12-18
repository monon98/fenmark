param(
  [string]$SourceDir,
  [string]$DestinationDir
)

$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
if (-not $SourceDir) { $SourceDir = Join-Path $root 'build\screenshots' }
if (-not $DestinationDir) { $DestinationDir = Join-Path $root 'docs\screenshots' }

if (-not (Test-Path -LiteralPath $SourceDir)) {
  throw "Screenshot directory not found: $SourceDir. Run tool/screenshots/app_screenshot_test.dart first."
}
$images = @(Get-ChildItem -LiteralPath $SourceDir -Filter '*.png' -File)
if ($images.Count -eq 0) {
  throw "No PNG files found in: $SourceDir"
}

New-Item -ItemType Directory -Path $DestinationDir -Force | Out-Null
foreach ($image in $images) {
  Copy-Item -LiteralPath $image.FullName -Destination (Join-Path $DestinationDir $image.Name) -Force
}
Write-Host "Copied $($images.Count) screenshot(s) to $DestinationDir"

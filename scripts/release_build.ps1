<#
.SYNOPSIS
  FinPulse 正式版构建脚本：生成 AAB / 分 ABI APK，并收集产物到 dist/。

.DESCRIPTION
  - 读取 pubspec.yaml 的 version（x.y.z+build）。
  - 调用 flutter build appbundle / apk --release（默认开启混淆并输出符号表）。
  - 产物统一收集：dist/release_<version>_<yyyyMMdd_HHmmss>/
    · AAB（Play 上架）
    · 分 ABI APK（国内分发）
    · mapping.txt（R8 混淆映射）
    · symbols/（Flutter 混淆符号）
    · pubspec.yaml 快照
    · SHA256SUMS.txt
  - 末行打印产物清单与大小，直接用于发布。

.EXAMPLE
  powershell -ExecutionPolicy Bypass -File scripts/release_build.ps1 -Mode both
  powershell -ExecutionPolicy Bypass -File scripts/release_build.ps1 -Mode apk -Obfuscate $false

.NOTES
  正式签名需先准备 android/key.properties 与 keystore（见 scripts/gen_keystore.ps1）；
  未配置时 release 回退 debug 签名，只能用于本地验证，禁止对外分发。
#>
param(
    [ValidateSet('both', 'aab', 'apk')]
    [string]$Mode = 'both',
    [bool]$Obfuscate = $true,
    [string]$Flutter = 'flutter',
    [string]$OutRoot = 'dist'
)

$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
Push-Location $root
try {
    if (-not (Test-Path 'pubspec.yaml')) { throw '请在项目根目录（含 pubspec.yaml）执行' }

    $pubspec = Get-Content 'pubspec.yaml' -Raw
    if ($pubspec -notmatch '(?m)^version:\s*(\S+)') { throw 'pubspec.yaml 缺少 version' }
    $version = $Matches[1]
    $stamp = Get-Date -Format 'yyyyMMdd_HHmmss'
    $outDir = Join-Path $OutRoot ("release_{0}_{1}" -f ($version -replace '[+]', '_'), $stamp)
    New-Item -ItemType Directory -Force -Path $outDir | Out-Null

    $commonArgs = @()
    if ($Obfuscate) {
        $commonArgs += @('--obfuscate', '--split-debug-info=build/symbols')
    }

    $artifacts = @()
    if ($Mode -in @('both', 'aab')) {
        Write-Host "==> flutter build appbundle --release ($version)" -ForegroundColor Cyan
        & $Flutter build appbundle --release @commonArgs
        if ($LASTEXITCODE -ne 0) { throw "appbundle 构建失败（exit $LASTEXITCODE）" }
        $aab = 'build/app/outputs/bundle/release/app-release.aab'
        if (Test-Path $aab) {
            $dest = Join-Path $outDir ("FinPulse_{0}.aab" -f ($version -replace '[+]', '_'))
            Copy-Item $aab $dest
            $artifacts += $dest
        }
    }

    if ($Mode -in @('both', 'apk')) {
        Write-Host "==> flutter build apk --release --split-per-abi ($version)" -ForegroundColor Cyan
        & $Flutter build apk --release --split-per-abi @commonArgs
        if ($LASTEXITCODE -ne 0) { throw "apk 构建失败（exit $LASTEXITCODE）" }
        $apks = Get-ChildItem 'build/app/outputs/flutter-apk' -Filter 'app-*-release.apk' -ErrorAction SilentlyContinue
        if (-not $apks) { $apks = Get-ChildItem 'build/app/outputs/flutter-apk' -Filter 'app-release.apk' -ErrorAction SilentlyContinue }
        foreach ($apk in $apks) {
            $dest = Join-Path $outDir ("FinPulse_{0}_{1}" -f ($version -replace '[+]', '_'), $apk.Name)
            Copy-Item $apk.FullName $dest
            $artifacts += $dest
        }
    }

    foreach ($extra in @('build/app/outputs/mapping/release/mapping.txt', 'build/symbols', 'pubspec.yaml')) {
        if (Test-Path $extra) {
            Copy-Item $extra (Join-Path $outDir (Split-Path $extra -Leaf)) -Recurse -Force
        }
    }

    $sums = Join-Path $outDir 'SHA256SUMS.txt'
    Get-ChildItem $outDir -File | Sort-Object Name | ForEach-Object {
        $hash = (Get-FileHash $_.FullName -Algorithm SHA256).Hash
        '{0}  {1}' -f $hash, $_.Name
    } | Set-Content $sums -Encoding ascii

    Write-Host ''
    Write-Host "产物目录: $outDir" -ForegroundColor Green
    Get-ChildItem $outDir | Sort-Object Name | Format-Table Name, @{n = 'Size'; e = { '{0:N1} MB' -f ($_.Length / 1MB) } }, LastWriteTime
    Write-Host "校验: Get-FileHash $outDir\* -Algorithm SHA256（或查看 SHA256SUMS.txt）"
    Write-Host '清单: 安装 APK 后验证「关于」版本号；AAB 用 bundletool 校验；mapping/symbols 随版本归档。'
}
finally {
    Pop-Location
}

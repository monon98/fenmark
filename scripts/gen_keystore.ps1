<#
.SYNOPSIS
  生成 Android 正式版上传 keystore，并写入 android/key.properties（两者都不入库）。

.DESCRIPTION
  - 用 keytool 生成 PKCS12 格式上传密钥（默认 android/upload-keystore.jks）。
  - 写入 android/key.properties：storeFile/storePassword/keyAlias/keyPassword。
  - key.properties 与 *.jks 已在 .gitignore 中忽略；请把密码与 keystore 另行备份，
    一旦丢失无法覆盖升级已上架的应用。

.EXAMPLE
  powershell -ExecutionPolicy Bypass -File scripts/gen_keystore.ps1
  powershell -ExecutionPolicy Bypass -File scripts/gen_keystore.ps1 -Alias finpulse -Dname "CN=FinPulse,OU=Mobile,O=monon98,C=CN"
#>
param(
    [string]$Alias = 'finpulse',
    [string]$Dname = 'CN=FinPulse, OU=Mobile, O=monon98, L=Shanghai, ST=Shanghai, C=CN',
    [string]$KeystorePath = 'android/upload-keystore.jks',
    [string]$ValidityDays = '10000'
)

$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
Push-Location $root
try {
    if (Test-Path $KeystorePath) { throw "$KeystorePath 已存在，避免覆盖后再不可用；如确需重建请先手动移走" }

    $keytool = (Get-Command keytool -ErrorAction SilentlyContinue).Source
    if (-not $keytool) {
        $candidates = @(
            "$env:LOCALAPPDATA\Programs\Android Studio\jbr\bin\keytool.exe",
            "$env:ProgramFiles\Android\Android Studio\jbr\bin\keytool.exe",
            "$env:JAVA_HOME\bin\keytool.exe"
        )
        $keytool = $candidates | Where-Object { Test-Path $_ } | Select-Object -First 1
    }
    if (-not $keytool) { throw '未找到 keytool：请安装 Android Studio（自带 JBR）或 JDK，并确保 keytool 在 PATH' }

    $storePwd = Read-Host '请输入 keystore 密码（至少 6 位，务必另行保存）' -AsSecureString
    $keyPwd = Read-Host '请输入 key 密码（回车表示与 keystore 相同）' -AsSecureString
    $storePwdPlain = [Runtime.InteropServices.Marshal]::PtrToStringAuto(
        [Runtime.InteropServices.Marshal]::SecureStringToBSTR($storePwd))
    $keyPwdPlain = [Runtime.InteropServices.Marshal]::PtrToStringAuto(
        [Runtime.InteropServices.Marshal]::SecureStringToBSTR($keyPwd))
    if ([string]::IsNullOrEmpty($keyPwdPlain)) { $keyPwdPlain = $storePwdPlain }

    Write-Host "==> keytool 生成 $KeystorePath" -ForegroundColor Cyan
    & $keytool -genkeypair -v `
        -keystore $KeystorePath -storetype PKCS12 `
        -alias $Alias -keyalg RSA -keysize 2048 -validity $ValidityDays `
        -dname $Dname `
        -storepass $storePwdPlain -keypass $keyPwdPlain
    if ($LASTEXITCODE -ne 0) { throw 'keytool 生成失败' }

    $rel = $KeystorePath -replace '^android/', '..'
    $props = @(
        "storeFile=$($rel -replace '\\', '/')",
        "storePassword=$storePwdPlain",
        "keyAlias=$Alias",
        "keyPassword=$keyPwdPlain"
    ) -join "`n"
    Set-Content 'android/key.properties' $props -Encoding ascii

    Write-Host ''
    Write-Host '完成：android/key.properties 与 keystore 已生成（均已 gitignore）' -ForegroundColor Green
    Write-Host '下一步：powershell -ExecutionPolicy Bypass -File scripts/release_build.ps1 -Mode both'
    Write-Host '备份提醒：keystore + 密码丢失将无法给已安装用户升级。' -ForegroundColor Yellow
}
finally {
    Pop-Location
}

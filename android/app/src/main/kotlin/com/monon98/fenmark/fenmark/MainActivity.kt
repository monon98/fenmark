package com.monon98.fenmark.fenmark

import android.content.ActivityNotFoundException
import android.content.Intent
import android.content.pm.PackageInfo
import android.content.pm.PackageManager
import android.content.pm.Signature
import android.net.Uri
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.provider.Settings
import androidx.core.content.FileProvider
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.security.MessageDigest

/// 应用内更新通道：ABI / 未知来源权限 / APK 复核与系统安装器。
class MainActivity : FlutterActivity() {
    private val mainHandler = Handler(Looper.getMainLooper())

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "com.monon98.fenmark/updater",
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                "getSupportedAbis" -> result.success(Build.SUPPORTED_ABIS.toList())
                "getAppVersion" -> {
                    @Suppress("DEPRECATION")
                    val info = packageManager.getPackageInfo(packageName, 0)
                    val build = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
                        info.longVersionCode
                    } else {
                        @Suppress("DEPRECATION")
                        info.versionCode.toLong()
                    }
                    result.success(
                        mapOf(
                            "version" to (info.versionName ?: ""),
                            "build" to build.toString(),
                        ),
                    )
                }
                "canRequestPackageInstalls" -> result.success(canInstallPackages())
                "openInstallPermissionSettings" -> result.success(openInstallSettings())
                "verifyAndInstall" -> verifyAndInstall(
                    apkPath = call.argument("apkPath"),
                    expectedSha256 = call.argument("expectedSha256"),
                    expectedPackage = call.argument("expectedPackage"),
                    expectedVersion = call.argument("expectedVersion"),
                    result = result,
                )
                else -> result.notImplemented()
            }
        }
    }

    private fun canInstallPackages(): Boolean =
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            packageManager.canRequestPackageInstalls()
        } else {
            true
        }

    private fun openInstallSettings(): Boolean {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return true
        val intent = Intent(
            Settings.ACTION_MANAGE_UNKNOWN_APP_SOURCES,
            Uri.parse("package:$packageName"),
        )
        return try {
            startActivity(intent)
            true
        } catch (_: ActivityNotFoundException) {
            false
        }
    }

    private fun verifyAndInstall(
        apkPath: String?,
        expectedSha256: String?,
        expectedPackage: String?,
        expectedVersion: String?,
        result: MethodChannel.Result,
    ) {
        if (
            apkPath.isNullOrEmpty() ||
            expectedSha256.isNullOrEmpty() ||
            expectedPackage.isNullOrEmpty() ||
            expectedVersion.isNullOrEmpty()
        ) {
            result.error("INVALID_ARGUMENT", "missing installation arguments", null)
            return
        }
        Thread {
            try {
                val file = File(apkPath)
                val cacheRoot = cacheDir.canonicalPath + File.separator
                if (!file.exists() || !file.canonicalPath.startsWith(cacheRoot)) {
                    replyError(result, "PACKAGE_INVALID", "package is not in app cache")
                    return@Thread
                }
                if (!sha256Hex(file).equals(expectedSha256, ignoreCase = true)) {
                    replyError(result, "CHECKSUM_MISMATCH", "sha256 mismatch")
                    return@Thread
                }
                val flags = packageInfoFlags()
                @Suppress("DEPRECATION")
                val archive = packageManager.getPackageArchiveInfo(
                    file.canonicalPath,
                    flags,
                )
                if (archive == null) {
                    replyError(result, "PACKAGE_INVALID", "cannot read APK")
                    return@Thread
                }
                if (archive.packageName != packageName || archive.packageName != expectedPackage) {
                    replyError(result, "PACKAGE_MISMATCH", "package name mismatch")
                    return@Thread
                }
                if (archive.versionName != expectedVersion) {
                    replyError(result, "VERSION_MISMATCH", "version name mismatch")
                    return@Thread
                }
                @Suppress("DEPRECATION")
                val installed = packageManager.getPackageInfo(packageName, flags)
                val archiveSigners = signerDigests(archive)
                val installedSigners = signerDigests(installed)
                if (
                    archiveSigners.isEmpty() ||
                    installedSigners.isEmpty() ||
                    archiveSigners != installedSigners
                ) {
                    replyError(result, "SIGNATURE_MISMATCH", "signing certificate mismatch")
                    return@Thread
                }
                if (!canInstallPackages()) {
                    mainHandler.post { result.success(false) }
                    return@Thread
                }
                val uri = FileProvider.getUriForFile(
                    this,
                    "$packageName.fileprovider",
                    file,
                )
                val intent = Intent(Intent.ACTION_VIEW).apply {
                    setDataAndType(uri, "application/vnd.android.package-archive")
                    addFlags(
                        Intent.FLAG_GRANT_READ_URI_PERMISSION or
                            Intent.FLAG_ACTIVITY_NEW_TASK,
                    )
                }
                mainHandler.post {
                    try {
                        startActivity(intent)
                        result.success(true)
                    } catch (error: Exception) {
                        result.error(
                            "INSTALL_FAILED",
                            error.message ?: "cannot open installer",
                            null,
                        )
                    }
                }
            } catch (error: Exception) {
                replyError(
                    result,
                    "INSTALL_FAILED",
                    error.message ?: error.toString(),
                )
            }
        }.start()
    }

    private fun packageInfoFlags(): Int =
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
            PackageManager.GET_SIGNING_CERTIFICATES
        } else {
            @Suppress("DEPRECATION")
            PackageManager.GET_SIGNATURES
        }

    private fun signerDigests(info: PackageInfo): Set<String> {
        val signatures: Array<Signature>? =
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
                info.signingInfo?.apkContentsSigners
            } else {
                @Suppress("DEPRECATION")
                info.signatures
            }
        return signatures?.map { sha256Hex(it.toByteArray()) }?.toSet()
            ?: emptySet()
    }

    private fun sha256Hex(file: File): String {
        val digest = MessageDigest.getInstance("SHA-256")
        file.inputStream().use { input ->
            val buffer = ByteArray(64 * 1024)
            while (true) {
                val read = input.read(buffer)
                if (read <= 0) break
                digest.update(buffer, 0, read)
            }
        }
        return hex(digest.digest())
    }

    private fun sha256Hex(bytes: ByteArray): String =
        hex(MessageDigest.getInstance("SHA-256").digest(bytes))

    private fun hex(bytes: ByteArray): String {
        val builder = StringBuilder(bytes.size * 2)
        for (byte in bytes) {
            val value = byte.toInt() and 0xFF
            builder.append("0123456789abcdef"[value ushr 4])
            builder.append("0123456789abcdef"[value and 0x0F])
        }
        return builder.toString()
    }

    private fun replyError(
        result: MethodChannel.Result,
        code: String,
        message: String,
    ) {
        mainHandler.post { result.error(code, message, null) }
    }
}

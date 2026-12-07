package com.monon98.finpulse.fin_pulse

import android.content.ContentValues
import android.os.Build
import android.os.Environment
import android.provider.MediaStore
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File

/// 导出文件落盘到用户可见目录：Android 29+ 走 MediaStore「下载」集合，
/// 旧版本退化到应用外部下载目录（无需存储权限）。
class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "saveDownload" -> {
                        val source = call.argument<String>("sourcePath")
                        val name = call.argument<String>("fileName")
                        val mime = call.argument<String>("mimeType") ?: "application/octet-stream"
                        if (source == null || name == null) {
                            result.error("bad_args", "sourcePath/fileName is required", null)
                            return@setMethodCallHandler
                        }
                        try {
                            result.success(saveToDownloads(source, name, mime))
                        } catch (error: Exception) {
                            result.error("save_failed", error.message ?: error.toString(), null)
                        }
                    }
                    else -> result.notImplemented()
                }
            }
    }

    private fun saveToDownloads(source: String, name: String, mime: String): String {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            val resolver = contentResolver
            val values = ContentValues().apply {
                put(MediaStore.Downloads.DISPLAY_NAME, name)
                put(MediaStore.Downloads.MIME_TYPE, mime)
                put(MediaStore.Downloads.IS_PENDING, 1)
            }
            val uri = resolver.insert(MediaStore.Downloads.EXTERNAL_CONTENT_URI, values)
                ?: throw IllegalStateException("无法在系统下载目录创建文件")
            try {
                resolver.openOutputStream(uri)?.use { output ->
                    File(source).inputStream().use { input -> input.copyTo(output) }
                } ?: throw IllegalStateException("无法写入下载目录")
                values.clear()
                values.put(MediaStore.Downloads.IS_PENDING, 0)
                resolver.update(uri, values, null, null)
            } catch (error: Exception) {
                resolver.delete(uri, null, null)
                throw error
            }
            return uri.toString()
        }
        val dir = getExternalFilesDir(Environment.DIRECTORY_DOWNLOADS)
            ?: File(filesDir, "downloads")
        if (!dir.exists()) dir.mkdirs()
        val target = File(dir, name)
        File(source).copyTo(target, overwrite = true)
        return target.absolutePath
    }

    private companion object {
        const val CHANNEL = "com.monon98.finpulse/exports"
    }
}

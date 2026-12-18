package com.example.acpair_pelanggan

import android.content.ContentValues
import android.media.MediaScannerConnection
import android.os.Build
import android.os.Environment
import android.provider.MediaStore
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.io.FileOutputStream

class MainActivity : FlutterActivity() {
    companion object {
        private const val CHANNEL = "com.example.acpair_pelanggan/qris_saver"
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL)
            .setMethodCallHandler { call, result ->
                if (call.method == "saveQrisImage") {
                    val bytes = call.argument<ByteArray>("bytes")
                    val fileName = call.argument<String>("fileName") ?: "QRIS_AcPair.png"
                    if (bytes == null || bytes.isEmpty()) {
                        result.error("INVALID_ARGS", "Data gambar QRIS kosong.", null)
                        return@setMethodCallHandler
                    }
                    try {
                        val saveResult = savePngToGallery(bytes, fileName)
                        result.success(saveResult)
                    } catch (e: Exception) {
                        result.error(
                            "SAVE_FAILED",
                            e.localizedMessage ?: "Gagal menyimpan gambar QRIS.",
                            null
                        )
                    }
                } else {
                    result.notImplemented()
                }
            }
    }

    private fun savePngToGallery(bytes: ByteArray, fileName: String): Map<String, Any> {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            val resolver = applicationContext.contentResolver
            val contentValues = ContentValues().apply {
                put(MediaStore.Images.Media.DISPLAY_NAME, fileName)
                put(MediaStore.Images.Media.MIME_TYPE, "image/png")
                put(
                    MediaStore.Images.Media.RELATIVE_PATH,
                    "${Environment.DIRECTORY_PICTURES}/AcPair"
                )
                put(MediaStore.Images.Media.IS_PENDING, 1)
            }

            val uri = resolver.insert(MediaStore.Images.Media.EXTERNAL_CONTENT_URI, contentValues)
            if (uri != null) {
                resolver.openOutputStream(uri)?.use { stream ->
                    stream.write(bytes)
                    stream.flush()
                }
                contentValues.clear()
                contentValues.put(MediaStore.Images.Media.IS_PENDING, 0)
                resolver.update(uri, contentValues, null, null)
                return mapOf(
                    "success" to true,
                    "isFallback" to false,
                    "path" to "Pictures/AcPair/$fileName"
                )
            }
        }

        // Android 9 ke bawah: coba folder Pictures publik, fallback aman ke direktori aplikasi jika izin ditolak
        return try {
            val publicPictures = Environment.getExternalStoragePublicDirectory(
                Environment.DIRECTORY_PICTURES
            )
            val targetDir = File(publicPictures, "AcPair")
            if (!targetDir.exists()) {
                targetDir.mkdirs()
            }
            val outFile = File(targetDir, fileName)
            FileOutputStream(outFile).use { stream ->
                stream.write(bytes)
                stream.flush()
            }
            MediaScannerConnection.scanFile(
                applicationContext,
                arrayOf(outFile.absolutePath),
                arrayOf("image/png"),
                null
            )
            mapOf(
                "success" to true,
                "isFallback" to false,
                "path" to outFile.absolutePath
            )
        } catch (_: SecurityException) {
            saveToAppFallbackDir(bytes, fileName)
        } catch (_: Exception) {
            saveToAppFallbackDir(bytes, fileName)
        }
    }

    private fun saveToAppFallbackDir(bytes: ByteArray, fileName: String): Map<String, Any> {
        val fallbackBase = getExternalFilesDir(Environment.DIRECTORY_PICTURES) ?: cacheDir
        val targetDir = File(fallbackBase, "AcPair")
        if (!targetDir.exists()) {
            targetDir.mkdirs()
        }
        val outFile = File(targetDir, fileName)
        FileOutputStream(outFile).use { stream ->
            stream.write(bytes)
            stream.flush()
        }
        return mapOf(
            "success" to true,
            "isFallback" to true,
            "path" to outFile.absolutePath
        )
    }
}

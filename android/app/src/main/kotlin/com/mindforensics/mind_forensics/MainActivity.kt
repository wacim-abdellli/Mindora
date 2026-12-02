package com.mindforensics.mind_forensics

import android.content.ContentValues
import android.media.MediaScannerConnection
import android.net.Uri
import android.os.Build
import android.os.Environment
import android.os.Handler
import android.os.Looper
import android.provider.MediaStore
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.io.IOException
import java.util.concurrent.Executors

class MainActivity : FlutterFragmentActivity() {
    companion object {
        private const val EXPORT_CHANNEL = "com.mindforensics.mind_forensics/document_export"
    }

    private val exportExecutor = Executors.newSingleThreadExecutor()
    private val mainHandler = Handler(Looper.getMainLooper())

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            EXPORT_CHANNEL,
        ).setMethodCallHandler { call, result ->
            if (call.method != "saveToDownloads") {
                result.notImplemented()
                return@setMethodCallHandler
            }

            val bytes = call.argument<ByteArray>("bytes")
            val rawName = call.argument<String>("fileName") ?: "mindora_document.pdf"
            val mimeType = call.argument<String>("mimeType") ?: "application/pdf"

            if (bytes == null) {
                result.error("INVALID_ARGS", "Document bytes cannot be null.", null)
                return@setMethodCallHandler
            }

            val safeName = rawName.replace(Regex("[^a-zA-Z0-9._-]"), "_")
            exportExecutor.execute {
                try {
                    val savedPath = writeToPublicDownloads(bytes, safeName, mimeType)
                    mainHandler.post { result.success(savedPath) }
                } catch (t: Throwable) {
                    mainHandler.post {
                        result.error(
                            "DOWNLOAD_SAVE_FAILED",
                            t.message ?: "Could not write file to Downloads.",
                            null,
                        )
                    }
                }
            }
        }
    }

    override fun onDestroy() {
        exportExecutor.shutdown()
        super.onDestroy()
    }

    private fun writeToPublicDownloads(
        bytes: ByteArray,
        fileName: String,
        mimeType: String,
    ): String {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            val resolver = applicationContext.contentResolver
            val values = ContentValues().apply {
                put(MediaStore.MediaColumns.DISPLAY_NAME, fileName)
                put(MediaStore.MediaColumns.MIME_TYPE, mimeType)
                put(MediaStore.MediaColumns.RELATIVE_PATH, Environment.DIRECTORY_DOWNLOADS)
                put(MediaStore.MediaColumns.IS_PENDING, 1)
            }

            val uri: Uri = resolver.insert(MediaStore.Downloads.EXTERNAL_CONTENT_URI, values)
                ?: throw IOException("MediaStore.Downloads insert returned null.")

            try {
                val out = resolver.openOutputStream(uri)
                    ?: throw IOException("Failed to open Downloads output stream.")
                out.use {
                    it.write(bytes)
                    it.flush()
                }
                val completed = ContentValues().apply {
                    put(MediaStore.MediaColumns.IS_PENDING, 0)
                }
                resolver.update(uri, completed, null, null)

                val displayName = resolver.query(
                    uri,
                    arrayOf(MediaStore.MediaColumns.DISPLAY_NAME),
                    null,
                    null,
                    null,
                )?.use { cursor ->
                    if (cursor.moveToFirst()) cursor.getString(0) else null
                } ?: fileName
                return "Downloads/$displayName"
            } catch (t: Throwable) {
                resolver.delete(uri, null, null)
                throw t
            }
        }

        @Suppress("DEPRECATION")
        val downloadsDir = Environment.getExternalStoragePublicDirectory(
            Environment.DIRECTORY_DOWNLOADS,
        )
        if (!downloadsDir.exists()) {
            downloadsDir.mkdirs()
        }
        val targetFile = File(downloadsDir, fileName)
        targetFile.writeBytes(bytes)
        MediaScannerConnection.scanFile(
            applicationContext,
            arrayOf(targetFile.absolutePath),
            arrayOf(mimeType),
            null,
        )
        return targetFile.absolutePath
    }
}

package com.example.miboleta_flutter

import android.content.ContentValues
import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.pdf.PdfRenderer
import android.media.MediaScannerConnection
import android.os.Build
import android.os.Environment
import android.os.ParcelFileDescriptor
import android.provider.MediaStore
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.ByteArrayOutputStream
import java.io.File

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "miboleta/pdf")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "renderPdf" -> {
                        val bytes = call.argument<ByteArray>("bytes")
                        if (bytes == null || bytes.isEmpty()) {
                            result.error("INVALID_PDF", "El archivo PDF está vacío.", null)
                            return@setMethodCallHandler
                        }
                        Thread {
                            try {
                                val pages = renderPdfPages(bytes)
                                runOnUiThread { result.success(pages) }
                            } catch (e: Exception) {
                                runOnUiThread {
                                    result.error(
                                        "PDF_ERROR",
                                        e.message ?: "No se pudo abrir el PDF.",
                                        null
                                    )
                                }
                            }
                        }.start()
                    }
                    "savePdf" -> {
                        val bytes = call.argument<ByteArray>("bytes")
                        val rawName = call.argument<String>("fileName") ?: "boleta.pdf"
                        val fileName = rawName.replace(Regex("[^A-Za-z0-9._-]"), "_")
                        if (bytes == null || bytes.isEmpty()) {
                            result.error("INVALID_PDF", "El archivo PDF está vacío.", null)
                            return@setMethodCallHandler
                        }
                        Thread {
                            try {
                                val savedPath = savePdfToDownloads(bytes, fileName)
                                runOnUiThread { result.success(savedPath) }
                            } catch (e: Exception) {
                                runOnUiThread {
                                    result.error(
                                        "SAVE_ERROR",
                                        e.message ?: "No se pudo guardar el PDF.",
                                        null
                                    )
                                }
                            }
                        }.start()
                    }
                    else -> result.notImplemented()
                }
            }
    }

    private fun savePdfToDownloads(bytes: ByteArray, fileName: String): String {
        val safeName = if (fileName.lowercase().endsWith(".pdf")) fileName else "$fileName.pdf"
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            val resolver = applicationContext.contentResolver
            val values = ContentValues().apply {
                put(MediaStore.MediaColumns.DISPLAY_NAME, safeName)
                put(MediaStore.MediaColumns.MIME_TYPE, "application/pdf")
                put(
                    MediaStore.MediaColumns.RELATIVE_PATH,
                    "${Environment.DIRECTORY_DOWNLOADS}/ConsultaApp"
                )
            }
            val uri = resolver.insert(MediaStore.Downloads.EXTERNAL_CONTENT_URI, values)
                ?: throw IllegalStateException("No se pudo crear el archivo en Descargas.")
            resolver.openOutputStream(uri)?.use { stream ->
                stream.write(bytes)
                stream.flush()
            } ?: throw IllegalStateException("No se pudo escribir el archivo en Descargas.")
            return "Descargas/ConsultaApp/$safeName"
        }

        @Suppress("DEPRECATION")
        val downloadsDir =
            Environment.getExternalStoragePublicDirectory(Environment.DIRECTORY_DOWNLOADS)
        val appDir = File(downloadsDir, "ConsultaApp")
        if (!appDir.exists()) {
            appDir.mkdirs()
        }
        val targetFile = File(appDir, safeName)
        targetFile.writeBytes(bytes)
        MediaScannerConnection.scanFile(
            applicationContext,
            arrayOf(targetFile.absolutePath),
            arrayOf("application/pdf"),
            null
        )
        return targetFile.absolutePath
    }

    private fun renderPdfPages(bytes: ByteArray): List<ByteArray> {
        val tempFile = File.createTempFile("boleta_", ".pdf", cacheDir)
        try {
            tempFile.writeBytes(bytes)
            ParcelFileDescriptor.open(tempFile, ParcelFileDescriptor.MODE_READ_ONLY).use { pfd ->
                PdfRenderer(pfd).use { renderer ->
                    val pages = ArrayList<ByteArray>(renderer.pageCount)
                    for (i in 0 until renderer.pageCount) {
                        renderer.openPage(i).use { page ->
                            val scale = 2
                            val width = (page.width * scale).coerceAtLeast(1)
                            val height = (page.height * scale).coerceAtLeast(1)
                            val bitmap = Bitmap.createBitmap(width, height, Bitmap.Config.ARGB_8888)
                            val canvas = Canvas(bitmap)
                            canvas.drawColor(Color.WHITE)
                            page.render(bitmap, null, null, PdfRenderer.Page.RENDER_MODE_FOR_DISPLAY)
                            val out = ByteArrayOutputStream()
                            bitmap.compress(Bitmap.CompressFormat.PNG, 95, out)
                            bitmap.recycle()
                            pages.add(out.toByteArray())
                        }
                    }
                    return pages
                }
            }
        } finally {
            tempFile.delete()
        }
    }
}

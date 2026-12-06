package com.example.miboleta_flutter

import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.pdf.PdfRenderer
import android.os.ParcelFileDescriptor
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
                if (call.method == "renderPdf") {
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
                                result.error("PDF_ERROR", e.message ?: "No se pudo abrir el PDF.", null)
                            }
                        }
                    }.start()
                } else {
                    result.notImplemented()
                }
            }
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

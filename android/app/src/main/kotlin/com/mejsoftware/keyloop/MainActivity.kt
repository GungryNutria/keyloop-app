package com.mejsoftware.keyloop

import android.content.ActivityNotFoundException
import android.content.ClipData
import android.content.Intent
import android.net.Uri
import androidx.core.content.FileProvider
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.io.File

/** Presta los PDF de `cache/tickets`, uno por uno y de solo lectura. No está exportado. */
class ProveedorPdf : FileProvider()

/** El canal de `lib/comun/visor_pdf.dart`. */
class MainActivity : FlutterActivity() {
    private val carpeta get() = File(cacheDir, "tickets")

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "keyloop/pdf")
            .setMethodCallHandler { llamada, respuesta ->
                try {
                    when (llamada.method) {
                        "ver" -> respuesta.success(ver(guardar(llamada)))
                        "compartir" -> {
                            compartir(guardar(llamada))
                            respuesta.success(null)
                        }
                        "borrar" -> {
                            if (carpeta.deleteRecursively()) {
                                respuesta.success(null)
                            } else {
                                respuesta.error("PDF", "SinBorrar", null)
                            }
                        }
                        else -> respuesta.notImplemented()
                    }
                } catch (e: Exception) {
                    respuesta.error("PDF", e.javaClass.simpleName, null)
                }
            }
    }

    private fun guardar(llamada: MethodCall): Uri {
        carpeta.mkdirs()
        val archivo = File(carpeta, File(llamada.argument<String>("nombre")!!).name)
        archivo.writeBytes(llamada.argument<ByteArray>("pdf")!!)
        return FileProvider.getUriForFile(this, "$packageName.tickets", archivo)
    }

    private fun ver(uri: Uri): Boolean = try {
        startActivity(
            Intent(Intent.ACTION_VIEW)
                .setDataAndType(uri, "application/pdf")
                .addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION),
        )
        true
    } catch (e: ActivityNotFoundException) {
        false
    }

    private fun compartir(uri: Uri) {
        val envio = Intent(Intent.ACTION_SEND)
            .setType("application/pdf")
            .putExtra(Intent.EXTRA_STREAM, uri)
            .addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
        // El permiso de lectura viaja en el ClipData hasta la app elegida.
        envio.clipData = ClipData.newRawUri(null, uri)
        startActivity(Intent.createChooser(envio, null))
    }
}

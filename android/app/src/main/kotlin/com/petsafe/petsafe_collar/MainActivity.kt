package com.petsafe.petsafe_collar

import android.content.Context
import android.net.ConnectivityManager
import android.net.Network
import android.net.NetworkCapabilities
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.IOException
import java.net.HttpURLConnection
import java.net.URL

class MainActivity : FlutterActivity() {

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "petsafe/native")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    // Pasta interna do app (usada para salvar o mapa offline)
                    "filesDir" -> result.success(filesDir.absolutePath)

                    // GET pela rede Wi-Fi (rede da coleira), mesmo com dados móveis ligados
                    "wifiGet" -> {
                        val url = call.argument<String>("url")
                        if (url == null) {
                            result.error("ARG", "url ausente", null)
                            return@setMethodCallHandler
                        }
                        Thread {
                            try {
                                val body = getViaWifi(url)
                                runOnUiThread { result.success(body) }
                            } catch (e: Exception) {
                                runOnUiThread { result.error("HTTP", e.message, null) }
                            }
                        }.start()
                    }

                    else -> result.notImplemented()
                }
            }
    }

    /**
     * Quando o Wi-Fi não tem internet (rede da coleira), o Android manda o
     * tráfego pelos dados móveis. Aqui a requisição é feita explicitamente
     * pela rede Wi-Fi, então o mapa continua usando o 4G e a coleira o Wi-Fi.
     */
    private fun wifiNetwork(): Network? {
        val cm = getSystemService(Context.CONNECTIVITY_SERVICE) as ConnectivityManager
        @Suppress("DEPRECATION")
        return cm.allNetworks.firstOrNull {
            cm.getNetworkCapabilities(it)?.hasTransport(NetworkCapabilities.TRANSPORT_WIFI) == true
        }
    }

    private fun getViaWifi(url: String): String {
        val u = URL(url)
        val net = wifiNetwork()
        val conn = (net?.openConnection(u) ?: u.openConnection()) as HttpURLConnection
        conn.connectTimeout = 2000
        conn.readTimeout = 2000
        try {
            if (conn.responseCode != 200) throw IOException("HTTP ${conn.responseCode}")
            return conn.inputStream.bufferedReader().use { it.readText() }
        } finally {
            conn.disconnect()
        }
    }
}

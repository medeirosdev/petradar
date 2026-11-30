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

                    // GET pela rede com internet (dados móveis), mesmo conectado
                    // no Wi-Fi da coleira. Usado para baixar o mapa.
                    "internetGet" -> {
                        val url = call.argument<String>("url")
                        val userAgent = call.argument<String>("userAgent") ?: "PetSafeCollar"
                        if (url == null) {
                            result.error("ARG", "url ausente", null)
                            return@setMethodCallHandler
                        }
                        Thread {
                            try {
                                val bytes = getViaInternet(url, userAgent)
                                runOnUiThread { result.success(bytes) }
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

    /** Rede com internet validada pelo Android (normalmente os dados móveis). */
    private fun internetNetwork(): Network? {
        val cm = getSystemService(Context.CONNECTIVITY_SERVICE) as ConnectivityManager
        @Suppress("DEPRECATION")
        val nets = cm.allNetworks.filter {
            val caps = cm.getNetworkCapabilities(it)
            caps != null &&
                caps.hasCapability(NetworkCapabilities.NET_CAPABILITY_INTERNET) &&
                caps.hasCapability(NetworkCapabilities.NET_CAPABILITY_VALIDATED)
        }
        // Prefere Wi-Fi com internet; senão, dados móveis
        return nets.firstOrNull {
            cm.getNetworkCapabilities(it)?.hasTransport(NetworkCapabilities.TRANSPORT_WIFI) == true
        } ?: nets.firstOrNull()
    }

    private fun getViaInternet(url: String, userAgent: String): ByteArray {
        val u = URL(url)
        val net = internetNetwork()
        val conn = (net?.openConnection(u) ?: u.openConnection()) as HttpURLConnection
        conn.connectTimeout = 8000
        conn.readTimeout = 8000
        conn.setRequestProperty("User-Agent", userAgent)
        try {
            if (conn.responseCode != 200) throw IOException("HTTP ${conn.responseCode}")
            if (conn.contentType?.startsWith("image") != true) throw IOException("não é imagem")
            return conn.inputStream.use { it.readBytes() }
        } finally {
            conn.disconnect()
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

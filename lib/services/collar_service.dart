import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';

/// Leitura enviada pela coleira (ESP32 + GPS NEO-6M).
class CollarReading {
  final bool valid;
  final double latitude;
  final double longitude;
  final int satellites;
  final int battery;

  CollarReading({
    required this.valid,
    required this.latitude,
    required this.longitude,
    required this.satellites,
    required this.battery,
  });

  factory CollarReading.fromJson(Map<String, dynamic> json) => CollarReading(
    valid: json['valido'] == true,
    latitude: (json['lat'] as num).toDouble(),
    longitude: (json['lng'] as num).toDouble(),
    satellites: (json['satelites'] as num).toInt(),
    battery: (json['bateria'] as num).toInt(),
  );
}

/// Comunicação local com a coleira.
///
/// A coleira cria a rede Wi-Fi "PetSafe-Coleira" e responde em
/// http://192.168.4.1/localizacao (ver codigo_coleira/codigo.md).
class CollarService {
  CollarService._();
  static final CollarService instance = CollarService._();

  static const url = 'http://192.168.4.1/localizacao';

  static const _channel = MethodChannel('petsafe/native');

  final HttpClient _client = HttpClient()
    ..connectionTimeout = const Duration(seconds: 2);

  /// Retorna a leitura da coleira, ou null se ela não estiver acessível.
  ///
  /// No Android a requisição sai pela rede Wi-Fi (da coleira) mesmo com os
  /// dados móveis ligados; assim o mapa continua carregando pelo 4G.
  Future<CollarReading?> read() async {
    if (Platform.isAndroid) {
      try {
        final body = await _channel
            .invokeMethod<String>('wifiGet', {'url': url})
            .timeout(const Duration(seconds: 4));
        if (body == null) return null;
        return CollarReading.fromJson(jsonDecode(body));
      } on MissingPluginException {
        // segue para o HttpClient abaixo
      } catch (_) {
        return null;
      }
    }
    try {
      final request = await _client.getUrl(Uri.parse(url));
      final response = await request.close().timeout(
        const Duration(seconds: 2),
      );
      if (response.statusCode != 200) return null;
      final body = await response.transform(utf8.decoder).join();
      return CollarReading.fromJson(jsonDecode(body));
    } catch (_) {
      return null;
    }
  }
}

import 'dart:async';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import '../models/pet.dart';
import '../models/location_point.dart';
import '../models/alert.dart';
import 'collar_service.dart';
import 'local_store.dart';
import 'location_service.dart';
import 'tile_cache.dart';

class AppState extends ChangeNotifier {
  Pet pet = Pet.empty();
  List<LocationPoint> history = [];
  List<PetAlert> alerts = [];
  Position? currentPosition;
  DateTime? lastUpdated;
  bool isOnline = true;
  bool locationDenied = false;
  String userName = 'Tutor';
  String userEmail = '';

  /// Coleira acessível pelo Wi-Fi local.
  bool collarConnected = false;
  int collarSatellites = 0;

  StreamSubscription<Position>? _positionSub;
  Timer? _collarTimer;
  bool _pollingCollar = false;
  DateTime? _lastCollarFix;
  bool _initialized = false;

  Future<void> init() async {
    if (_initialized) return;
    _initialized = true;
    pet = await LocalStore.instance.getPet();
    history = await LocalStore.instance.getHistory();
    await LocalStore.instance.seedDefaultAlertsIfEmpty();
    alerts = await LocalStore.instance.getAlerts();
    userName = await LocalStore.instance.getUserName();
    userEmail = await LocalStore.instance.getUserEmail();
    notifyListeners();
    _startCollarPolling();
    await startTracking();
  }

  // ---------- Coleira (ESP32) ----------

  void _startCollarPolling() {
    _collarTimer?.cancel();
    _pollCollar();
    _collarTimer = Timer.periodic(
      const Duration(seconds: 3),
      (_) => _pollCollar(),
    );
  }

  Future<void> _pollCollar() async {
    if (_pollingCollar) return;
    _pollingCollar = true;
    final reading = await CollarService.instance.read();
    _pollingCollar = false;

    final wasConnected = collarConnected;
    collarConnected = reading != null;

    if (reading != null) {
      collarSatellites = reading.satellites;
      pet.collarBattery = reading.battery;
      if (reading.valid) {
        _lastCollarFix = DateTime.now();
        _setPosition(
          Position(
            latitude: reading.latitude,
            longitude: reading.longitude,
            timestamp: DateTime.now(),
            accuracy: 0,
            altitude: 0,
            altitudeAccuracy: 0,
            heading: 0,
            headingAccuracy: 0,
            speed: 0,
            speedAccuracy: 0,
          ),
        );
        return;
      }
    }
    if (wasConnected != collarConnected || reading != null) {
      notifyListeners();
    }
  }

  /// Enquanto a coleira tem sinal de GPS, a posição dela tem prioridade.
  bool get _collarHasFix =>
      _lastCollarFix != null &&
      DateTime.now().difference(_lastCollarFix!) < const Duration(seconds: 10);

  Future<void> updateAccount(String name, String email) async {
    userName = name;
    userEmail = email;
    await LocalStore.instance.updateAccount(name, email);
    notifyListeners();
  }

  Future<void> startTracking() async {
    final granted = await LocationService.instance.ensurePermission();
    if (!granted) {
      locationDenied = true;
      notifyListeners();
      return;
    }
    locationDenied = false;

    final pos = await LocationService.instance.getCurrentPosition();
    if (pos != null) {
      _onPosition(pos);
    }

    _positionSub?.cancel();
    _positionSub = LocationService.instance.watchPosition().listen(_onPosition);
  }

  /// Localização do celular: usada só quando a coleira não tem sinal.
  void _onPosition(Position pos) {
    if (_collarHasFix) return;
    _setPosition(pos);
  }

  void _setPosition(Position pos) {
    currentPosition = pos;
    lastUpdated = DateTime.now();

    // Só grava no histórico se andou pelo menos 5 metros
    final last = history.isEmpty ? null : history.last;
    final moved =
        last == null ||
        LocationService.instance.distanceInMeters(
              last.latitude,
              last.longitude,
              pos.latitude,
              pos.longitude,
            ) >=
            5;
    if (moved) {
      final point = LocationPoint(
        latitude: pos.latitude,
        longitude: pos.longitude,
        timestamp: lastUpdated!,
      );
      history.add(point);
      LocalStore.instance.addLocationPoint(point);
    }
    // Salva o mapa da região para funcionar depois sem internet
    TileCache.instance.prefetchAround(pos.latitude, pos.longitude);
    notifyListeners();
  }

  Future<void> updatePet(Pet updated) async {
    pet = updated;
    await LocalStore.instance.savePet(pet);
    notifyListeners();
  }

  Future<void> addAlert(PetAlert alert) async {
    alerts.insert(0, alert);
    await LocalStore.instance.addAlert(alert);
    notifyListeners();
  }

  List<LocationPoint> historyForDay(DateTime day) {
    return history
        .where(
          (p) =>
              p.timestamp.year == day.year &&
              p.timestamp.month == day.month &&
              p.timestamp.day == day.day,
        )
        .toList();
  }

  @override
  void dispose() {
    _positionSub?.cancel();
    _collarTimer?.cancel();
    super.dispose();
  }
}

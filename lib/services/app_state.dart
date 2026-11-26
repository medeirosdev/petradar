import 'dart:async';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import '../models/pet.dart';
import '../models/location_point.dart';
import '../models/alert.dart';
import 'local_store.dart';
import 'location_service.dart';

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

  StreamSubscription<Position>? _positionSub;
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
    await startTracking();
  }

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

  void _onPosition(Position pos) {
    currentPosition = pos;
    lastUpdated = DateTime.now();
    final point = LocationPoint(
      latitude: pos.latitude,
      longitude: pos.longitude,
      timestamp: lastUpdated!,
    );
    history.add(point);
    LocalStore.instance.addLocationPoint(point);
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
    super.dispose();
  }
}

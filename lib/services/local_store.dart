import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/pet.dart';
import '../models/location_point.dart';
import '../models/alert.dart';

/// Persiste todos os dados do app localmente no dispositivo.
/// Nenhum dado é enviado a servidores externos.
class LocalStore {
  LocalStore._();
  static final LocalStore instance = LocalStore._();

  static const _kLoggedIn = 'logged_in';
  static const _kUserName = 'user_name';
  static const _kUserEmail = 'user_email';
  static const _kPet = 'pet_data';
  static const _kHistory = 'location_history';
  static const _kAlerts = 'alerts';
  static const _kSafeAreaRadius = 'safe_area_radius';
  static const _kNotificationsEnabled = 'notifications_enabled';
  static const _kUnit = 'measurement_unit';

  SharedPreferences? _prefs;

  Future<SharedPreferences> get _p async {
    _prefs ??= await SharedPreferences.getInstance();
    return _prefs!;
  }

  // --- Auth (local apenas, sem servidor) ---
  Future<bool> isLoggedIn() async => (await _p).getBool(_kLoggedIn) ?? false;

  Future<void> login(String name, String email) async {
    final p = await _p;
    await p.setBool(_kLoggedIn, true);
    await p.setString(_kUserName, name);
    await p.setString(_kUserEmail, email);
  }

  Future<void> logout() async {
    final p = await _p;
    await p.setBool(_kLoggedIn, false);
  }

  Future<String> getUserName() async =>
      (await _p).getString(_kUserName) ?? 'Tutor';

  Future<String> getUserEmail() async =>
      (await _p).getString(_kUserEmail) ?? '';

  Future<void> updateAccount(String name, String email) async {
    final p = await _p;
    await p.setString(_kUserName, name);
    await p.setString(_kUserEmail, email);
  }

  // --- Pet ---
  Future<Pet> getPet() async {
    final p = await _p;
    final raw = p.getString(_kPet);
    if (raw == null) {
      final pet = Pet.empty();
      await savePet(pet);
      return pet;
    }
    return Pet.fromJson(jsonDecode(raw));
  }

  Future<void> savePet(Pet pet) async {
    final p = await _p;
    await p.setString(_kPet, jsonEncode(pet.toJson()));
  }

  // --- Histórico de localização ---
  Future<List<LocationPoint>> getHistory() async {
    final p = await _p;
    final raw = p.getStringList(_kHistory) ?? [];
    return raw.map((e) => LocationPoint.fromJson(jsonDecode(e))).toList();
  }

  Future<void> addLocationPoint(LocationPoint point) async {
    final p = await _p;
    final raw = p.getStringList(_kHistory) ?? [];
    raw.add(jsonEncode(point.toJson()));
    if (raw.length > 500) {
      raw.removeRange(0, raw.length - 500);
    }
    await p.setStringList(_kHistory, raw);
  }

  // --- Alertas ---
  Future<List<PetAlert>> getAlerts() async {
    final p = await _p;
    final raw = p.getStringList(_kAlerts) ?? [];
    final alerts = raw.map((e) => PetAlert.fromJson(jsonDecode(e))).toList();
    alerts.sort((a, b) => b.timestamp.compareTo(a.timestamp));
    return alerts;
  }

  Future<void> addAlert(PetAlert alert) async {
    final p = await _p;
    final raw = p.getStringList(_kAlerts) ?? [];
    raw.add(jsonEncode(alert.toJson()));
    await p.setStringList(_kAlerts, raw);
  }

  Future<void> seedDefaultAlertsIfEmpty() async {
    final existing = await getAlerts();
    if (existing.isNotEmpty) return;
    final now = DateTime.now();
    final defaults = [
      PetAlert(
        id: '1',
        type: AlertType.safeZoneExit,
        title: 'Pet saiu da área segura',
        description: 'Thor saiu da área "Casa"',
        timestamp: now.subtract(const Duration(hours: 2)),
      ),
      PetAlert(
        id: '2',
        type: AlertType.lowBattery,
        title: 'Bateria da coleira baixa',
        description: 'Nível da bateria em 20%',
        timestamp: now.subtract(const Duration(days: 1, hours: 4)),
      ),
      PetAlert(
        id: '3',
        type: AlertType.collarReconnected,
        title: 'Coleira reconectada',
        description: 'A coleira foi reconectada.',
        timestamp: now.subtract(const Duration(days: 1, hours: 5)),
      ),
    ];
    final p = await _p;
    await p.setStringList(
      _kAlerts,
      defaults.map((e) => jsonEncode(e.toJson())).toList(),
    );
  }

  // --- Configurações ---
  Future<double> getSafeAreaRadius() async =>
      (await _p).getDouble(_kSafeAreaRadius) ?? 200;

  Future<void> setSafeAreaRadius(double value) async {
    await (await _p).setDouble(_kSafeAreaRadius, value);
  }

  Future<bool> getNotificationsEnabled() async =>
      (await _p).getBool(_kNotificationsEnabled) ?? true;

  Future<void> setNotificationsEnabled(bool value) async {
    await (await _p).setBool(_kNotificationsEnabled, value);
  }

  Future<String> getUnit() async => (await _p).getString(_kUnit) ?? 'km';

  Future<void> setUnit(String value) async {
    await (await _p).setString(_kUnit, value);
  }
}

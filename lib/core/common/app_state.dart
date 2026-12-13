import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AppState extends ChangeNotifier {
  static const _keyOnboarding  = 'onboarding_done';
  static const _keyTheme       = 'theme_mode';
  static const _keyScanCount   = 'scan_count_today';
  static const _keyScanDate    = 'scan_date';
  static const _keyIsPro       = 'is_pro';

  bool      _onboardingDone = false;
  ThemeMode _themeMode      = ThemeMode.system;
  bool      _isPro          = false;
  int       _scansToday     = 0;

  static const int freeScansPerDay = 5;

  bool      get onboardingDone => _onboardingDone;
  ThemeMode get themeMode      => _themeMode;
  bool      get isPro          => _isPro;
  int       get scansToday     => _scansToday;
  bool      get canScan        => _isPro || _scansToday < freeScansPerDay;
  int       get scansLeft      => _isPro ? 999 : (freeScansPerDay - _scansToday).clamp(0, freeScansPerDay);

  Future<void> init() async {
    final p = await SharedPreferences.getInstance();
    _onboardingDone = p.getBool(_keyOnboarding) ?? false;
    _isPro          = p.getBool(_keyIsPro) ?? false;
    _themeMode      = ThemeMode.values[p.getInt(_keyTheme) ?? 0];
    _resetDailyCountIfNeeded(p);
    notifyListeners();
  }

  void _resetDailyCountIfNeeded(SharedPreferences p) {
    final today = DateTime.now().toIso8601String().substring(0, 10);
    final saved = p.getString(_keyScanDate) ?? '';
    if (saved != today) {
      _scansToday = 0;
      p.setString(_keyScanDate, today);
      p.setInt(_keyScanCount, 0);
    } else {
      _scansToday = p.getInt(_keyScanCount) ?? 0;
    }
  }

  Future<void> recordScan() async {
    _scansToday++;
    final p = await SharedPreferences.getInstance();
    p.setInt(_keyScanCount, _scansToday);
    notifyListeners();
  }

  Future<void> setOnboardingDone() async {
    _onboardingDone = true;
    final p = await SharedPreferences.getInstance();
    p.setBool(_keyOnboarding, true);
    notifyListeners();
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    _themeMode = mode;
    final p = await SharedPreferences.getInstance();
    p.setInt(_keyTheme, mode.index);
    notifyListeners();
  }

  Future<void> grantPro({bool value = true}) async {
    _isPro = value;
    final p = await SharedPreferences.getInstance();
    p.setBool(_keyIsPro, value);
    notifyListeners();
  }
}

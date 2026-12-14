import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AppState extends ChangeNotifier {
  ThemeMode _themeMode = ThemeMode.system;
  ThemeMode get themeMode => _themeMode;

  bool _onboardingDone = false;
  bool get onboardingDone => _onboardingDone;

  int _dailyOps = 0;
  int get dailyOps => _dailyOps;

  static const _keyTheme      = 'theme_mode';
  static const _keyOnboarding = 'onboarding_done';
  static const _keyDailyOps   = 'daily_ops_count';
  static const _keyOpsDate    = 'daily_ops_date';
  static const freeDailyLimit = 10;

  Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    final t = prefs.getString(_keyTheme);
    _themeMode = t == 'light'
        ? ThemeMode.light
        : t == 'dark' ? ThemeMode.dark : ThemeMode.system;
    _onboardingDone = prefs.getBool(_keyOnboarding) ?? false;

    final opsDate = prefs.getString(_keyOpsDate) ?? '';
    final today = DateTime.now().toIso8601String().substring(0, 10);
    _dailyOps = opsDate == today ? (prefs.getInt(_keyDailyOps) ?? 0) : 0;

    notifyListeners();
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    _themeMode = mode;
    final prefs = await SharedPreferences.getInstance();
    final key = mode == ThemeMode.light ? 'light' : mode == ThemeMode.dark ? 'dark' : 'system';
    await prefs.setString(_keyTheme, key);
    notifyListeners();
  }

  Future<void> completeOnboarding() async {
    _onboardingDone = true;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_keyOnboarding, true);
    notifyListeners();
  }

  Future<bool> consumeOp(bool isPro) async {
    if (isPro) return true;
    final today = DateTime.now().toIso8601String().substring(0, 10);
    final prefs = await SharedPreferences.getInstance();
    final savedDate = prefs.getString(_keyOpsDate) ?? '';
    if (savedDate != today) {
      _dailyOps = 0;
    }
    if (_dailyOps >= freeDailyLimit) return false;
    _dailyOps++;
    await prefs.setInt(_keyDailyOps, _dailyOps);
    await prefs.setString(_keyOpsDate, today);
    notifyListeners();
    return true;
  }
}

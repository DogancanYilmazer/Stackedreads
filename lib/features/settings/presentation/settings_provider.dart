import 'package:flutter/material.dart';

import '../../../app/theme/app_colors.dart';
import '../../../core/storage/local_store.dart';

class SettingsProvider extends ChangeNotifier {
  String _localeCode = 'tr';
  ThemeMode _themeMode = ThemeMode.dark;
  bool _gridView = true;
  double _readerFontSize = 18;
  String _accentKey = 'nebula';
  bool _compactUi = false;
  bool _showHeroBanner = true;

  static const Map<String, Color> accentOptions = {
    'nebula': AppColors.nebula,
    'cyan': AppColors.cyan,
    'mint': AppColors.mint,
    'gold': AppColors.gold,
    'rose': AppColors.rose,
  };

  String get localeCode => _localeCode;
  ThemeMode get themeMode => _themeMode;
  bool get gridView => _gridView;
  double get readerFontSize => _readerFontSize;
  String get accentKey => _accentKey;
  Color get accentColor => accentOptions[_accentKey] ?? AppColors.nebula;
  bool get compactUi => _compactUi;
  bool get showHeroBanner => _showHeroBanner;

  Future<void> load() async {
    _localeCode = LocalStore.instance.getSetting<String>('localeCode') ?? 'tr';
    _themeMode = _themeModeFromString(
      LocalStore.instance.getSetting<String>('themeMode') ?? 'dark',
    );
    _gridView = LocalStore.instance.getSetting<bool>('gridView') ?? true;
    _readerFontSize =
        _asDouble(LocalStore.instance.getSetting<Object>('readerFontSize'), 18);
    _accentKey = _normalizeAccentKey(
      LocalStore.instance.getSetting<String>('accentKey'),
    );
    _compactUi = LocalStore.instance.getSetting<bool>('compactUi') ?? false;
    _showHeroBanner =
        LocalStore.instance.getSetting<bool>('showHeroBanner') ?? true;
    notifyListeners();
  }

  Future<void> setLocale(String code) async {
    _localeCode = code;
    await LocalStore.instance.putSetting('localeCode', code);
    notifyListeners();
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    _themeMode = mode;
    await LocalStore.instance.putSetting('themeMode', mode.name);
    notifyListeners();
  }

  Future<void> setGridView(bool value) async {
    _gridView = value;
    await LocalStore.instance.putSetting('gridView', value);
    notifyListeners();
  }

  Future<void> setReaderFontSize(double value) async {
    _readerFontSize = value.clamp(14, 24).toDouble();
    await LocalStore.instance.putSetting('readerFontSize', _readerFontSize);
    notifyListeners();
  }

  Future<void> setAccentKey(String key) async {
    _accentKey = _normalizeAccentKey(key);
    await LocalStore.instance.putSetting('accentKey', _accentKey);
    notifyListeners();
  }

  Future<void> setCompactUi(bool value) async {
    _compactUi = value;
    await LocalStore.instance.putSetting('compactUi', value);
    notifyListeners();
  }

  Future<void> setShowHeroBanner(bool value) async {
    _showHeroBanner = value;
    await LocalStore.instance.putSetting('showHeroBanner', value);
    notifyListeners();
  }

  double _asDouble(Object? value, double fallback) {
    if (value is double) return value;
    if (value is num) return value.toDouble();
    return double.tryParse('$value') ?? fallback;
  }

  ThemeMode _themeModeFromString(String value) {
    return ThemeMode.values.firstWhere(
      (mode) => mode.name == value,
      orElse: () => ThemeMode.dark,
    );
  }

  String _normalizeAccentKey(String? key) {
    if (key != null && accentOptions.containsKey(key)) {
      return key;
    }
    return 'nebula';
  }
}

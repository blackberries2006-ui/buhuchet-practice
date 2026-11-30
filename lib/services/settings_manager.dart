import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Глобальные настройки интерфейса (анимированные фоны и т.д.).
/// Значения сохраняются в SharedPreferences и мгновенно
/// применяются ко всем экранам через [SettingsManager.notifier].
class SettingsManager {
  static const String _keyAnimatedBackgrounds = 'animatedBackgrounds';

  /// Единая точка чтения/записи — любой экран может подписаться.
  static final ValueNotifier<bool> notifier = ValueNotifier<bool>(true);

  static Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    notifier.value = prefs.getBool(_keyAnimatedBackgrounds) ?? true;
  }

  /// Алиас для [init] — загрузка сохранённых настроек.
  static Future<void> load() => init();

  static bool get animatedBackgrounds => notifier.value;

  static Future<void> setAnimatedBackgrounds(bool value) async {
    // Сначала обновляем значение — все ValueListenableBuilder перестроятся
    // мгновенно, анимированные фоны удалятся из дерева и их тикеры
    // остановятся (dispose).
    notifier.value = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_keyAnimatedBackgrounds, value);
  }
}
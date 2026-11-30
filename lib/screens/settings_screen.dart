import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../theme/app_theme.dart';
import '../services/progress_manager.dart';
import '../services/settings_manager.dart';

class SettingsScreen extends StatefulWidget {
  final ValueNotifier<ThemeMode> themeNotifier;

  const SettingsScreen({super.key, required this.themeNotifier});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final ProgressManager pm = ProgressManager();
  final TextEditingController secretController = TextEditingController();

  @override
  void initState() {
    super.initState();
    // Восстанавливаем сохранённую настройку анимированных фонов.
    SettingsManager.load();
  }

  @override
  void dispose() {
    secretController.dispose();
    super.dispose();
  }

  Future<void> _checkSecretCode(String code) async {
    if (code.trim().toLowerCase() == 'admin') {
      await pm.activateSecretCode();
      setState(() {
        secretController.clear();
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('🎉 Секретный код принят! Открыто 7 разделов и все уровни проводок.'),
            backgroundColor: AppTheme.success,
          ),
        );
      }
    } else {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Неверный код.'),
            backgroundColor: AppTheme.error,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    bool isDark = Theme.of(context).brightness == Brightness.dark;
    bool isDarkMode = widget.themeNotifier.value == ThemeMode.dark;

    return Scaffold(
      appBar: AppBar(title: const Text('Настройки')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text('Внешний вид', style: TextStyle(fontWeight: FontWeight.bold, color: AppTheme.textGrey)),
          const SizedBox(height: 8),
          Card(
            color: isDark ? AppTheme.darkSurface : Colors.white,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
            child: SwitchListTile(
              title: const Text('Темная тема', style: TextStyle(fontWeight: FontWeight.w600)),
              secondary: const Icon(Icons.dark_mode),
              value: isDarkMode,
              activeColor: AppTheme.primary,
              onChanged: (bool value) async {
                widget.themeNotifier.value = value ? ThemeMode.dark : ThemeMode.light;
                final prefs = await SharedPreferences.getInstance();
                await prefs.setBool('isDarkMode', value);
              },
            ),
          ),

          const SizedBox(height: 12),

          // --- Анимированные фоны ---
          ValueListenableBuilder<bool>(
            valueListenable: SettingsManager.notifier,
            builder: (context, bgEnabled, _) => Card(
              color: isDark ? AppTheme.darkSurface : Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
              child: Column(
                children: [
                  SwitchListTile(
                    title: const Text('Анимированный фон', style: TextStyle(fontWeight: FontWeight.w600)),
                    subtitle: const Text(
                      'Живые эффекты на экранах: сияние, частицы, волны',
                      style: TextStyle(fontSize: 13, color: AppTheme.textGrey),
                    ),
                    secondary: const Icon(Icons.auto_awesome),
                    value: bgEnabled,
                    activeColor: AppTheme.primary,
                    onChanged: (bool value) =>
                        SettingsManager.setAnimatedBackgrounds(value),
                  ),
                  if (!bgEnabled)
                    const Padding(
                      padding: EdgeInsets.fromLTRB(16, 0, 16, 14),
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: Text(
                          'Фон выключен — приложение работает быстрее и экономит батарею.',
                          style: TextStyle(fontSize: 12, color: AppTheme.textGrey),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 30),

          const Text('Секретный код', style: TextStyle(fontWeight: FontWeight.bold, color: AppTheme.textGrey)),
          const SizedBox(height: 8),
          Card(
            color: isDark ? AppTheme.darkSurface : Colors.white,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: TextField(
                controller: secretController,
                obscureText: true,
                decoration: InputDecoration(
                  labelText: 'Введите код',
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  suffixIcon: IconButton(
                    icon: const Icon(Icons.check),
                    onPressed: () => _checkSecretCode(secretController.text),
                  ),
                ),
                onSubmitted: _checkSecretCode,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
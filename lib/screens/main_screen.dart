import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import '../widgets/swipe_pages.dart';
import 'levels_screen.dart';
import 'flashcards_screen.dart';
import 'reference_screen.dart';
import 'profile_screen.dart';

class MainScreen extends StatefulWidget {
  final ValueNotifier<ThemeMode> themeNotifier;

  const MainScreen({super.key, required this.themeNotifier});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  // Начинаем со Словаря (индекс 0)
  int _currentIndex = 0;

  late final List<Widget> _screens;

  // Цвета табов = цвета слайдов из онбординга
  static const List<Color> _tabColors = [
    Color(0xFF10B981), // 0. Словарь   — зелёный
    Color(0xFF3B82F6), // 1. Уроки     — синий
    Color(0xFFF59E0B), // 2. Тренировка — оранжевый
    Color(0xFF7B61FF), // 3. Профиль   — фиолетовый
  ];

  @override
  void initState() {
    super.initState();
    // ВАЖНО: Порядок экранов должен совпадать с порядком иконок внизу!
    _screens = [
      const ReferenceScreen(),   // 0. Словарь
      const FlashcardsScreen(),  // 1. Уроки (карточки)
      const LevelsScreen(),      // 2. Тренировка (тесты)
      ProfileScreen(themeNotifier: widget.themeNotifier), // 3. Профиль
    ];
  }

  @override
  Widget build(BuildContext context) {
    bool isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDark ? AppTheme.darkCanvas : AppTheme.lightCanvas,
      // SwipePages: плавные параллакс-переходы между экранами.
      // Табы и свайпы синхронизированы через _currentIndex.
      //
      // ВАЖНО: SafeArea сверху УБРАН — каждый экран (ReferenceScreen,
      // LevelsScreen и т.д.) сам использует AppBar, который автоматически
      // учитывает статус-бар. Двойная обёртка в PWA-режиме на iOS даёт
      // конфликт, из-за которого заголовки заезжают под часы.
            body: SafeArea(
        top: true,
        bottom: false,
        child: SwipePages(
          currentPage: _currentIndex,
          onPageChanged: (index) {
            if (index != _currentIndex) {
              setState(() => _currentIndex = index);
            }
          },
          pages: _screens,
        ),
      ),
      bottomNavigationBar: SafeArea(
        // top: false — не добавляем отступ сверху (он не нужен для нижнего бара)
        // bottom: true — учитываем home indicator на iPhone
        top: false,
        bottom: true,
        child: Container(
          margin: const EdgeInsets.only(left: 16, right: 16, bottom: 16),
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
          decoration: BoxDecoration(
            color: isDark ? AppTheme.darkSurface : Colors.white,
            borderRadius: BorderRadius.circular(40),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.1),
                blurRadius: 20,
                offset: const Offset(0, 10),
              )
            ],
            border: isDark ? Border.all(color: Colors.white.withOpacity(0.05)) : null,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _buildNavItem(0, Icons.menu_book_rounded, 'Словарь', isDark),
              _buildNavItem(1, Icons.style_rounded, 'Уроки', isDark),
              _buildNavItem(2, Icons.fitness_center_rounded, 'Тренировка', isDark),
              _buildNavItem(3, Icons.person_rounded, 'Профиль', isDark),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildNavItem(int index, IconData icon, String label, bool isDark) {
    bool isSelected = _currentIndex == index;
    final accent = _tabColors[index]; // ← цвет этого таба из онбординга

    return GestureDetector(
      onTap: () {
        setState(() {
          _currentIndex = index;
        });
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: isSelected ? accent.withOpacity(0.15) : Colors.transparent,
          borderRadius: BorderRadius.circular(100),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              color: isSelected ? accent : AppTheme.textGrey,
              size: 24,
            ),
            const SizedBox(height: 4),
            Text(
              label,
              style: TextStyle(
                color: isSelected ? accent : AppTheme.textGrey,
                fontSize: 11,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
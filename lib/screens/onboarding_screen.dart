import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../theme/app_theme.dart';
import 'main_screen.dart';

class OnboardingScreen extends StatefulWidget {
  final ValueNotifier<ThemeMode> themeNotifier;

  const OnboardingScreen({super.key, required this.themeNotifier});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final PageController _pageController = PageController();
  int _currentPage = 0;

  static const String _seenKey = 'onboarding_seen';

  late final List<_SlideData> _slides;

  @override
  void initState() {
    super.initState();
    _slides = [
      _SlideData(
        assetPath: 'assets/images/logo.jpg', // локальный логотип из папки assets
        color: const Color(0xFF7B61FF),
        title: 'Добро пожаловать! ',
        subtitle:
            'Приложение для изучения плана счетов Республики Беларусь.\n\n'
            'Внизу приложения есть 4 раздела: Уроки, Тренировка, Словарь и Профиль. Сейчас коротко расскажем, как каждым из них пользоваться.',
      ),
      _SlideData(
        icon: Icons.style_rounded,
        color: const Color(0xFF3B82F6),
        title: 'Уроки',
        subtitle:
            'Тренируй счета в режиме карточек:\n\n'
            '• Карточка показывает номер счёта — нажми на неё, чтобы увидеть название.\n'
            '• Свайп вправо или кнопка «Знал» — правильный ответ, влево или «Не знал» — неверный (карточка вернётся в конец колоды).\n'
            '• Закладка слева вверху добавляет счёт в «Избранное».\n'
            '• Звёздочка справа (N/4) — сколько раз подряд ты ответил правильно. 4/4 — счёт освоен.',
      ),
      _SlideData(
        icon: Icons.fitness_center_rounded,
        color: const Color(0xFFF59E0B),
        title: 'Тренировка',
        subtitle:
            'Раздел с уровнями-тестами по каждому разделу плана счетов:\n\n'
            '• Нажми на уровень — увидишь описание и сможешь начать.\n'
            '• Внутри: сопоставления, выбор правильного ответа и ввод номера счёта вручную.\n'
            '• Уровень открывает следующий, а после 5 освоенных разделов откроется «Тренировка проводок» (Дт / Кт на время).',
      ),
      _SlideData(
        icon: Icons.menu_book_rounded,
        color: const Color(0xFF10B981),
        title: 'Словарь и Профиль',
        subtitle:
            'Словарь — справочник всех счетов: поиск по номеру и названию, фильтры по разделам, детали счёта и его субсчетов.\n\n'
            'Профиль — твоя статистика: серия дней (streak), количество освоенных счетов и настройки приложения. Здесь же можно сбросить прогресс.',
      ),
    ];
  }

  Future<void> _finish() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_seenKey, true);
    if (!mounted) return;
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => MainScreen(themeNotifier: widget.themeNotifier)),
    );
  }

  bool _isLast() => _currentPage == _slides.length - 1;

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    bool isDark = Theme.of(context).brightness == Brightness.dark;
    Color textColor = isDark ? Colors.white : AppTheme.ink;

    return Scaffold(
      backgroundColor: isDark ? AppTheme.darkCanvas : AppTheme.lightCanvas,
      body: SafeArea(
        child: Column(
          children: [
            // Кнопка «Пропустить»
            Align(
              alignment: Alignment.centerRight,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                child: TextButton(
                  onPressed: _finish,
                  child: Text(
                    'Пропустить',
                    style: TextStyle(color: AppTheme.textGrey, fontWeight: FontWeight.w600),
                  ),
                ),
              ),
            ),

            Expanded(
              child: PageView.builder(
                controller: _pageController,
                itemCount: _slides.length,
                onPageChanged: (i) => setState(() => _currentPage = i),
                itemBuilder: (context, index) {
                  final slide = _slides[index];
                  return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 32),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        // Если у слайда есть локальная картинка — показываем её крупно
                        if (slide.assetPath != null)
                          Flexible(
                            child: Padding(
                              padding: const EdgeInsets.only(top: 16),
                              child: LayoutBuilder(
                                builder: (context, constraints) {
                                  double size = constraints.maxHeight.clamp(100.0, 220.0);
                                  return Container(
                                    width: size,
                                    height: size,
                                    decoration: BoxDecoration(
                                      color: Colors.white,
                                      borderRadius: BorderRadius.circular(32),
                                      boxShadow: [
                                        BoxShadow(
                                          color: slide.color.withOpacity(0.35),
                                          blurRadius: 30,
                                          offset: const Offset(0, 12),
                                        )
                                      ],
                                    ),
                                    padding: const EdgeInsets.all(16),
                                    child: ClipRRect(
                                      borderRadius: BorderRadius.circular(20),
                                      child: Image.asset(
                                        slide.assetPath!,
                                        fit: BoxFit.contain,
                                        errorBuilder: (context, error, stackTrace) => const Icon(
                                          Icons.school_rounded,
                                          size: 80,
                                          color: AppTheme.primary,
                                        ),
                                      ),
                                    ),
                                  );
                                },
                              ),
                            ),
                          )
                        else
                          Container(
                            padding: const EdgeInsets.all(20),
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                colors: [slide.color, slide.color.withOpacity(0.7)],
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                              ),
                              shape: BoxShape.circle,
                              boxShadow: [
                                BoxShadow(
                                  color: slide.color.withOpacity(0.4),
                                  blurRadius: 30,
                                  offset: const Offset(0, 12),
                                )
                              ],
                            ),
                            child: Icon(slide.icon, size: 56, color: Colors.white),
                          ),
                        const SizedBox(height: 32),
                        Text(
                          slide.title,
                          textAlign: TextAlign.center,
                          style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold, color: textColor),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          slide.subtitle,
                          textAlign: TextAlign.start,
                          style: TextStyle(
                            fontSize: 15,
                            height: 1.5,
                            color: isDark ? Colors.white70 : AppTheme.textGrey,
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),

            // Индикаторы-точки
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(_slides.length, (i) {
                bool active = i == _currentPage;
                return AnimatedContainer(
                  duration: const Duration(milliseconds: 250),
                  margin: const EdgeInsets.symmetric(horizontal: 4, vertical: 16),
                  width: active ? 24 : 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: active ? AppTheme.primary : AppTheme.textGrey.withOpacity(0.4),
                    borderRadius: BorderRadius.circular(10),
                  ),
                );
              }),
            ),

            // Кнопки «Назад» / «Далее» / «Начать»
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
              child: Row(
                children: [
                  if (_currentPage > 0)
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => _pageController.previousPage(
                          duration: const Duration(milliseconds: 300),
                          curve: Curves.easeInOut,
                        ),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppTheme.textGrey,
                          side: BorderSide(color: AppTheme.textGrey.withOpacity(0.4)),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(100)),
                          padding: const EdgeInsets.symmetric(vertical: 16),
                        ),
                        child: const Text('Назад', style: TextStyle(fontWeight: FontWeight.bold)),
                      ),
                    )
                  else
                    const Spacer(),
                  const SizedBox(width: 12),
                  Expanded(
                    flex: 2,
                    child: ElevatedButton(
                      onPressed: () {
                        if (_isLast()) {
                          _finish();
                        } else {
                          _pageController.nextPage(
                            duration: const Duration(milliseconds: 300),
                            curve: Curves.easeInOut,
                          );
                        }
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.primary,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(100)),
                        padding: const EdgeInsets.symmetric(vertical: 16),
                      ),
                      child: Text(
                        _isLast() ? 'Начать обучение ' : 'Далее',
                        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SlideData {
  final IconData? icon;
  final String? assetPath; // путь к локальной картинке в assets
  final Color color;
  final String title;
  final String subtitle;

  _SlideData({this.icon, this.assetPath, required this.color, required this.title, required this.subtitle});
}
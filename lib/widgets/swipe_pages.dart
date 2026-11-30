import 'package:flutter/material.dart';

/// Универсальный виджет горизонтальных свайп-страниц с плавными
/// параллакс-переходами.
///
/// Синхронизируется с внешним состоянием через [currentPage] (табы)
/// и сообщает о свайпах наружу через [onPageChanged].
class SwipePages extends StatefulWidget {
  final int currentPage;
  final ValueChanged<int> onPageChanged;
  final List<Widget> pages;

  /// Сила параллакса: во сколько раз фоновая страница смещается
  /// медленнее основной (меньше значение — сильнее эффект).
  final double parallaxFactor;

  const SwipePages({
    super.key,
    required this.currentPage,
    required this.onPageChanged,
    required this.pages,
    this.parallaxFactor = 3.0,
  });

  @override
  State<SwipePages> createState() => _SwipePagesState();
}

class _SwipePagesState extends State<SwipePages> {
  late final PageController _controller;

  // Позиция страницы для параллакса (обновляется только во время свайпа,
  // без setState — перерисовку обеспечивает AnimatedBuilder контроллера).
  double _pageOffset = 0.0;

  @override
  void initState() {
    super.initState();
    _controller = PageController(initialPage: widget.currentPage);
    _pageOffset = widget.currentPage.toDouble();
    _controller.addListener(_onScroll);
  }

  @override
  void didUpdateWidget(covariant SwipePages oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Тап по нижнему табу: плавно перематываем к нужной странице.
    // ВАЖНО: сравниваем округлённое текущее положение, а не точное
    // дробное (_controller.page во время анимации может быть, например,
    // 0.97 вместо 1.0 — из-за этого промотка пропускалась и вкладки
    // «рассинхронивались» с табами).
    if (widget.currentPage != oldWidget.currentPage && _controller.hasClients) {
      final nearest = (_controller.page ?? _pageOffset).round();
      if (nearest != widget.currentPage) {
        _controller.animateToPage(
          widget.currentPage,
          duration: const Duration(milliseconds: 420),
          curve: Curves.easeOutCubic,
        );
      }
    }
  }

  void _onScroll() {
    if (_controller.page != null) {
      _pageOffset = _controller.page!;
    }
  }

  @override
  void dispose() {
    _controller.removeListener(_onScroll);
    _controller.dispose();
    super.dispose();
  }

  /// Параллакс-обёртка: каждый слой страницы смещается со своей скоростью,
  /// создавая эффект глубины при переходе между экранами.
  Widget _buildParallaxPage(int index, Widget child) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final delta = _pageOffset - index; // 0 когда страница активна
        final clamped = delta.clamp(-1.0, 1.0);
        final width = MediaQuery.of(context).size.width;

        return ClipRect(
          child: Stack(
            fit: StackFit.expand,
            children: [
              // Дальний фон: двигается заметно медленнее переднего плана.
              Transform.translate(
                offset: Offset(clamped * width / widget.parallaxFactor, 0),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        _tints[index % _tints.length].withValues(alpha: 0.16),
                        Colors.transparent,
                      ],
                    ),
                  ),
                ),
              ),
              // Передний план: контент страницы + лёгкий обратный параллакс.
              Transform.translate(
                offset: Offset(clamped * width * 0.08, 0),
                child: Opacity(
                  opacity: (1.0 - clamped.abs() * 0.55).clamp(0.4, 1.0),
                  child: child,
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    // Никакого индикатора-шкалы внизу не рисуем: навигация идёт
    // через табы и свайпы. Страницы занимают всю высоту.
    return PageView.builder(
      controller: _controller,
      itemCount: widget.pages.length,
      physics: const BouncingScrollPhysics(),
      onPageChanged: widget.onPageChanged,
      itemBuilder: (context, index) {
        return _buildParallaxPage(index, widget.pages[index]);
      },
    );
  }
}

/// Вспомогательные акцентные цвета слоёв параллакса (по числу страниц).
const List<Color> _tints = [
  Color(0xFF7B61FF), // фиолетовый
  Color(0xFFFF9500), // оранжевый
  Color(0xFF34C759), // зелёный
  Color(0xFF00C7BE), // бирюзовый
];
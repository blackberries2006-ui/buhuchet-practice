import 'dart:math';

import 'package:flutter/material.dart';

/// Конфетти, запускаемое поверх экрана после успешного прохождения этапа.
///
/// Цвета подбираются под раздел (см. `sections_data.dart`):
/// базовый цвет раздела + его светлые/тёмные оттенки и акцент приложения,
/// чтобы анимация выглядела тематически для каждого раздела.
class ConfettiBurst extends StatefulWidget {
  final Color baseColor;
  final Duration duration;

  const ConfettiBurst({
    super.key,
    required this.baseColor,
    this.duration = const Duration(milliseconds: 4500), // ← было 2600ms, стало 4500ms
  });

  /// Показывает конфетти поверх текущего экрана на [duration].
  static void show(
    BuildContext context, {
    required Color sectionColor,
    Duration duration = const Duration(milliseconds: 4500), // ← было 2600ms
  }) {
    if (!context.mounted) return;
    final overlay = Overlay.of(context);
    late OverlayEntry entry;
    entry = OverlayEntry(
      // IgnorePointer — чтобы конфетти не мешало нажимать кнопки диалога.
      builder: (_) => IgnorePointer(
        child: ConfettiBurst(baseColor: sectionColor, duration: duration),
      ),
    );
    overlay.insert(entry);
    Future.delayed(duration, () {
      if (entry.mounted) entry.remove();
    });
  }

  @override
  State<ConfettiBurst> createState() => _ConfettiBurstState();
}

class _ConfettiBurstState extends State<ConfettiBurst>
    with SingleTickerProviderStateMixin {
  static final Random _rng = Random();

  late final AnimationController _controller;
  late final List<_Particle> _particles;

  /// Палитра конфетти: цвета, соответствующие разделу.
  late final List<Color> _palette;

  @override
  void initState() {
    super.initState();
    final base = widget.baseColor;
    _palette = <Color>[
      base,
      Color.lerp(base, Colors.white, 0.35)!,
      Color.lerp(base, Colors.white, 0.65)!,
      Color.lerp(base, Colors.black, 0.25)!,
      const Color(0xFF7B61FF), // фирменный акцент приложения
      const Color(0xFFFFD54F), // «золотой» праздничный акцент
    ];

    _particles = List.generate(120, (_) => _Particle.random(_rng, _palette)); // ← было 90, стало 120

    _controller = AnimationController(vsync: this, duration: widget.duration)
      ..forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        return CustomPaint(
          size: Size.infinite,
          painter: _ConfettiPainter(
            particles: _particles,
            progress: _controller.value,
          ),
        );
      },
    );
  }
}

class _Particle {
  final double x; // стартовая позиция по X (0..1)
  final double fallDistance; // доля высоты экрана
  final double delay; // задержка старта (0..0.25)
  final double speedFactor; // индивидуальная скорость падения
  final double driftX; // боковой дрейф (доля ширины)
  final double size;
  final double rotation; // общий угол поворота за жизнь
  final bool isCircle;
  final Color color;

  _Particle._({
    required this.x,
    required this.fallDistance,
    required this.delay,
    required this.speedFactor,
    required this.driftX,
    required this.size,
    required this.rotation,
    required this.isCircle,
    required this.color,
  });

  factory _Particle.random(Random rng, List<Color> palette) {
    return _Particle._(
      x: rng.nextDouble(),
      fallDistance: 1.2 + rng.nextDouble() * 0.5, // ← было 0.9, стало 1.2 (медленнее падают)
      delay: rng.nextDouble() * 0.3, // ← было 0.25, стало 0.3 (больше разброс)
      speedFactor: 0.5 + rng.nextDouble() * 0.4, // ← было 0.7-1.3, стало 0.5-0.9 (медленнее)
      driftX: (rng.nextDouble() - 0.5) * 0.4, // ← было 0.3, стало 0.4 (больше дрейф)
      size: 8 + rng.nextDouble() * 10, // ← было 6-14, стало 8-18 (крупнее)
      rotation: (rng.nextDouble() - 0.5) * 10,
      isCircle: rng.nextBool(),
      color: palette[rng.nextInt(palette.length)],
    );
  }
}

class _ConfettiPainter extends CustomPainter {
  final List<_Particle> particles;
  final double progress; // 0..1

  _ConfettiPainter({required this.particles, required this.progress});

  @override
  void paint(Canvas canvas, Size size) {
    for (final p in particles) {
      // Прогресс жизни отдельной частицы с учётом задержки.
      final lifeSpan = 1.0 - p.delay;
      final t = ((progress - p.delay) / lifeSpan).clamp(0.0, 1.0);
      if (t <= 0) continue;

      final eased = Curves.easeOutQuad.transform(t * p.speedFactor).clamp(0.0, 1.0);
      final dy = eased * p.fallDistance * size.height;
      final dx = p.x * size.width + p.driftX * size.width * eased;
      final angle = p.rotation * pi * t;

      // Плавное затухание в конце анимации.
      final alpha = (1.0 - t * t).clamp(0.0, 1.0);
      final paint = Paint()
        ..color = p.color.withOpacity(alpha); // ← было withValues, стало withOpacity (совместимость)

      canvas.save();
      canvas.translate(dx, dy - p.size);
      canvas.rotate(angle);
      if (p.isCircle) {
        canvas.drawCircle(Offset.zero, p.size / 2, paint);
      } else {
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(
              center: Offset.zero,
              width: p.size,
              height: p.size * 0.6,
            ),
            const Radius.circular(2),
          ),
          paint,
        );
      }
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant _ConfettiPainter oldDelegate) =>
      oldDelegate.progress != progress;
}
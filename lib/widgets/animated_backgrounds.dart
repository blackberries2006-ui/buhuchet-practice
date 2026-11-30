import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../services/settings_manager.dart';

/// Миксин для анимированных фонов: сам подписывается на тумблер в
/// настройках. При выключении — останавливает AnimationController и
/// полностью убирает отрисовку (SizedBox.shrink), так что на экране
/// не остаётся НИ ОДНОГО пикселя эффекта — только родной цвет Scaffold.
mixin BackgroundToggleState<T extends StatefulWidget> on State<T> {
  @override
  void initState() {
    super.initState();
    SettingsManager.notifier.addListener(_onBgSettingChanged);
  }

  @override
  void dispose() {
    SettingsManager.notifier.removeListener(_onBgSettingChanged);
    super.dispose();
  }

  void _onBgSettingChanged() {
    if (!mounted) return;
    // Явно останавливаем контроллер до перерисовки — тикер засыпает сразу.
    onToggleChanged(SettingsManager.animatedBackgrounds);
    setState(() {});
  }

  /// Реализует каждый фон: stop()/repeat() своего контроллера.
  void onToggleChanged(bool enabled);

  bool get bgEnabled => SettingsManager.animatedBackgrounds;
}

// ─────────────────────────────────────────────────────────────────────
// Обёртка: показывает анимированный фон только если он включён
// в настройках. При выключении возвращает ПОЛНОСТЬЮ пустое место —
// без градиента, без подложки, без прозрачных слоёв.
// ─────────────────────────────────────────────────────────────────────
class OptionalBackground extends StatelessWidget {
  final Widget background;
  final Widget child;

  const OptionalBackground({
    super.key,
    required this.background,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: SettingsManager.notifier,
      builder: (context, enabled, _) {
        if (!enabled) {
          // Ничего не рисуем поверх контента — чистый фон Scaffold.
          return Positioned.fill(child: child);
        }
        return Stack(
          fit: StackFit.expand,
          children: [background, Positioned.fill(child: child)],
        );
      },
    );
  }
}

// ─────────────────────────────────────────────────────────────────────
// Анимированные фоны для экранов приложения.
// Каждый — самодостаточный виджет-обёртка: кладите контент в child
// или оборачивайте Scaffold body: Background(child: ВашКонтент).
// Все фоны работают в light/dark темах и щадят батарею
// (CustomPainter + один тикер, без перестройки всего дерева).
// ─────────────────────────────────────────────────────────────────────

/// 1. «ЖИВОЙ ГРАДИЕНТ» — дышащий переливающийся фон.
/// Идеален для ПРОФИЛЯ: медленные цветные пятна плавают друг за другом,
/// эффект «aurora / северное сияние».
class AuroraBackground extends StatefulWidget {
  final List<Color> colors;
  final Widget? child;
  final double intensity; // 0.2..1.0 — насыщенность пятен

  const AuroraBackground({
    super.key,
    required this.colors,
    this.child,
    this.intensity = 0.65,
  });

  @override
  State<AuroraBackground> createState() => _AuroraBackgroundState();
}

class _AuroraBackgroundState extends State<AuroraBackground>
    with
        SingleTickerProviderStateMixin,
        BackgroundToggleState<AuroraBackground> {
  late final AnimationController _c;

  @override
  void initState() {
    super.initState();
    _c = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 14),
    );
    if (bgEnabled) _c.repeat();
  }

  @override
  void onToggleChanged(bool enabled) {
    if (enabled) {
      if (!_c.isAnimating) _c.repeat();
    } else {
      _c.stop();
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Фон выключен — НЕ РИСУЕМ НИЧЕГО (ни градиента, ни подложки).
    if (!bgEnabled) return widget.child ?? const SizedBox.shrink();
    return AnimatedBuilder(
      animation: _c,
      builder: (context, child) => CustomPaint(
        painter: _AuroraPainter(
          t: _c.value,
          colors: widget.colors,
          intensity: widget.intensity,
        ),
        child: child,
      ),
      child: widget.child,
    );
  }
}

class _AuroraPainter extends CustomPainter {
  final double t;
  final List<Color> colors;
  final double intensity;

  _AuroraPainter({
    required this.t,
    required this.colors,
    required this.intensity,
  });

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(
      Offset.zero & size,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            colors[0].withOpacity(0.35 * intensity),
            colors.length > 1
                ? colors[1].withOpacity(0.25 * intensity)
                : colors[0].withOpacity(0.2 * intensity),
          ],
        ).createShader(Offset.zero & size),
    );

    for (int i = 0; i < colors.length; i++) {
      final phase = t * 2 * math.pi + i * 2.1;
      final dx = 0.5 + 0.42 * math.sin(phase * (0.7 + i * 0.15));
      final dy = 0.5 + 0.42 * math.cos(phase * (0.5 + i * 0.2) + i);
      final r = size.shortestSide * (0.45 + 0.18 * math.sin(phase * 1.3));
      final center = Offset(dx * size.width, dy * size.height);

      canvas.drawCircle(
        center,
        r,
        Paint()
          ..shader = RadialGradient(
            colors: [
              colors[i % colors.length].withOpacity(0.30 * intensity),
              colors[i % colors.length].withOpacity(0.0),
            ],
          ).createShader(Rect.fromCircle(center: center, radius: r)),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _AuroraPainter old) => old.t != t;
}

/// 2. «ЧАСТИЦЫ-СОЕДИНЕНИЯ» — летают точки, между близкими тянутся линии.
/// Идеален для ТРЕНИРОВКИ: ассоциация с нейронными связями/проводками Дт-Кт.
class ParticlesBackground extends StatefulWidget {
  final Color particleColor;
  final int count;
  final double maxDistance; // дистанция, на которой рисуются связи
  final Widget? child;

  const ParticlesBackground({
    super.key,
    this.particleColor = const Color(0xFF7B61FF),
    this.count = 26,
    this.maxDistance = 130,
    this.child,
  });

  @override
  State<ParticlesBackground> createState() => _ParticlesBackgroundState();
}

class _ParticlesBackgroundState extends State<ParticlesBackground>
    with
        SingleTickerProviderStateMixin,
        BackgroundToggleState<ParticlesBackground> {
  late final AnimationController _c;
  late final List<_Particle> _particles;
  final math.Random _rnd = math.Random(42);

  @override
  void initState() {
    super.initState();
    _particles = List.generate(widget.count, (_) => _Particle.random(_rnd));
    _c = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 1),
    );
    if (bgEnabled) _c.repeat();
  }

  @override
  void onToggleChanged(bool enabled) {
    if (enabled) {
      if (!_c.isAnimating) _c.repeat();
    } else {
      _c.stop();
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!bgEnabled) return widget.child ?? const SizedBox.shrink();
    return AnimatedBuilder(
      animation: _c,
      builder: (context, child) => CustomPaint(
        painter: _ParticlesPainter(
          particles: _particles,
          t: _c.value,
          color: widget.particleColor,
          maxDistance: widget.maxDistance,
        ),
        child: child,
      ),
      child: widget.child,
    );
  }
}

class _Particle {
  final double x, y; // стартовая позиция в долях 0..1
  final double vx, vy; // амплитуда парения
  final double r; // радиус
  _Particle.random(math.Random rnd)
      : x = rnd.nextDouble(),
        y = rnd.nextDouble(),
        vx = (rnd.nextDouble() - 0.5) * 0.06,
        vy = (rnd.nextDouble() - 0.5) * 0.06,
        r = 1.5 + rnd.nextDouble() * 2.5;
}

class _ParticlesPainter extends CustomPainter {
  final List<_Particle> particles;
  final double t;
  final Color color;
  final double maxDistance;

  _ParticlesPainter({
    required this.particles,
    required this.t,
    required this.color,
    required this.maxDistance,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final points = <Offset>[];
    for (final p in particles) {
      // sin/cos дают бесшовное «парение» без рывков на цикле.
      final px =
          ((p.x + math.sin(t * 2 * math.pi + p.y * 9) * p.vx.abs()) % 1.0) *
              size.width;
      final py =
          ((p.y + math.cos(t * 2 * math.pi + p.x * 7) * p.vy.abs()) % 1.0) *
              size.height;
      points.add(Offset(px, py));
    }

    // Связи между близкими частицами.
    final linePaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.7;
    for (int i = 0; i < points.length; i++) {
      for (int j = i + 1; j < points.length; j++) {
        final d = (points[i] - points[j]).distance;
        if (d < maxDistance) {
          linePaint.color = color.withOpacity((1 - d / maxDistance) * 0.25);
          canvas.drawLine(points[i], points[j], linePaint);
        }
      }
    }

    // Сами частицы с лёгким мерцанием.
    final dotPaint = Paint()..color = color;
    for (int i = 0; i < points.length; i++) {
      final twinkle = 0.35 + 0.3 * math.sin(t * 2 * math.pi * 3 + i * 1.7);
      dotPaint.color = color.withOpacity(twinkle);
      canvas.drawCircle(points[i], particles[i].r, dotPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _ParticlesPainter old) => old.t != t;
}

/// 3. «ЛЕВИТИРУЮЩИЕ СИМВОЛЫ» — полупрозрачные значки темы медленно
/// всплывают вверх и растворяются. Идеально для УРОКОВ: ₽, %, Σ, Дт, Кт.
class FloatingSymbolsBackground extends StatefulWidget {
  final List<String> symbols;
  final Color color;
  final Widget? child;

  const FloatingSymbolsBackground({
    super.key,
    this.symbols = const ['₽', '%', 'Σ', '№', 'Дт', 'Кт', '=', '∑'],
    this.color = const Color(0xFF7B61FF),
    this.child,
  });

  @override
  State<FloatingSymbolsBackground> createState() =>
      _FloatingSymbolsBackgroundState();
}

class _FloatingSymbolsBackgroundState
    extends State<FloatingSymbolsBackground>
    with
        SingleTickerProviderStateMixin,
        BackgroundToggleState<FloatingSymbolsBackground> {
  late final AnimationController _c;
  late final List<_FloatingSymbol> _items;
  final math.Random _rnd = math.Random(7);

  @override
  void initState() {
    super.initState();
    _items = List.generate(14, (i) {
      return _FloatingSymbol(
        symbol: widget.symbols[i % widget.symbols.length],
        xFraction: _rnd.nextDouble(),
        startDelay: _rnd.nextDouble(),
        speed: 0.12 + _rnd.nextDouble() * 0.2,
        fontSize: 14 + _rnd.nextDouble() * 26,
        wobbleAmp: 10 + _rnd.nextDouble() * 24,
        wobbleFreq: 1 + _rnd.nextDouble() * 2,
      );
    });
    _c = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 9),
    );
    if (bgEnabled) _c.repeat();
  }

  @override
  void onToggleChanged(bool enabled) {
    if (enabled) {
      if (!_c.isAnimating) _c.repeat();
    } else {
      _c.stop();
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!bgEnabled) return widget.child ?? const SizedBox.shrink();
    return AnimatedBuilder(
      animation: _c,
      builder: (context, child) => CustomPaint(
        painter: _FloatingSymbolsPainter(
            items: _items, t: _c.value, color: widget.color),
        child: child,
      ),
      child: widget.child,
    );
  }
}

class _FloatingSymbol {
  final String symbol;
  final double xFraction, startDelay, speed, fontSize, wobbleAmp, wobbleFreq;
  _FloatingSymbol({
    required this.symbol,
    required this.xFraction,
    required this.startDelay,
    required this.speed,
    required this.fontSize,
    required this.wobbleAmp,
    required this.wobbleFreq,
  });
}

class _FloatingSymbolsPainter extends CustomPainter {
  final List<_FloatingSymbol> items;
  final double t;
  final Color color;

  _FloatingSymbolsPainter({
    required this.items,
    required this.t,
    required this.color,
  });

  @override
  void paint(Canvas canvas, Size size) {
    for (final s in items) {
      // progress 0..1 — путь снизу вверх, зацикленный со сдвигом фазы.
      final p = (t * s.speed * 4 + s.startDelay) % 1.0;
      final y = size.height * (1.1 - p * 1.25);
      final x = s.xFraction * size.width +
          math.sin(p * 2 * math.pi * s.wobbleFreq) * s.wobbleAmp;

      // Растворение у краёв.
      final fade = math.min(1.0, math.min(p * 4, (1 - p) * 4)).clamp(0.0, 1.0);
      final alpha = 0.16 * fade;
      if (alpha <= 0.01) continue;

      final tp = TextPainter(
        text: TextSpan(
          text: s.symbol,
          style: TextStyle(
            color: color.withOpacity(alpha),
            fontSize: s.fontSize,
            fontWeight: FontWeight.bold,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(x, y));
    }
  }

  @override
  bool shouldRepaint(covariant _FloatingSymbolsPainter old) => old.t != t;
}

/// 4. «ВОЛНЫ» — две набегающие синусоидальные полосы внизу экрана.
/// Универсальный спокойный фон; ложится под водяную тематику прогресса.
class WavesBackground extends StatefulWidget {
  final Color color;
  final Widget? child;

  const WavesBackground({
    super.key,
    this.color = const Color(0xFF4FC3F7),
    this.child,
  });

  @override
  State<WavesBackground> createState() => _WavesBackgroundState();
}

class _WavesBackgroundState extends State<WavesBackground>
    with
        SingleTickerProviderStateMixin,
        BackgroundToggleState<WavesBackground> {
  late final AnimationController _c;

  @override
  void initState() {
    super.initState();
    _c = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 7),
    );
    if (bgEnabled) _c.repeat();
  }

  @override
  void onToggleChanged(bool enabled) {
    if (enabled) {
      if (!_c.isAnimating) _c.repeat();
    } else {
      _c.stop();
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!bgEnabled) return widget.child ?? const SizedBox.shrink();
    return AnimatedBuilder(
      animation: _c,
      builder: (context, child) => CustomPaint(
        painter: _WavesPainter(t: _c.value, color: widget.color),
        child: child,
      ),
      child: widget.child,
    );
  }
}

class _WavesPainter extends CustomPainter {
  final double t;
  final Color color;

  _WavesPainter({required this.t, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final waveH = size.height * 0.16;
    final baseY = size.height - waveH * 0.4;

    for (int layer = 0; layer < 2; layer++) {
      final path = Path();
      final amp = waveH * (layer == 0 ? 0.5 : 0.32);
      final speed = (layer == 0 ? 1.0 : 1.6) * 2 * math.pi;
      final freq = layer == 0 ? 1.6 : 2.3;
      final offset = t * speed + layer * 1.4;

      path.moveTo(0, size.height);
      const steps = 60;
      for (int i = 0; i <= steps; i++) {
        final x = size.width * i / steps;
        final y = baseY +
            math.sin(offset + (i / steps) * 2 * math.pi * freq) * amp;
        path.lineTo(x, y);
      }
      path
        ..lineTo(size.width, size.height)
        ..close();

      canvas.drawPath(
        path,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              color.withOpacity(layer == 0 ? 0.14 : 0.08),
              color.withOpacity(0.0),
            ],
          ).createShader(
              Rect.fromLTRB(0, baseY - amp, size.width, size.height)),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _WavesPainter old) => old.t != t;
}

/// 5. «ЗВЁЗДНОЕ ПОЛЕ» — медленное мерцание звёзд + редкие падающие.
/// Атмосферный фон для СЛОВАРЯ/РЕФЕРЕНСА («ночная бухгалтерия»).
class StarfieldBackground extends StatefulWidget {
  final Color starColor;
  final int count;
  final Widget? child;

  const StarfieldBackground({
    super.key,
    this.starColor = Colors.white,
    this.count = 46,
    this.child,
  });

  @override
  State<StarfieldBackground> createState() => _StarfieldBackgroundState();
}

class _StarfieldBackgroundState extends State<StarfieldBackground>
    with
        SingleTickerProviderStateMixin,
        BackgroundToggleState<StarfieldBackground> {
  late final AnimationController _c;
  late final List<_Star> _stars;
  final math.Random _rnd = math.Random(1234);

  @override
  void initState() {
    super.initState();
    _stars = List.generate(
      widget.count,
      (_) => _Star(
        x: _rnd.nextDouble(),
        y: _rnd.nextDouble(),
        r: 0.6 + _rnd.nextDouble() * 1.6,
        phase: _rnd.nextDouble() * 2 * math.pi,
        twinkleSpeed: 1 + _rnd.nextDouble() * 3,
      ),
    );
    _c = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 10),
    );
    if (bgEnabled) _c.repeat();
  }

  @override
  void onToggleChanged(bool enabled) {
    if (enabled) {
      if (!_c.isAnimating) _c.repeat();
    } else {
      _c.stop();
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!bgEnabled) return widget.child ?? const SizedBox.shrink();
    return AnimatedBuilder(
      animation: _c,
      builder: (context, child) => CustomPaint(
        painter: _StarfieldPainter(
            stars: _stars, t: _c.value, color: widget.starColor),
        child: child,
      ),
      child: widget.child,
    );
  }
}

class _Star {
  final double x, y, r, phase, twinkleSpeed;
  _Star({
    required this.x,
    required this.y,
    required this.r,
    required this.phase,
    required this.twinkleSpeed,
  });
}

class _StarfieldPainter extends CustomPainter {
  final List<_Star> stars;
  final double t;
  final Color color;

  _StarfieldPainter({
    required this.stars,
    required this.t,
    required this.color,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = color;
    for (final s in stars) {
      final tw = 0.25 +
          0.55 *
              (0.5 + 0.5 * math.sin(t * 2 * math.pi * s.twinkleSpeed + s.phase));
      paint.color = color.withOpacity(tw * 0.5);
      canvas.drawCircle(
          Offset(s.x * size.width, s.y * size.height), s.r, paint);
    }

    // Одна падающая звезда на цикл.
    final meteorP = t % 1.0;
    if (meteorP < 0.28) {
      final q = meteorP / 0.28;
      final start = Offset(size.width * 0.72, size.height * 0.08);
      final end = start + Offset(-size.width * 0.35, size.height * 0.3) * q;
      final grad = LinearGradient(
        begin: Alignment.centerRight,
        end: Alignment.centerLeft,
        colors: [color.withOpacity(0.7 * (1 - q)), color.withOpacity(0)],
      );
      canvas.drawLine(
        end,
        end + const Offset(46, -26),
        Paint()
          ..shader = grad
              .createShader(Rect.fromPoints(end, end + const Offset(46, -26)))
          ..strokeWidth = 1.6
          ..strokeCap = StrokeCap.round,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _StarfieldPainter old) => old.t != t;
}

/// 6. «ПУЛЬС» — концентрические круги расходятся от центра, как эхо.
/// Для карточек/заголовков профиля или кнопки «продолжить обучение».
class PulseRingsBackground extends StatefulWidget {
  final Color color;
  final int rings;
  final Widget? child;

  const PulseRingsBackground({
    super.key,
    this.color = const Color(0xFF7B61FF),
    this.rings = 3,
    this.child,
  });

  @override
  State<PulseRingsBackground> createState() => _PulseRingsBackgroundState();
}

class _PulseRingsBackgroundState extends State<PulseRingsBackground>
    with
        SingleTickerProviderStateMixin,
        BackgroundToggleState<PulseRingsBackground> {
  late final AnimationController _c;

  @override
  void initState() {
    super.initState();
    _c = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 4),
    );
    if (bgEnabled) _c.repeat();
  }

  @override
  void onToggleChanged(bool enabled) {
    if (enabled) {
      if (!_c.isAnimating) _c.repeat();
    } else {
      _c.stop();
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!bgEnabled) return widget.child ?? const SizedBox.shrink();
    return AnimatedBuilder(
      animation: _c,
      builder: (context, child) => CustomPaint(
        painter: _PulsePainter(
            t: _c.value, color: widget.color, rings: widget.rings),
        child: child,
      ),
      child: widget.child,
    );
  }
}

class _PulsePainter extends CustomPainter {
  final double t;
  final Color color;
  final int rings;

  _PulsePainter({required this.t, required this.color, required this.rings});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final maxR = size.longestSide * 0.62;
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4;

    for (int i = 0; i < rings; i++) {
      final p = (t + i / rings) % 1.0;
      paint.color = color.withOpacity(0.28 * (1 - p));
      canvas.drawCircle(center, maxR * p, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _PulsePainter old) => old.t != t;
}
import 'dart:math' as math;
import 'package:flutter/material.dart';

/// Горизонтальный «водяной» индикатор: широкая колба-таблетка, которая
/// заполняется жидкостью слева направо. Волны бегут по вертикальной
/// границе воды, как в стакане, положенном на бок.
class HorizontalWaterGauge extends StatefulWidget {
  final double value; // 0.0 .. 1.0
  final double height;
  final Color waterColor;
  final Color? waterColorDeep;
  final Duration fillDuration;

  const HorizontalWaterGauge({
    super.key,
    required this.value,
    this.height = 34,
    this.waterColor = const Color(0xFF4FC3F7),
    this.waterColorDeep,
    this.fillDuration = const Duration(milliseconds: 1200),
  });

  @override
  State<HorizontalWaterGauge> createState() => _HorizontalWaterGaugeState();
}

class _HorizontalWaterGaugeState extends State<HorizontalWaterGauge>
    with TickerProviderStateMixin {
  late final AnimationController _waveController;
  late final AnimationController _fillController;

  double _fromLevel = 0.0;
  double _currentLevel = 0.0;

  @override
  void initState() {
    super.initState();
    _waveController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2400),
    )..repeat();

    _fillController = AnimationController(
      vsync: this,
      duration: widget.fillDuration,
    );
    _fromLevel = 0.0;
    _currentLevel = 0.0;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _fillController.forward(from: 0.0);
    });
  }

  @override
  void didUpdateWidget(covariant HorizontalWaterGauge oldWidget) {
    super.didUpdateWidget(oldWidget);
    if ((oldWidget.value - widget.value).abs() > 0.001) {
      _fillController.stop();
      _fromLevel = _currentLevel;
      _fillController.duration = const Duration(milliseconds: 800);
      Future.delayed(Duration.zero, () {
        if (mounted && !_fillController.isAnimating) {
          _fillController.forward(from: 0.0);
        }
      });
    }
  }

  @override
  void dispose() {
    _waveController.dispose();
    _fillController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: Listenable.merge([_waveController, _fillController]),
      builder: (context, _) {
        final t = Curves.easeOutCubic.transform(_fillController.value);
        _currentLevel =
            _fromLevel + (widget.value.clamp(0.0, 1.0) - _fromLevel) * t;

        return SizedBox(
          height: widget.height,
          child: CustomPaint(
            size: Size.infinite,
            painter: _HorizontalWaterPainter(
              level: _currentLevel,
              wavePhase: _waveController.value * 2 * math.pi,
              waterColor: widget.waterColor,
              waterColorDeep:
                  widget.waterColorDeep ?? _deepen(widget.waterColor),
            ),
          ),
        );
      },
    );
  }

  static Color _deepen(Color c) {
    return Color.fromARGB(
      c.alpha,
      (c.red * 0.55).round(),
      (c.green * 0.65).round(),
      (c.blue * 0.9).round(),
    );
  }
}

class _HorizontalWaterPainter extends CustomPainter {
  final double level;
  final double wavePhase;
  final Color waterColor;
  final Color waterColorDeep;

  _HorizontalWaterPainter({
    required this.level,
    required this.wavePhase,
    required this.waterColor,
    required this.waterColorDeep,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final radius = Radius.circular(size.height / 2);
    final rect = Offset.zero & size;

    // Пустая колба-фон.
    canvas.drawRRect(
      RRect.fromRectAndRadius(rect, radius),
      Paint()..color = waterColor.withOpacity(0.10),
    );

    if (level > 0.001) {
      canvas.save();
      canvas.clipRRect(RRect.fromRectAndRadius(rect, radius));

      final surfaceX = size.width * level;

      // Задняя волна (светлее, в противофазе).
      final backPath =
          _wavePath(size, surfaceX + 3, wavePhase - 1.2, size.height * 0.14);
      canvas.drawPath(backPath, Paint()..color = waterColor.withOpacity(0.45));

      // Передняя волна + градиент толщи воды (слева темнее).
      final frontPath = _wavePath(size, surfaceX, wavePhase, size.height * 0.11);
      canvas.drawPath(
        frontPath,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.centerLeft,
            end: Alignment.centerRight,
            colors: [waterColorDeep, waterColor],
          ).createShader(rect),
      );

      // Вертикальный блик у поверхности воды.
      canvas.drawLine(
        Offset(surfaceX - 2, size.height * 0.22),
        Offset(surfaceX - 2, size.height * 0.5),
        Paint()
          ..color = Colors.white.withOpacity(0.5)
          ..strokeWidth = 2
          ..strokeCap = StrokeCap.round,
      );

      canvas.restore();
    }

    // Ободок колбы.
    canvas.drawRRect(
      RRect.fromRectAndRadius(rect, radius),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = waterColor.withOpacity(0.55),
    );
  }

  Path _wavePath(Size size, double surfaceX, double phase, double amp) {
    final path = Path();
    const steps = 36;
    path.moveTo(0, 0);
    for (int i = 0; i <= steps; i++) {
      final y = size.height * i / steps;
      final x = surfaceX + math.sin(phase + (i / steps) * 2 * math.pi * 2) * amp;
      path.lineTo(x, y);
    }
    path
      ..lineTo(0, size.height)
      ..close();
    return path;
  }

  @override
  bool shouldRepaint(covariant _HorizontalWaterPainter old) =>
      old.level != level || old.wavePhase != wavePhase;
}

/// «Водяной» счётчик прогресса: круглая колба наполняется жидкостью снизу
/// вверх с волнами на поверхности. Значение [value] (0.0..1.0) анимируется
/// плавно — уровень поднимается вместе с рябью.
class WaterGauge extends StatefulWidget {
  final double value; // 0.0 .. 1.0
  final double size;
  final Color waterColor;
  final Color? waterColorDeep;
  final String? label; // текст внутри колбы (например "7 из 9")
  final Duration fillDuration;

  const WaterGauge({
    super.key,
    required this.value,
    this.size = 92,
    this.waterColor = const Color(0xFF4FC3F7),
    this.waterColorDeep,
    this.label,
    this.fillDuration = const Duration(milliseconds: 1100),
  });

  @override
  State<WaterGauge> createState() => _WaterGaugeState();
}

class _WaterGaugeState extends State<WaterGauge> with TickerProviderStateMixin {
  late final AnimationController _waveController;
  late final AnimationController _fillController;

  double _fromLevel = 0.0;
  double _currentLevel = 0.0;

  @override
  void initState() {
    super.initState();
    _waveController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2600),
    )..repeat();

    _fillController = AnimationController(
      vsync: this,
      duration: widget.fillDuration,
    );
    _fromLevel = 0.0;
    _currentLevel = 0.0;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _fillController.forward(from: 0.0);
    });
  }

  @override
  void didUpdateWidget(covariant WaterGauge oldWidget) {
    super.didUpdateWidget(oldWidget);
    if ((oldWidget.value - widget.value).abs() > 0.001) {
      _fillController.stop();
      _fromLevel = _currentLevel;
      _fillController.duration = const Duration(milliseconds: 800);
      Future.delayed(Duration.zero, () {
        if (mounted && !_fillController.isAnimating) {
          _fillController.forward(from: 0.0);
        }
      });
    }
  }

  @override
  void dispose() {
    _waveController.dispose();
    _fillController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: Listenable.merge([_waveController, _fillController]),
      builder: (context, _) {
        final t = Curves.easeOutCubic.transform(_fillController.value);
        _currentLevel =
            _fromLevel + (widget.value.clamp(0.0, 1.0) - _fromLevel) * t;

        return SizedBox(
          width: widget.size,
          height: widget.size,
          child: CustomPaint(
            painter: _WaterGaugePainter(
              level: _currentLevel,
              wavePhase: _waveController.value * 2 * math.pi,
              waterColor: widget.waterColor,
              waterColorDeep:
                  widget.waterColorDeep ?? _deepen(widget.waterColor),
              label: widget.label,
              textColor: _textColorFor(_currentLevel),
            ),
          ),
        );
      },
    );
  }

  Color _textColorFor(double level) {
    return level > 0.55 ? Colors.white : Colors.black87;
  }

  static Color _deepen(Color c) {
    return Color.fromARGB(
      c.alpha,
      (c.red * 0.55).round(),
      (c.green * 0.65).round(),
      (c.blue * 0.9).round(),
    );
  }
}

class _WaterGaugePainter extends CustomPainter {
  final double level;
  final double wavePhase;
  final Color waterColor;
  final Color waterColorDeep;
  final String? label;
  final Color textColor;

  _WaterGaugePainter({
    required this.level,
    required this.wavePhase,
    required this.waterColor,
    required this.waterColorDeep,
    required this.label,
    required this.textColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final radius = Radius.circular(size.width / 2);

    // Стеклянная колба-фон.
    final bgPaint = Paint()..color = waterColor.withOpacity(0.10);
    canvas.drawRRect(
      RRect.fromRectAndRadius(rect, radius),
      bgPaint,
    );

    // Вода с двумя слоями волн.
    if (level > 0.001) {
      canvas.save();
      canvas.clipRRect(RRect.fromRectAndRadius(rect, radius));

      final surfaceY = size.height * (1.0 - level);

      // Задняя волна (светлее, медленнее, в противофазе).
      final backPath = _wavePath(size, surfaceY + 3, wavePhase - 1.2, 5.0);
      canvas.drawPath(
        backPath,
        Paint()..color = waterColor.withOpacity(0.45),
      );

      // Передняя волна + градиент толщи воды.
      final frontPath = _wavePath(size, surfaceY, wavePhase, 4.0);
      canvas.drawPath(
        frontPath,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [waterColor, waterColorDeep],
          ).createShader(rect),
      );

      // Блик на поверхности.
      canvas.drawLine(
        Offset(size.width * 0.2, surfaceY - 1),
        Offset(size.width * 0.45, surfaceY - 1),
        Paint()
          ..color = Colors.white.withOpacity(0.5)
          ..strokeWidth = 2
          ..strokeCap = StrokeCap.round,
      );

      canvas.restore();
    }

    // Ободок колбы.
    canvas.drawRRect(
      RRect.fromRectAndRadius(rect, radius),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5
        ..color = waterColor.withOpacity(0.55),
    );

    // Подпись (число/процент) поверх воды.
    if (label != null) {
      final tp = TextPainter(
        text: TextSpan(
          text: label,
          style: TextStyle(
            color: textColor,
            fontSize: size.width * 0.22,
            fontWeight: FontWeight.bold,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(
        canvas,
        Offset((size.width - tp.width) / 2, (size.height - tp.height) / 2),
      );
    }
  }

  Path _wavePath(Size size, double surfaceY, double phase, double amp) {
    final path = Path();
    path.moveTo(0, surfaceY);
    const steps = 40;
    for (int i = 0; i <= steps; i++) {
      final x = size.width * i / steps;
      final y = surfaceY + math.sin(phase + (i / steps) * 2 * math.pi * 2) * amp;
      path.lineTo(x, y);
    }
    path
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    return path;
  }

  @override
  bool shouldRepaint(covariant _WaterGaugePainter old) =>
      old.level != level ||
      old.wavePhase != wavePhase ||
      old.textColor != textColor ||
      old.label != label;
}
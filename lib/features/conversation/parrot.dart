import 'dart:math';

import 'package:material_ui/material_ui.dart';
import 'package:voice_core/voice_core.dart';

/// Tiya, drawn in code. Decorative: the screen describes the state in text.
class Parrot extends StatefulWidget {
  const Parrot({required this.state, super.key});
  final VoiceSessionState state;

  @override
  State<Parrot> createState() => _ParrotState();
}

class _ParrotState extends State<Parrot> with SingleTickerProviderStateMixin {
  late final _clock = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 4),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _clock
        ..stop()
        ..value = 0.1;
    } else if (!_clock.isAnimating) {
      _clock.repeat();
    }
  }

  @override
  void dispose() {
    _clock.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: RepaintBoundary(
      child: CustomPaint(
        painter: _ParrotPainter(
          _clock,
          widget.state,
          Theme.of(context).colorScheme,
        ),
        size: Size.infinite,
      ),
    ),
  );
}

class _ParrotPainter extends CustomPainter {
  _ParrotPainter(this.clock, this.state, this.colors) : super(repaint: clock);

  final Animation<double> clock;
  final VoiceSessionState state;
  final ColorScheme colors;

  static const _green = Color(0xFF3DAA5C);
  static const _darkGreen = Color(0xFF23794A);
  static const _belly = Color(0xFFBFE48A);
  static const _beak = Color(0xFFE4572E);
  static const _ring = Color(0xFFF08FA0);
  static const _ink = Color(0xFF1D2B24);

  /// Sine with a whole number of [cycles] per loop, so the loop has no jump.
  double _wave(int cycles) => sin(clock.value * 2 * pi * cycles);

  @override
  void paint(Canvas canvas, Size size) {
    // Drawn on a 200 x 220 board.
    final scale = min(size.width / 200, size.height / 220);
    canvas
      ..translate(size.width / 2, size.height / 2)
      ..scale(scale)
      ..translate(-100, -110);

    final listening = state == VoiceSessionState.listening;
    final thinking = state == VoiceSessionState.thinking;
    final speaking = state == VoiceSessionState.speaking;
    final paint = Paint()..isAntiAlias = true;
    void oval(double x, double y, double w, double h, Color color) =>
        canvas.drawOval(
          Rect.fromCenter(center: Offset(x, y), width: w, height: h),
          paint..color = color,
        );

    if (listening) {
      for (var i = 0; i < 3; i++) {
        final t = (clock.value * 2 + i / 3) % 1;
        canvas.drawCircle(
          const Offset(100, 100),
          70 + 40 * t,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 3
            ..color = colors.primary.withValues(alpha: 0.5 * (1 - t)),
        );
      }
    }

    // Tail and branch.
    canvas.drawPath(
      Path()
        ..moveTo(84, 160)
        ..lineTo(92, 218)
        ..lineTo(106, 218)
        ..lineTo(116, 160)
        ..close(),
      paint..color = _darkGreen,
    );
    canvas.drawRRect(
      RRect.fromLTRBR(30, 180, 170, 189, const Radius.circular(5)),
      paint..color = const Color(0xFF9A6B45),
    );

    // Body, breathing.
    final breath = 2 * _wave(1);
    oval(100, 135, 92 + breath, 104, _green);
    oval(100, 145, 56 + breath, 76, _belly);
    for (final side in [-1.0, 1.0]) {
      canvas
        ..save()
        ..translate(100 + side * 44, 112)
        ..rotate(side * (-0.18 - (speaking ? 0.12 * _wave(4).abs() : 0)));
      oval(0, 28, 26, 68, _darkGreen);
      canvas.restore();
      oval(100 + side * 16, 184, 18, 10, _beak);
    }

    // Head, tilted by state.
    final tilt = switch (state) {
      VoiceSessionState.listening => 0.16 + 0.03 * _wave(2),
      VoiceSessionState.thinking => -0.12,
      VoiceSessionState.speaking => 0.05 * _wave(3),
      VoiceSessionState.error => 0.22,
      VoiceSessionState.idle => 0.03 * _wave(1),
    };
    canvas
      ..save()
      ..translate(100, 92)
      ..rotate(tilt)
      ..translate(-100, -92);

    // Crest, raised when attentive.
    final lift = listening ? 1.0 : 0.55;
    for (final (i, angle) in [-0.5, 0.0, 0.5].indexed) {
      canvas
        ..save()
        ..translate(100, 32)
        ..rotate(angle);
      oval(0, -14 * lift, 11, 34 * lift + 8, i == 1 ? _beak : _darkGreen);
      canvas.restore();
    }
    oval(100, 62, 88, 80, _green);

    // The neck ring of a rose-ringed parakeet.
    canvas.drawArc(
      const Rect.fromLTRB(62, 48, 138, 104),
      0.35,
      pi - 0.7,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 6
        ..strokeCap = StrokeCap.round
        ..color = _ring,
    );

    // Eyes: a blink near the end of each loop.
    final blink = clock.value > 0.94;
    final look = thinking ? const Offset(4, -5) : Offset.zero;
    for (final x in [80.0, 120.0]) {
      if (blink || state == VoiceSessionState.error) {
        canvas.drawLine(
          Offset(x - 8, 58),
          Offset(x + 8, 58),
          Paint()
            ..strokeWidth = 3
            ..strokeCap = StrokeCap.round
            ..color = _ink,
        );
        continue;
      }
      oval(x, 56, 24, listening ? 27 : 24, Colors.white);
      oval(x + look.dx, 57 + look.dy, 12, 13, _ink);
      oval(x + look.dx + 2, 54 + look.dy, 4, 4, Colors.white);
    }

    // Beak: the lower half drops while speaking.
    final open = speaking ? 9 * _wave(10).abs() : 0.0;
    canvas
      ..drawPath(
        Path()
          ..moveTo(91, 78)
          ..quadraticBezierTo(100, 92 + open * 1.6, 109, 78)
          ..close(),
        paint..color = const Color(0xFFA93A1C),
      )
      ..drawPath(
        Path()
          ..moveTo(86, 72)
          ..quadraticBezierTo(100, 60, 114, 72)
          ..quadraticBezierTo(110, 84, 100, 89)
          ..quadraticBezierTo(90, 84, 86, 72)
          ..close(),
        paint..color = _beak,
      )
      ..restore();

    if (thinking) {
      for (var i = 0; i < 3; i++) {
        final up = max(0, sin(clock.value * 8 * pi - i * 0.9)) * 6;
        oval(150 + i * 14, 24 - up.toDouble(), 9, 9, colors.primary);
      }
    }
  }

  @override
  bool shouldRepaint(_ParrotPainter old) =>
      old.state != state || old.colors != colors;
}

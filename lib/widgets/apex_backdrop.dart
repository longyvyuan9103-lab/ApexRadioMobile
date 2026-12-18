import 'package:material_ui/material_ui.dart';

import '../theme/apex_theme.dart';

class ApexBackdrop extends StatelessWidget {
  const ApexBackdrop({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: ApexColors.background,
      child: RepaintBoundary(
        child: CustomPaint(painter: const _ApexBackdropPainter(), child: child),
      ),
    );
  }
}

class _ApexBackdropPainter extends CustomPainter {
  const _ApexBackdropPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final bounds = Offset.zero & size;
    final base = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFF0E1114), Color(0xFF171A1F), Color(0xFF08090B)],
        stops: [0, 0.48, 1],
      ).createShader(bounds);
    canvas.drawRect(bounds, base);

    final cyanGlow = Paint()
      ..shader = const RadialGradient(
        center: Alignment(0.78, -0.55),
        radius: 1.05,
        colors: [Color(0x33E10600), Color(0x00201816)],
      ).createShader(bounds);
    canvas.drawRect(bounds, cyanGlow);

    final blueGlow = Paint()
      ..shader = const RadialGradient(
        center: Alignment(-0.95, 0.18),
        radius: 0.85,
        colors: [Color(0x23287BFF), Color(0x00081A26)],
      ).createShader(bounds);
    canvas.drawRect(bounds, blueGlow);

    final orangeGlow = Paint()
      ..shader = const RadialGradient(
        center: Alignment(-0.8, 0.92),
        radius: 0.62,
        colors: [Color(0x1CFFB020), Color(0x00FFB020)],
      ).createShader(bounds);
    canvas.drawRect(bounds, orangeGlow);

    final cyanWash = Path()
      ..moveTo(size.width * 0.58, 0)
      ..lineTo(size.width, 0)
      ..lineTo(size.width, size.height * 0.42)
      ..lineTo(size.width * 0.76, size.height * 0.25)
      ..close();
    canvas.drawPath(
      cyanWash,
      Paint()..color = ApexColors.primary.withAlpha(18),
    );

    final orangeWash = Path()
      ..moveTo(0, size.height * 0.68)
      ..lineTo(size.width * 0.34, size.height * 0.88)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(
      orangeWash,
      Paint()..color = ApexColors.secondary.withAlpha(12),
    );

    final fineGrid = Paint()
      ..color = ApexColors.textPrimary.withAlpha(4)
      ..strokeWidth = 1;
    const gridStep = 56.0;
    for (var x = 0.0; x <= size.width; x += gridStep) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), fineGrid);
    }
    for (var y = 0.0; y <= size.height; y += gridStep) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), fineGrid);
    }

    final speedLine = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..color = ApexColors.info.withAlpha(24);
    final speedPath = Path()
      ..moveTo(size.width * 0.5, size.height * 0.16)
      ..cubicTo(
        size.width * 0.68,
        size.height * 0.1,
        size.width * 0.84,
        size.height * 0.3,
        size.width * 1.04,
        size.height * 0.25,
      );
    canvas.drawPath(speedPath, speedLine);

    final orangeSpeedLine = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = ApexColors.secondary.withAlpha(24);
    final orangeSpeedPath = Path()
      ..moveTo(-20, size.height * 0.58)
      ..cubicTo(
        size.width * 0.16,
        size.height * 0.52,
        size.width * 0.22,
        size.height * 0.74,
        size.width * 0.42,
        size.height * 0.72,
      );
    canvas.drawPath(orangeSpeedPath, orangeSpeedLine);

    final accentGrid = Paint()
      ..color = ApexColors.primary.withAlpha(8)
      ..strokeWidth = 1;
    for (var x = size.width * 0.62; x <= size.width; x += gridStep * 2) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height * 0.55), accentGrid);
    }

    final tickPaint = Paint()
      ..color = ApexColors.primary.withAlpha(18)
      ..strokeWidth = 1;
    for (var y = 32.0; y < size.height - 80; y += 48) {
      final length = ((y / 48).round().isEven) ? 12.0 : 22.0;
      canvas.drawLine(
        Offset(size.width - 4, y),
        Offset(size.width - 4 - length, y),
        tickPaint,
      );
    }

    _drawCheckerboard(canvas, size);
    _drawRaceCarSilhouette(canvas, size);
  }

  @override
  bool shouldRepaint(_ApexBackdropPainter oldDelegate) => false;

  void _drawCheckerboard(Canvas canvas, Size size) {
    final flag = Path()
      ..moveTo(-size.width * 0.08, size.height * 0.02)
      ..cubicTo(
        size.width * 0.24,
        -size.height * 0.015,
        size.width * 0.62,
        size.height * 0.13,
        size.width * 1.06,
        size.height * 0.02,
      )
      ..cubicTo(
        size.width * 0.9,
        size.height * 0.3,
        size.width * 1.02,
        size.height * 0.62,
        size.width * 1.08,
        size.height * 0.9,
      )
      ..cubicTo(
        size.width * 0.7,
        size.height * 0.8,
        size.width * 0.28,
        size.height * 0.91,
        -size.width * 0.08,
        size.height * 0.83,
      )
      ..close();

    final cell = (size.width / 17).clamp(18.0, 28.0);
    canvas.save();
    canvas.clipPath(flag);
    canvas.translate(-size.width * 0.12, -size.height * 0.08);
    canvas.rotate(-0.08);
    final light = Paint()..color = ApexColors.textPrimary.withAlpha(7);
    final dark = Paint()..color = ApexColors.primary.withAlpha(6);
    final rows = (size.height / cell).ceil() + 6;
    final columns = (size.width / cell).ceil() + 6;
    for (var row = 0; row < rows; row++) {
      for (var column = 0; column < columns; column++) {
        canvas.drawRect(
          Rect.fromLTWH(column * cell, row * cell, cell, cell),
          (row + column).isEven ? light : dark,
        );
      }
    }
    canvas.restore();

    canvas.drawPath(
      flag,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = ApexColors.primary.withAlpha(24),
    );
  }

  void _drawRaceCarSilhouette(Canvas canvas, Size size) {
    final carWidth = (size.width * 0.72).clamp(240.0, 380.0);
    final carHeight = carWidth * 0.27;
    canvas.save();
    canvas.translate(size.width - carWidth * 0.92, size.height * 0.59);

    final body = Path()
      ..moveTo(carWidth * 0.03, carHeight * 0.66)
      ..lineTo(carWidth * 0.22, carHeight * 0.58)
      ..lineTo(carWidth * 0.35, carHeight * 0.45)
      ..lineTo(carWidth * 0.44, carHeight * 0.42)
      ..lineTo(carWidth * 0.50, carHeight * 0.27)
      ..lineTo(carWidth * 0.57, carHeight * 0.24)
      ..lineTo(carWidth * 0.63, carHeight * 0.39)
      ..lineTo(carWidth * 0.74, carHeight * 0.47)
      ..lineTo(carWidth * 0.92, carHeight * 0.54)
      ..lineTo(carWidth * 0.97, carHeight * 0.65)
      ..lineTo(carWidth * 0.82, carHeight * 0.76)
      ..lineTo(carWidth * 0.28, carHeight * 0.76)
      ..lineTo(carWidth * 0.14, carHeight * 0.70)
      ..close();
    canvas.drawPath(
      body,
      Paint()
        ..style = PaintingStyle.fill
        ..color = ApexColors.textPrimary.withAlpha(4),
    );
    canvas.drawPath(
      body,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5
        ..color = ApexColors.primary.withAlpha(20),
    );

    final wingPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..color = ApexColors.textPrimary.withAlpha(13);
    canvas.drawLine(
      Offset(carWidth * 0.02, carHeight * 0.63),
      Offset(carWidth * 0.18, carHeight * 0.63),
      wingPaint,
    );
    canvas.drawLine(
      Offset(carWidth * 0.84, carHeight * 0.56),
      Offset(carWidth * 0.98, carHeight * 0.56),
      wingPaint,
    );

    final tyrePaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..color = ApexColors.textPrimary.withAlpha(12);
    for (final center in [
      Offset(carWidth * 0.28, carHeight * 0.73),
      Offset(carWidth * 0.78, carHeight * 0.73),
    ]) {
      canvas.drawCircle(center, carHeight * 0.16, tyrePaint);
    }

    final haloPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.3
      ..color = ApexColors.secondary.withAlpha(18);
    canvas.drawArc(
      Rect.fromCenter(
        center: Offset(carWidth * 0.51, carHeight * 0.33),
        width: carWidth * 0.18,
        height: carHeight * 0.28,
      ),
      3.15,
      2.85,
      false,
      haloPaint,
    );
    canvas.restore();
  }
}

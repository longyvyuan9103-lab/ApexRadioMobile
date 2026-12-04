import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../data/circuit_catalog.dart';

class CircuitOutline extends StatefulWidget {
  const CircuitOutline({
    super.key,
    required this.circuitId,
    this.color,
    this.showCaption = true,
  });

  final String circuitId;
  final Color? color;
  final bool showCaption;

  @override
  State<CircuitOutline> createState() => _CircuitOutlineState();
}

class _CircuitOutlineState extends State<CircuitOutline> {
  late Future<List<List<Offset>>> _outline = _load();

  @override
  void didUpdateWidget(covariant CircuitOutline oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.circuitId != widget.circuitId) _outline = _load();
  }

  Future<List<List<Offset>>> _load() async {
    final facts = circuitFactsFor(widget.circuitId);
    if (facts == null) return const [];
    final source = await rootBundle.loadString(
      facts.outlineAsset,
      cache: false,
    );
    final decoded = jsonDecode(source);
    if (decoded is! Map<String, dynamic>) return const [];
    final features = decoded['features'];
    if (features is! List<dynamic>) return const [];
    final result = <List<Offset>>[];
    for (final feature in features) {
      if (feature is! Map<String, dynamic>) continue;
      final geometry = feature['geometry'];
      if (geometry is! Map<String, dynamic>) continue;
      final coordinates = geometry['coordinates'];
      switch (geometry['type']) {
        case 'LineString':
          final line = _line(coordinates);
          if (line.isNotEmpty) result.add(line);
        case 'MultiLineString':
          if (coordinates is List<dynamic>) {
            for (final item in coordinates) {
              final line = _line(item);
              if (line.isNotEmpty) result.add(line);
            }
          }
      }
    }
    return result;
  }

  List<Offset> _line(Object? value) {
    if (value is! List<dynamic>) return const [];
    return [
      for (final point in value)
        if (point is List<dynamic> &&
            point.length >= 2 &&
            point[0] is num &&
            point[1] is num)
          Offset((point[0] as num).toDouble(), (point[1] as num).toDouble()),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final color = widget.color ?? Theme.of(context).colorScheme.primary;
    return FutureBuilder<List<List<Offset>>>(
      future: _outline,
      builder: (context, snapshot) {
        final lines = snapshot.data;
        final drawing = snapshot.hasError
            ? const Center(child: Text('赛道轮廓加载失败'))
            : lines == null
            ? const Center(child: Icon(Icons.route_rounded))
            : lines.isEmpty
            ? const Center(child: Text('赛道轮廓暂不可用'))
            : Semantics(
                label: '真实赛道轮廓，非官方示意图',
                child: CustomPaint(
                  painter: _CircuitPainter(
                    lines: lines,
                    color: color,
                    showStartMarker: widget.showCaption,
                  ),
                  child: const SizedBox.expand(),
                ),
              );
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (widget.showCaption)
              AspectRatio(aspectRatio: 1.45, child: drawing)
            else
              Expanded(child: drawing),
            if (widget.showCaption) ...[
              const SizedBox(height: 4),
              Text(
                '真实赛道轮廓：bacinger/f1-circuits · MIT · 非官方数据',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ],
        );
      },
    );
  }
}

class _CircuitPainter extends CustomPainter {
  const _CircuitPainter({
    required this.lines,
    required this.color,
    required this.showStartMarker,
  });

  final List<List<Offset>> lines;
  final Color color;
  final bool showStartMarker;

  @override
  void paint(Canvas canvas, Size size) {
    final points = lines.expand((line) => line).toList();
    if (points.isEmpty || size.isEmpty) return;
    var minX = points.first.dx;
    var maxX = minX;
    var minY = points.first.dy;
    var maxY = minY;
    for (final point in points.skip(1)) {
      minX = math.min(minX, point.dx);
      maxX = math.max(maxX, point.dx);
      minY = math.min(minY, point.dy);
      maxY = math.max(maxY, point.dy);
    }
    final width = math.max(maxX - minX, 0.000001);
    final height = math.max(maxY - minY, 0.000001);
    final padding = (math.min(size.width, size.height) * 0.07).clamp(3.0, 14.0);
    final scale = math.min(
      (size.width - padding * 2) / width,
      (size.height - padding * 2) / height,
    );
    final drawnWidth = width * scale;
    final drawnHeight = height * scale;
    Offset project(Offset point) => Offset(
      (size.width - drawnWidth) / 2 + (point.dx - minX) * scale,
      (size.height + drawnHeight) / 2 - (point.dy - minY) * scale,
    );

    final minDimension = math.min(size.width, size.height);
    final strokeWidth = (minDimension * 0.034).clamp(1.15, 2.8);
    final haloWidth = strokeWidth + (minDimension * 0.035).clamp(1.2, 2.5);
    for (final line in lines) {
      if (line.length < 2) continue;
      final path = Path()
        ..moveTo(project(line.first).dx, project(line.first).dy);
      for (final point in line.skip(1)) {
        final projected = project(point);
        path.lineTo(projected.dx, projected.dy);
      }
      canvas.drawPath(
        path,
        Paint()
          ..color = color.withAlpha(35)
          ..style = PaintingStyle.stroke
          ..strokeWidth = haloWidth
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round,
      );
      canvas.drawPath(
        path,
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = strokeWidth
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round,
      );
      if (showStartMarker) {
        canvas.drawCircle(
          project(line.first),
          (strokeWidth * 1.35).clamp(2.2, 4.2),
          Paint()..color = Colors.white,
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _CircuitPainter oldDelegate) {
    return oldDelegate.lines != lines ||
        oldDelegate.color != color ||
        oldDelegate.showStartMarker != showStartMarker;
  }
}

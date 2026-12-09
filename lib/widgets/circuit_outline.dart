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
    // 缎带各层颜色都在 build 里基于主题色算出，再交给 painter，避免 painter 内取主题。
    final edgeColor = Color.lerp(color, Colors.black, 0.55) ?? color;
    final highlightColor = Color.lerp(color, Colors.white, 0.72) ?? color;
    final shadowColor =
        (Color.lerp(color, Colors.black, 0.72) ?? color).withAlpha(97);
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
                  painter: CircuitOutlinePainter(
                    lines: lines,
                    color: color,
                    edgeColor: edgeColor,
                    highlightColor: highlightColor,
                    shadowColor: shadowColor,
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

/// 把赛道轮廓画成有厚度的缎带：投影 + 外层暗边 + 主体 + 内层亮芯。
///
/// 该类保持公开，方便在单元测试中直接驱动绘制层；
/// 应用代码仍应通过 [CircuitOutline] 使用。
class CircuitOutlinePainter extends CustomPainter {
  const CircuitOutlinePainter({
    required this.lines,
    required this.color,
    required this.edgeColor,
    required this.highlightColor,
    required this.shadowColor,
    required this.showStartMarker,
  });

  /// 投影轮廓的点序列，每条线应为闭合路径。
  final List<List<Offset>> lines;

  /// 中层主体颜色（主题色）。
  final Color color;

  /// 外层暗边颜色。
  final Color edgeColor;

  /// 内层亮芯颜色。
  final Color highlightColor;

  /// 柔和投影颜色。
  final Color shadowColor;

  /// 是否绘制起跑点白点。
  final bool showStartMarker;

  /// 按绘制区域最小边长推导各层线宽。
  ///
  /// 返回 `(edge, body, core, shadowOffset)`：依次为外层暗边、中层主体、
  /// 内层亮芯的线宽以及投影的垂直偏移。外层描边在小尺寸下依然至少 3.2px，
  /// 避免退化成难以辨认的细线。
  static ({double edge, double body, double core, double shadowOffset})
      strokeWidthsFor(double minDimension) {
    final body = (minDimension * 0.048).clamp(2.0, 7.0);
    final edge = (body * 1.7).clamp(3.2, 12.0);
    final core = (body * 0.4).clamp(0.9, 3.0);
    final shadowOffset = (minDimension * 0.025).clamp(1.0, 2.0);
    return (
      edge: edge,
      body: body,
      core: core,
      shadowOffset: shadowOffset,
    );
  }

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
    final widths = strokeWidthsFor(minDimension);
    final shadowBlur = (minDimension * 0.022).clamp(1.0, 2.5);

    for (final line in lines) {
      if (line.length < 2) continue;
      final path = Path()
        ..moveTo(project(line.first).dx, project(line.first).dy);
      for (final point in line.skip(1)) {
        final projected = project(point);
        path.lineTo(projected.dx, projected.dy);
      }

      // 1) 柔和投影：整条路径下移一小段距离并模糊，制造悬浮感。
      canvas.save();
      canvas.translate(0, widths.shadowOffset);
      canvas.drawPath(
        path,
        Paint()
          ..color = shadowColor
          ..style = PaintingStyle.stroke
          ..strokeWidth = widths.edge
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, shadowBlur),
      );
      canvas.restore();

      // 2) 外层暗边：比主题色更暗、更粗，构成轮廓的厚度与阴影侧。
      canvas.drawPath(
        path,
        Paint()
          ..color = edgeColor
          ..style = PaintingStyle.stroke
          ..strokeWidth = widths.edge
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round,
      );

      // 3) 中层主体：主题色的粗描边。
      canvas.drawPath(
        path,
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = widths.body
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round,
      );

      // 4) 内层亮芯：更细更亮的一条线，形成路面高光错觉。
      canvas.drawPath(
        path,
        Paint()
          ..color = highlightColor
          ..style = PaintingStyle.stroke
          ..strokeWidth = widths.core
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round,
      );

      if (showStartMarker) {
        final markerRadius = (widths.body * 1.3).clamp(2.4, 5.0);
        canvas.drawCircle(
          project(line.first),
          markerRadius + 1.0,
          Paint()..color = edgeColor,
        );
        canvas.drawCircle(
          project(line.first),
          markerRadius,
          Paint()..color = Colors.white,
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant CircuitOutlinePainter oldDelegate) {
    return !_sameLines(oldDelegate.lines, lines) ||
        oldDelegate.color != color ||
        oldDelegate.edgeColor != edgeColor ||
        oldDelegate.highlightColor != highlightColor ||
        oldDelegate.shadowColor != shadowColor ||
        oldDelegate.showStartMarker != showStartMarker;
  }

  static bool _sameLines(List<List<Offset>> a, List<List<Offset>> b) {
    if (identical(a, b)) return true;
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      final lineA = a[i];
      final lineB = b[i];
      if (identical(lineA, lineB)) continue;
      if (lineA.length != lineB.length) return false;
      for (var j = 0; j < lineA.length; j++) {
        if (lineA[j] != lineB[j]) return false;
      }
    }
    return true;
  }
}

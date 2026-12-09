import 'package:material_ui/material_ui.dart';
import '../theme/apex_spacing.dart';

const appRefreshTriggerDistance = 240.0;

/// Pull-to-refresh with an explicit touch-drag threshold. Mouse scroll events
/// do not accumulate pull distance and therefore cannot accidentally refresh.
class AppRefreshIndicator extends StatefulWidget {
  const AppRefreshIndicator({
    super.key,
    required this.controller,
    required this.onRefresh,
    required this.child,
  });

  final ScrollController controller;
  final Future<void> Function() onRefresh;
  final Widget child;

  @override
  State<AppRefreshIndicator> createState() => _AppRefreshIndicatorState();
}

class _AppRefreshIndicatorState extends State<AppRefreshIndicator> {
  double _dragDistance = 0;
  bool _refreshing = false;

  void _pointerDown(PointerDownEvent event) {
    if (!_refreshing) _dragDistance = 0;
  }

  void _pointerMove(PointerMoveEvent event) {
    if (_refreshing || !_isAtTop || event.delta.dy == 0) return;
    final next = (_dragDistance + event.delta.dy).clamp(
      0.0,
      appRefreshTriggerDistance * 1.5,
    );
    if (next == _dragDistance) return;
    setState(() => _dragDistance = next);
  }

  void _pointerEnd(PointerEvent event) {
    if (_refreshing || _dragDistance < appRefreshTriggerDistance) {
      if (mounted) setState(() => _dragDistance = 0);
      return;
    }
    _startRefresh();
  }

  bool get _isAtTop {
    if (!widget.controller.hasClients) return false;
    return widget.controller.position.pixels <=
        widget.controller.position.minScrollExtent;
  }

  Future<void> _startRefresh() async {
    setState(() {
      _refreshing = true;
      _dragDistance = 0;
    });
    try {
      await widget.onRefresh();
    } finally {
      if (mounted) setState(() => _refreshing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final showDrag = _dragDistance > 24;
    return Listener(
      onPointerDown: _pointerDown,
      onPointerMove: _pointerMove,
      onPointerUp: _pointerEnd,
      onPointerCancel: _pointerEnd,
      child: Stack(
        children: [
          widget.child,
          if (showDrag || _refreshing)
            Positioned(
              top: 8,
              left: 0,
              right: 0,
              child: IgnorePointer(
                child: Center(
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: ApexSpacing.gap14,
                      vertical: ApexSpacing.gap9,
                    ),
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.surfaceContainerHigh,
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(
                        color: Theme.of(context).colorScheme.outlineVariant,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (_refreshing)
                          const SizedBox(
                            width: 17,
                            height: 17,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        else
                          Icon(
                            _dragDistance >= appRefreshTriggerDistance
                                ? Icons.refresh_rounded
                                : Icons.arrow_downward_rounded,
                            size: 18,
                          ),
                        const SizedBox(width: 7),
                        Text(
                          _refreshing
                              ? '正在刷新'
                              : _dragDistance >= appRefreshTriggerDistance
                              ? '松开刷新'
                              : '继续下拉刷新',
                          style: Theme.of(context).textTheme.labelMedium,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

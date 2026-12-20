import 'package:material_ui/material_ui.dart';

/// Pull-to-refresh with a circular indicator.
///
/// The gesture itself is handled by the platform widget, so the pull is
/// recognised the same way on every device and the mouse wheel never
/// triggers a refresh. The spinner is drawn here, because the material
/// library paints its own refresh indicator into a box that is not
/// square on a phone and refuses to draw it there.
class AppRefreshIndicator extends StatefulWidget {
  const AppRefreshIndicator({
    super.key,
    required this.onRefresh,
    required this.child,
  });

  final Future<void> Function() onRefresh;
  final Widget child;

  @override
  State<AppRefreshIndicator> createState() => _AppRefreshIndicatorState();
}

class _AppRefreshIndicatorState extends State<AppRefreshIndicator> {
  /// The state of the platform refresh gesture.
  RefreshIndicatorStatus? _status;

  /// The room the spinner takes above the content.
  static const double _spinnerSize = 36;

  bool get _isPulling =>
      _status == RefreshIndicatorStatus.drag ||
      _status == RefreshIndicatorStatus.armed;

  /// True while the refresh runs.
  ///
  /// The platform widget reports the end of the refresh with the status
  /// `done` and never reports an empty status afterwards, so the circle is
  /// hidden as soon as the refresh is over.
  bool get _isBusy =>
      _status == RefreshIndicatorStatus.snap ||
      _status == RefreshIndicatorStatus.refresh;

  void _handleStatus(RefreshIndicatorStatus? status) {
    if (!mounted || status == _status) return;
    setState(() => _status = status);
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final showSpinner = _isPulling || _isBusy;
    return Stack(
      children: [
        RefreshIndicator.noSpinner(
          key: const Key('app-refresh-indicator'),
          onRefresh: widget.onRefresh,
          onStatusChange: _handleStatus,
          child: widget.child,
        ),
        if (showSpinner)
          Positioned(
            top: 12,
            left: 0,
            right: 0,
            child: IgnorePointer(
              child: Center(
                child: SizedBox.square(
                  dimension: _spinnerSize,
                  child: CircularProgressIndicator(
                    key: const Key('app-refresh-spinner'),
                    strokeWidth: 2.5,
                    color: scheme.primary,
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

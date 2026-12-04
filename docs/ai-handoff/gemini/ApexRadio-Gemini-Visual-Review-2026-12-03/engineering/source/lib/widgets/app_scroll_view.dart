import 'dart:async';

import 'package:material_ui/material_ui.dart';

import 'app_refresh_indicator.dart';

const appScrollPhysics = ClampingScrollPhysics(
  parent: AlwaysScrollableScrollPhysics(),
);

/// Keeps pull-to-refresh and scrollbars without Android's stretch/glow effect.
class AppScrollBehavior extends MaterialScrollBehavior {
  const AppScrollBehavior();

  @override
  Widget buildOverscrollIndicator(
    BuildContext context,
    Widget child,
    ScrollableDetails details,
  ) {
    return child;
  }
}

class AppScrollbar extends StatelessWidget {
  const AppScrollbar({
    super.key,
    required this.controller,
    required this.child,
  });

  final ScrollController controller;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Scrollbar(
      controller: controller,
      thumbVisibility: true,
      interactive: true,
      thickness: 5,
      radius: const Radius.circular(8),
      child: child,
    );
  }
}

class AppScrollView extends StatefulWidget {
  const AppScrollView({
    super.key,
    this.child,
    this.slivers,
    this.padding,
    this.onRefresh,
    this.onLoadMore,
    this.loadMoreThreshold = 240,
    this.showBackToTop = true,
  }) : assert(
         (child == null) != (slivers == null),
         'Provide either child or slivers, not both.',
       );

  final Widget? child;
  final List<Widget>? slivers;
  final EdgeInsetsGeometry? padding;
  final Future<void> Function()? onRefresh;
  final Future<void> Function()? onLoadMore;
  final double loadMoreThreshold;
  final bool showBackToTop;

  @override
  State<AppScrollView> createState() => _AppScrollViewState();
}

class _AppScrollViewState extends State<AppScrollView> {
  late final ScrollController _controller = ScrollController();
  bool _showBackToTop = false;
  bool _loadMorePending = false;

  @override
  void initState() {
    super.initState();
    _controller.addListener(_handleScroll);
  }

  void _handleScroll() {
    if (!_controller.hasClients) return;
    final shouldShow = _controller.offset > 600;
    if (shouldShow != _showBackToTop && mounted) {
      setState(() => _showBackToTop = shouldShow);
    }
    final onLoadMore = widget.onLoadMore;
    final position = _controller.position;
    if (onLoadMore != null &&
        !_loadMorePending &&
        position.maxScrollExtent > 0 &&
        position.pixels >=
            position.maxScrollExtent - widget.loadMoreThreshold) {
      _loadMorePending = true;
      onLoadMore().catchError((_) {}).whenComplete(() {
        _loadMorePending = false;
      });
    }
  }

  @override
  void dispose() {
    _controller.removeListener(_handleScroll);
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final slivers = widget.slivers;
    Widget scrollView;
    if (slivers == null) {
      scrollView = SingleChildScrollView(
        controller: _controller,
        physics: appScrollPhysics,
        padding: widget.padding,
        child: widget.child,
      );
    } else {
      final padding = widget.padding;
      scrollView = CustomScrollView(
        controller: _controller,
        physics: appScrollPhysics,
        slivers: [
          if (padding == null)
            ...slivers
          else
            SliverPadding(
              padding: padding,
              sliver: SliverMainAxisGroup(slivers: slivers),
            ),
        ],
      );
    }
    final onRefresh = widget.onRefresh;
    if (onRefresh != null) {
      scrollView = AppRefreshIndicator(
        controller: _controller,
        onRefresh: onRefresh,
        child: scrollView,
      );
    }
    final content = AppScrollbar(controller: _controller, child: scrollView);
    if (!widget.showBackToTop) return content;
    return Stack(
      children: [
        content,
        if (_showBackToTop)
          Positioned(
            right: 16,
            bottom: 16,
            child: FloatingActionButton.small(
              key: const Key('back-to-top'),
              heroTag: null,
              tooltip: '返回顶部',
              onPressed: () => unawaited(
                _controller.animateTo(
                  0,
                  duration: const Duration(milliseconds: 350),
                  curve: Curves.easeOutCubic,
                ),
              ),
              child: const Icon(Icons.arrow_upward_rounded),
            ),
          ),
      ],
    );
  }
}

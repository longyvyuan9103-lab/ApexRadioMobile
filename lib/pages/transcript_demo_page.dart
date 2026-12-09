import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../data/demo_data.dart';
import '../widgets/app_scroll_view.dart';
import '../widgets/ui_primitives.dart';
import '../theme/apex_spacing.dart';

class TranscriptDemoPage extends StatefulWidget {
  const TranscriptDemoPage({super.key, this.initialPosition = 0});

  final double initialPosition;

  @override
  State<TranscriptDemoPage> createState() => _TranscriptDemoPageState();
}

class _TranscriptDemoPageState extends State<TranscriptDemoPage> {
  static const _maximumPosition = 95.0;

  Timer? _timer;
  late double _position = widget.initialPosition.clamp(0, _maximumPosition);
  bool _playing = false;
  int _viewMode = 0;

  RadioMessage get _activeMessage {
    return demoRadioMessages.lastWhere(
      (message) => message.position <= _position,
      orElse: () => demoRadioMessages.first,
    );
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _togglePlayback() {
    if (_playing) {
      _stopPlayback();
      return;
    }
    if (_position >= _maximumPosition) _position = 0;
    setState(() => _playing = true);
    _timer = Timer.periodic(const Duration(milliseconds: 500), (_) {
      if (!mounted) return;
      setState(() {
        _position = (_position + 2.5).clamp(0, _maximumPosition);
        if (_position >= _maximumPosition) {
          _timer?.cancel();
          _playing = false;
        }
      });
    });
  }

  void _stopPlayback() {
    _timer?.cancel();
    if (mounted) setState(() => _playing = false);
  }

  void _setPosition(double value) {
    _timer?.cancel();
    setState(() {
      _position = value;
      _playing = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final active = _activeMessage;

    return Scaffold(
      appBar: AppBar(
        title: const Text('TR 同步演示'),
        actions: const [DemoBadge(), SizedBox(width: 16)],
      ),
      body: SafeArea(
        child: ContentSurface(
          child: AppScrollView(
            padding: ApexInsets.pageCompact,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(ApexSpacing.gap24),
                  decoration: BoxDecoration(
                    color: const Color(0xFF17181E),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: scheme.outlineVariant),
                  ),
                  child: Column(
                    children: [
                      Icon(
                        Icons.graphic_eq_rounded,
                        size: 54,
                        color: scheme.primary,
                      ),
                      const SizedBox(height: 18),
                      Text(
                        '${active.driver} · ${active.team}',
                        style: Theme.of(context).textTheme.labelLarge
                            ?.copyWith(color: scheme.onSurfaceVariant),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        switch (_viewMode) {
                          1 => active.original,
                          2 => active.translation,
                          _ => '${active.translation}\n${active.original}',
                        },
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.titleMedium
                            ?.copyWith(
                              height: 1.55,
                              fontWeight: FontWeight.w600,
                            ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    IconButton.filled(
                      key: const Key('transcript-play'),
                      onPressed: _togglePlayback,
                      icon: Icon(
                        _playing
                            ? Icons.pause_rounded
                            : Icons.play_arrow_rounded,
                      ),
                    ),
                    Expanded(
                      child: Slider(
                        key: const Key('transcript-slider'),
                        value: _position,
                        max: _maximumPosition,
                        onChanged: _setPosition,
                      ),
                    ),
                    Text(active.timeLabel),
                  ],
                ),
                const SizedBox(height: 8),
                SegmentedButton<int>(
                  segments: const [
                    ButtonSegment(value: 0, label: Text('对照')),
                    ButtonSegment(value: 1, label: Text('原文')),
                    ButtonSegment(value: 2, label: Text('译文')),
                  ],
                  selected: {_viewMode},
                  onSelectionChanged: (selection) {
                    setState(() => _viewMode = selection.first);
                  },
                ),
                const SizedBox(height: 24),
                const SectionHeader('无线电消息'),
                const SizedBox(height: 6),
                Text(
                  '点击消息或拖动时间轴可切换内容。',
                  style: Theme.of(context).textTheme.bodySmall
                      ?.copyWith(color: scheme.onSurfaceVariant),
                ),
                const SizedBox(height: 14),
                for (final message in demoRadioMessages)
                  Padding(
                    padding: const EdgeInsets.only(bottom: ApexSpacing.gap12),
                    child: _TranscriptCard(
                      message: message,
                      active: message == active,
                      viewMode: _viewMode,
                      onTap: () => _setPosition(message.position),
                    ),
                  ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(ApexSpacing.gap16),
                  decoration: BoxDecoration(
                    color: scheme.secondaryContainer,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        Icons.info_outline_rounded,
                        size: 20,
                        color: scheme.onSecondaryContainer,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          '这是时间轴与双语文本演示，不包含真实视频、ASR 或机器翻译。',
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(
                                color: scheme.onSecondaryContainer,
                                height: 1.5,
                              ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _TranscriptCard extends StatelessWidget {
  const _TranscriptCard({
    required this.message,
    required this.active,
    required this.viewMode,
    required this.onTap,
  });

  final RadioMessage message;
  final bool active;
  final int viewMode;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      decoration: BoxDecoration(
        color: active ? scheme.primaryContainer : scheme.surfaceContainer,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: active ? scheme.primary : Colors.transparent,
          width: 1.2,
        ),
      ),
      child: InkWell(
        key: Key('transcript-message-${message.position.toInt()}'),
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(ApexSpacing.gap18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      '${message.driver} · ${message.team}',
                      style: Theme.of(context).textTheme.labelLarge
                          ?.copyWith(fontWeight: FontWeight.w700),
                    ),
                  ),
                  Text(message.timeLabel),
                ],
              ),
              const SizedBox(height: 12),
              if (viewMode != 1)
                Text(
                  message.translation,
                  style: Theme.of(context).textTheme.titleSmall
                      ?.copyWith(height: 1.45, fontWeight: FontWeight.w600),
                ),
              if (viewMode == 0) const SizedBox(height: 7),
              if (viewMode != 2)
                Text(
                  message.original,
                  style: Theme.of(context).textTheme.bodyMedium
                      ?.copyWith(color: scheme.onSurfaceVariant, height: 1.4),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

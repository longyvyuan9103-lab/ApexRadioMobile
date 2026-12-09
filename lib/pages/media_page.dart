import 'package:material_ui/material_ui.dart';

import '../data/media_library_controller.dart';
import '../domain/imported_media.dart';
import '../theme/apex_spacing.dart';
import '../theme/apex_theme.dart';
import '../widgets/app_scroll_view.dart';
import '../widgets/ui_primitives.dart';
import '../widgets/source_badge.dart';
import 'transcript_demo_page.dart';

class MediaPage extends StatelessWidget {
  const MediaPage({super.key, required this.controller});

  final MediaLibraryController controller;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        final scheme = Theme.of(context).colorScheme;
        return Scaffold(
          appBar: AppBar(
            title: const Text('TR 工作台'),
            actions: const [SourceBadge('本地文件'), SizedBox(width: 16)],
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
                        color: scheme.surfaceContainerHigh,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: scheme.outlineVariant),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(
                            Icons.graphic_eq_rounded,
                            size: 52,
                            color: scheme.primary,
                          ),
                          const SizedBox(height: 20),
                          Text(
                            '听见车队无线电',
                            style: Theme.of(context).textTheme.headlineSmall
                                ?.copyWith(fontWeight: FontWeight.w900),
                          ),
                          const SizedBox(height: 10),
                          Text(
                            '通过系统文件选择器导入本地比赛视频，文件不会上传到第三方服务。',
                            style: Theme.of(context).textTheme.bodyLarge
                                ?.copyWith(
                                  color: scheme.onSurfaceVariant,
                                  height: 1.5,
                                ),
                          ),
                          const SizedBox(height: 22),
                          Wrap(
                            spacing: ApexSpacing.gap12,
                            runSpacing: ApexSpacing.gap12,
                            children: [
                              FilledButton.icon(
                                key: const Key('media-import'),
                                onPressed: controller.isPicking
                                    ? null
                                    : controller.importVideo,
                                icon: const Icon(Icons.video_file_rounded),
                                label: Text(
                                  controller.isPicking ? '等待选择文件' : '导入本地视频',
                                ),
                              ),
                              OutlinedButton.icon(
                                key: const Key('media-open-demo'),
                                onPressed: () => _openDemo(context),
                                icon: const Icon(Icons.play_arrow_rounded),
                                label: const Text('TR 同步演示'),
                              ),
                            ],
                          ),
                          if (controller.isPicking) ...[
                            const SizedBox(height: 18),
                            const LinearProgressIndicator(),
                          ],
                        ],
                      ),
                    ),
                    if (controller.status == MediaImportStatus.cancelled)
                      const _ImportMessage('已取消选择，已导入的资料保持不变。'),
                    if (controller.status == MediaImportStatus.error)
                      _ImportMessage(
                        controller.errorMessage ?? '导入失败，请重试。',
                        isError: true,
                      ),
                    const SizedBox(height: 28),
                    SectionHeader(
                      '本地视频 · ${controller.items.length}',
                      action: TextButton.icon(
                        onPressed: () => _showImportFlow(context),
                        icon: const Icon(Icons.info_outline_rounded),
                        label: const Text('处理流程'),
                      ),
                    ),
                    const SizedBox(height: 12),
                    if (controller.items.isEmpty)
                      _EmptyMediaCard(onImport: controller.importVideo)
                    else
                      for (final media in controller.items)
                        Padding(
                          padding: const EdgeInsets.only(bottom: ApexSpacing.gap12),
                          child: _ImportedMediaCard(media: media),
                        ),
                    const SizedBox(height: 20),
                    const SectionHeader('演示项目'),
                    const SizedBox(height: 12),
                    Card(
                      elevation: 0,
                      color: scheme.surfaceContainer,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: ListTile(
                        contentPadding: const EdgeInsets.all(ApexSpacing.gap16),
                        leading: Container(
                          width: 52,
                          height: 52,
                          decoration: BoxDecoration(
                            color: scheme.primaryContainer,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Icon(
                            Icons.closed_caption_rounded,
                            color: scheme.onPrimaryContainer,
                          ),
                        ),
                        title: const Text('车队无线电 · 双语样例'),
                        subtitle: const Text('4 条消息 · 可拖动时间轴'),
                        trailing: const Icon(Icons.chevron_right_rounded),
                        onTap: () => _openDemo(context),
                      ),
                    ),
                    const SizedBox(height: 28),
                    const SectionHeader('离线处理状态'),
                    const SizedBox(height: 8),
                    const _CapabilityRow(
                      label: '系统文件选择',
                      value: '已接入',
                      available: true,
                    ),
                    const _CapabilityRow(label: '音频提取', value: '待接入'),
                    const _CapabilityRow(label: '离线 ASR', value: '待接入'),
                    const _CapabilityRow(label: '离线翻译', value: '待接入'),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  static void _openDemo(BuildContext context) {
    Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => const TranscriptDemoPage()));
  }

  void _showImportFlow(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (context) => const SafeArea(
        child: Padding(
          padding: EdgeInsets.fromLTRB(ApexSpacing.gap24, ApexSpacing.gap0, ApexSpacing.gap24, ApexSpacing.gap28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('本地视频处理流程', style: TextStyle(fontSize: 22)),
              SizedBox(height: 20),
              ListTile(
                leading: Icon(Icons.folder_open_rounded),
                title: Text('1. 选择本地视频'),
                subtitle: Text('已接入系统文件选择器，仅读取用户明确选择的文件'),
              ),
              ListTile(
                leading: Icon(Icons.audio_file_rounded),
                title: Text('2. 提取并识别无线电'),
                subtitle: Text('音频处理与离线 ASR 尚未接入'),
              ),
              ListTile(
                leading: Icon(Icons.translate_rounded),
                title: Text('3. 翻译并同步时间轴'),
                subtitle: Text('当前时间轴仍为独立交互演示'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ImportMessage extends StatelessWidget {
  const _ImportMessage(this.message, {this.isError = false});

  final String message;
  final bool isError;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(top: ApexSpacing.gap14),
      child: Text(
        message,
        key: Key(isError ? 'media-import-error' : 'media-import-cancelled'),
        style: TextStyle(
          color: isError ? scheme.error : scheme.onSurfaceVariant,
        ),
      ),
    );
  }
}

class _EmptyMediaCard extends StatelessWidget {
  const _EmptyMediaCard({required this.onImport});

  final VoidCallback onImport;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Card(
      elevation: 0,
      color: scheme.surfaceContainer,
      child: InkWell(
        onTap: onImport,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(ApexSpacing.gap20),
          child: Row(
            children: [
              Icon(
                Icons.video_library_outlined,
                size: 36,
                color: scheme.onSurfaceVariant,
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('尚未导入视频'),
                    const SizedBox(height: 6),
                    Text(
                      '点击选择本地视频；音频提取与识别将在后续步骤进行。',
                      style: Theme.of(context).textTheme.bodySmall
                          ?.copyWith(color: scheme.onSurfaceVariant),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ImportedMediaCard extends StatelessWidget {
  const _ImportedMediaCard({required this.media});

  final ImportedMedia media;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Card(
      key: Key('imported-media-${media.name}'),
      elevation: 0,
      color: scheme.surfaceContainer,
      child: Padding(
        padding: const EdgeInsets.all(ApexSpacing.gap18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.video_file_rounded, color: scheme.primary, size: 34),
                const SizedBox(width: 14),
                Expanded(
                  child: Text(
                    media.name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.titleMedium
                        ?.copyWith(fontWeight: FontWeight.w700),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              '${media.extension.toUpperCase()} · ${media.sizeLabel}',
              style: Theme.of(context).textTheme.bodySmall
                  ?.copyWith(color: scheme.onSurfaceVariant),
            ),
            const SizedBox(height: 12),
            StatusPill(
              '已选择 · 等待音频处理',
              color: context.apexSemanticColors.warning,
            ),
          ],
        ),
      ),
    );
  }
}

class _CapabilityRow extends StatelessWidget {
  const _CapabilityRow({
    required this.label,
    required this.value,
    this.available = false,
  });

  final String label;
  final String value;
  final bool available;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      dense: true,
      leading: Icon(
        available
            ? Icons.check_circle_outline_rounded
            : Icons.hourglass_empty_rounded,
        size: 20,
      ),
      title: Text(label),
      trailing: Text(value),
    );
  }
}

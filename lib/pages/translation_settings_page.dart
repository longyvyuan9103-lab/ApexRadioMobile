import 'package:material_ui/material_ui.dart';

import '../data/translation_settings.dart';
import '../theme/apex_spacing.dart';

/// Opens the page that holds the settings of the translation.
Future<void> openTranslationSettings(
  BuildContext context,
  TranslationSettingsController controller,
) {
  return Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => TranslationSettingsPage(controller: controller),
    ),
  );
}

/// The settings of the Chinese copy of the news.
///
/// The public service works without an account. A reader who wants a
/// better translation can bring a service of their own; the key is only
/// kept on the device and is never sent anywhere else.
class TranslationSettingsPage extends StatefulWidget {
  const TranslationSettingsPage({super.key, required this.controller});

  final TranslationSettingsController controller;

  @override
  State<TranslationSettingsPage> createState() =>
      _TranslationSettingsPageState();
}

class _TranslationSettingsPageState extends State<TranslationSettingsPage> {
  final _baseUrlController = TextEditingController();
  final _apiKeyController = TextEditingController();
  final _modelController = TextEditingController();
  bool _saved = false;

  @override
  void initState() {
    super.initState();
    final settings = widget.controller.settings;
    _baseUrlController.text = settings.baseUrl;
    _apiKeyController.text = settings.apiKey;
    _modelController.text = settings.model;
  }

  @override
  void dispose() {
    _baseUrlController.dispose();
    _apiKeyController.dispose();
    _modelController.dispose();
    super.dispose();
  }

  Future<void> _save(TranslationSettings next) async {
    await widget.controller.save(next);
    if (!mounted) return;
    setState(() => _saved = true);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('翻译设置已保存')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final settings = widget.controller.settings;
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: const Text('翻译设置')),
      body: SafeArea(
        child: ListView(
          padding: ApexInsets.pageNarrowHeader,
          children: [
            Text(
              '翻译通道',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            _ChannelOption(
              key: const Key('translation-channel-public'),
              title: '公共免密接口',
              message: '开箱即用，不需要账号；用量有每日上限。',
              selected: settings.channel == TranslationChannel.publicService,
              onTap: () => _save(
                settings.copyWith(channel: TranslationChannel.publicService),
              ),
            ),
            const SizedBox(height: 8),
            _ChannelOption(
              key: const Key('translation-channel-custom'),
              title: '自带服务地址',
              message: '使用自己的服务与密钥，翻译质量更高。',
              selected: settings.channel == TranslationChannel.customService,
              onTap: () => _save(
                settings.copyWith(channel: TranslationChannel.customService),
              ),
            ),
            const SizedBox(height: 18),
            if (settings.channel == TranslationChannel.customService) ...[
              TextField(
                key: const Key('translation-base-url'),
                controller: _baseUrlController,
                keyboardType: TextInputType.url,
                decoration: const InputDecoration(
                  labelText: '服务地址',
                  hintText: 'https://api.deepseek.com',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                key: const Key('translation-api-key'),
                controller: _apiKeyController,
                obscureText: true,
                decoration: const InputDecoration(
                  labelText: '密钥',
                  helperText: '只保存在本机，不写入代码与交付包',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                key: const Key('translation-model'),
                controller: _modelController,
                decoration: const InputDecoration(
                  labelText: '模型',
                  hintText: 'deepseek-chat',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              FilledButton(
                key: const Key('translation-save'),
                onPressed: () => _save(
                  settings.copyWith(
                    baseUrl: _baseUrlController.text.trim(),
                    apiKey: _apiKeyController.text.trim(),
                    model: _modelController.text.trim(),
                  ),
                ),
                child: const Text('保存'),
              ),
              const SizedBox(height: 18),
            ],
            SwitchListTile(
              key: const Key('translation-online-first'),
              contentPadding: EdgeInsets.zero,
              title: const Text('优先使用联网翻译'),
              subtitle: const Text('关闭后直接使用设备端离线翻译'),
              value: settings.onlineFirst,
              onChanged: (value) => _save(settings.copyWith(onlineFirst: value)),
            ),
            const SizedBox(height: 12),
            Text(
              '联网翻译不可用时会自动改用设备端离线翻译，英文原文始终保留。',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: scheme.onSurfaceVariant,
                height: 1.5,
              ),
            ),
            if (_saved)
              Padding(
                padding: const EdgeInsets.only(top: ApexSpacing.gap12),
                child: Text(
                  '设置已保存，下一条新闻开始使用新的通道。',
                  key: const Key('translation-saved-note'),
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: scheme.primary,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// One channel of the translation, chosen with one tap.
class _ChannelOption extends StatelessWidget {
  const _ChannelOption({
    super.key,
    required this.title,
    required this.message,
    required this.selected,
    required this.onTap,
  });

  final String title;
  final String message;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: ApexSpacing.gap12, vertical: ApexSpacing.gap10),
        decoration: BoxDecoration(
          color: scheme.surfaceContainer,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected ? scheme.primary : scheme.outline,
          ),
        ),
        child: Row(
          children: [
            Icon(
              selected
                  ? Icons.radio_button_checked_rounded
                  : Icons.radio_button_unchecked_rounded,
              color: selected ? scheme.primary : scheme.onSurfaceVariant,
              size: 18,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    message,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
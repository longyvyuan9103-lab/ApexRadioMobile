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

  /// True when the channel of the reader needs more than it has.
  ///
  /// A service of the reader's own needs both an address and a key.
  /// Without one of them the channel cannot be used, so the page says
  /// so instead of letting the app quietly use another service.
  bool get _customIncomplete =>
      widget.controller.settings.channel ==
          TranslationChannel.customService &&
      (_baseUrlController.text.trim().isEmpty ||
          _apiKeyController.text.trim().isEmpty);

  /// The settings with the text of the fields.
  ///
  /// The fields hold the service of the reader. They are read when the
  /// channel is chosen as well, so a service that was typed in is not
  /// lost because the reader touched the channel before saving.
  TranslationSettings _withFields(TranslationSettings next) {
    return next.copyWith(
      baseUrl: _baseUrlController.text.trim(),
      apiKey: _apiKeyController.text.trim(),
      model: _modelController.text.trim(),
    );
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
                _withFields(
                  settings.copyWith(channel: TranslationChannel.publicService),
                ),
              ),
            ),
            const SizedBox(height: 8),
            _ChannelOption(
              key: const Key('translation-channel-custom'),
              title: '自带服务地址',
              message: '使用自己的服务与密钥，翻译质量更高。',
              selected: settings.channel == TranslationChannel.customService,
              onTap: () => _save(
                _withFields(
                  settings.copyWith(channel: TranslationChannel.customService),
                ),
              ),
            ),
            const SizedBox(height: 18),
            if (settings.channel == TranslationChannel.customService) ...[
              TextField(
                key: const Key('translation-base-url'),
                controller: _baseUrlController,
                keyboardType: TextInputType.url,
                onChanged: (_) => setState(() {}),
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
                onChanged: (_) => setState(() {}),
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
                  _withFields(
                    settings.copyWith(
                      channel: TranslationChannel.customService,
                    ),
                  ),
                ),
                child: const Text('保存'),
              ),
              if (_customIncomplete)
                Padding(
                  padding: const EdgeInsets.only(top: ApexSpacing.gap12),
                  child: Text(
                    '缺少服务地址或密钥时，这个通道不会被使用；'
                    '联网翻译会提示「自带服务地址未填写完整」。',
                    key: const Key('translation-custom-incomplete'),
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: scheme.error,
                      height: 1.5,
                    ),
                  ),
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
                  _customIncomplete
                      ? '设置已保存，但自带服务地址还不完整，'
                          '联网翻译会提示该通道未填写完整。'
                      : '设置已保存，下一条新闻开始使用新的通道。',
                  key: const Key('translation-saved-note'),
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: _customIncomplete ? scheme.error : scheme.primary,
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
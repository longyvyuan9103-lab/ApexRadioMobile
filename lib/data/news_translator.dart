import 'package:google_mlkit_translation/google_mlkit_translation.dart';

import 'driver_catalog.dart';
import 'f1_media_catalog.dart';

/// Why a translation could not be produced.
///
/// The reasons are kept apart, because they need different answers: a
/// missing model asks the reader to let the device download it, while a
/// failing engine asks for a retry.
enum NewsTranslationFailure {
  /// The language model is not on the device yet.
  modelUnavailable,

  /// The engine ran but did not return a usable translation.
  engineError,

  /// The device could not reach the network.
  networkUnavailable,

  /// The service answered, but not with a translation.
  serviceError,
}

/// The copy the reader sees when a translation did not happen.
///
/// The texts name the real cause. An earlier wording told the reader to
/// connect to the network whenever the model of the device was missing,
/// which sent a reader with a working connection to the wrong place: on
/// such a phone the network was fine and the translation service was the
/// one that could not be reached.
abstract final class NewsTranslationMessages {
  /// The engine of the device has no model, and cannot get one.
  static const modelUnavailable = '设备缺少翻译服务，或离线模型尚未下载完成。';

  /// The engine ran but did not return a usable translation.
  static const engineError = '翻译引擎未能完成翻译，请稍后重试。';
}

/// A translation that did not happen, with the reason why.
class NewsTranslationException implements Exception {
  const NewsTranslationException(this.reason, this.message);

  final NewsTranslationFailure reason;
  final String message;

  @override
  String toString() => message;
}

abstract class NewsTranslator {
  Future<String> translate(String text);

  /// Makes sure the engine can translate before the first call.
  ///
  /// A translator that needs no preparation does nothing here. The
  /// controller uses it to tell the reader that a model has to be
  /// downloaded before a translation can appear.
  Future<void> prepare() async {}

  void close() {}
}

/// On-device English-to-Chinese translation. ML Kit downloads language models
/// when needed; failures are surfaced to the UI and never replaced with canned
/// Chinese text. The original English paragraph always remains visible.
class MlKitNewsTranslator implements NewsTranslator {
  MlKitNewsTranslator()
    : _translator = OnDeviceTranslator(
        sourceLanguage: TranslateLanguage.english,
        targetLanguage: TranslateLanguage.chinese,
      ),
      _models = OnDeviceTranslatorModelManager();

  final OnDeviceTranslator _translator;

  /// The manager that puts the language models on the device.
  final OnDeviceTranslatorModelManager _models;

  /// The languages the news is translated between.
  static const _languages = ['en', 'zh'];

  @override
  Future<void> prepare() async {
    for (final language in _languages) {
      try {
        if (await _models.isModelDownloaded(language)) continue;
        final downloaded = await _models.downloadModel(
          language,
          isWifiRequired: false,
        );
        if (!downloaded) {
          throw const NewsTranslationException(
            NewsTranslationFailure.modelUnavailable,
            NewsTranslationMessages.modelUnavailable,
          );
        }
      } on NewsTranslationException {
        rethrow;
      } on Object {
        throw const NewsTranslationException(
          NewsTranslationFailure.modelUnavailable,
          NewsTranslationMessages.modelUnavailable,
        );
      }
    }
  }

  @override
  Future<String> translate(String text) async {
    try {
      return await _translator.translateText(text);
    } on Object {
      throw const NewsTranslationException(
        NewsTranslationFailure.engineError,
        NewsTranslationMessages.engineError,
      );
    }
  }

  @override
  void close() {
    _translator.close();
  }
}

/// Applies a reviewed F1 glossary around the real translation engine. This
/// protects names and recurring racing terms; it does not claim to turn the
/// on-device model into a human-quality contextual translator.
class F1NewsTranslator implements NewsTranslator {
  F1NewsTranslator({NewsTranslator? delegate})
    : _delegate = delegate ?? MlKitNewsTranslator();

  final NewsTranslator _delegate;

  @override
  Future<void> prepare() => _delegate.prepare();

  @override
  Future<String> translate(String text) async {
    final source = text.trim();
    if (source.isEmpty) return '';
    // Keep the engine input monolingual. Inserting Chinese terminology before
    // translation caused ML Kit to drop names and duplicate surrounding words.
    final raw = (await _delegate.translate(source)).trim();
    if (raw == source && RegExp(r'[A-Za-z]{2,}').hasMatch(source)) {
      throw StateError('Translation engine returned the source text.');
    }
    return F1Terminology.postprocess(raw);
  }

  @override
  void close() => _delegate.close();
}

abstract final class F1Terminology {
  static final _terms = <String, String>{
    ..._racingTerms,
    for (final entry in F1MediaCatalog.driverNameEntries.entries)
      entry.value: driverChineseName(entry.key),
    for (final entry in F1MediaCatalog.driverNameEntries.entries)
      if (entry.value.contains(' '))
        entry.value.split(' ').last: driverChineseName(entry.key)
            .split('·')
            .last,
  };

  static final _orderedTerms = _terms.entries.toList()
    ..sort((a, b) => b.key.length.compareTo(a.key.length));

  static String postprocess(String source) {
    var result = source;
    for (final entry in _orderedTerms) {
      if (entry.value.isEmpty || entry.key == entry.value) continue;
      result = result.replaceAllMapped(
        RegExp(
          '(?<![A-Za-z])${RegExp.escape(entry.key)}(?![A-Za-z])',
          caseSensitive: false,
        ),
        (_) => entry.value,
      );
    }
    return result
        .replaceAll('司机', '车手')
        .replaceAll('团队', '车队')
        .replaceAll('资格赛', '排位赛')
        .replaceAll('杆位位置', '杆位')
        .replaceAll('进站停止', '进站')
        .replaceAll('最大维斯塔潘', '马克斯·维斯塔潘')
        .replaceAll('代托纳', '戴通纳')
        .replaceAll('Imsa', 'IMSA')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
  }

  static const _racingTerms = <String, String>{
    "Drivers' Championship": '车手总冠军',
    "Constructors' Championship": '车队总冠军',
    'Mercedes-AMG PETRONAS Formula One Team': '梅赛德斯-AMG 马石油 F1 车队',
    'Mercedes-AMG GT3': '梅赛德斯-AMG GT3',
    '24 Hours of Daytona': '戴通纳 24 小时耐力赛',
    'Daytona 24 Hours': '戴通纳 24 小时耐力赛',
    'Nürburgring Nordschleife': '纽博格林北环',
    'Virtual Safety Car': '虚拟安全车',
    'Sprint Qualifying': '冲刺排位赛',
    'Free Practice 1': '第一次自由练习',
    'Free Practice 2': '第二次自由练习',
    'Free Practice 3': '第三次自由练习',
    'Red Bull Racing': '红牛车队',
    'Racing Bulls': 'Racing Bulls 车队',
    'Aston Martin': '阿斯顿·马丁',
    'pole position': '杆位',
    'fastest lap': '最快圈',
    'lap record': '圈速纪录',
    'Safety Car': '安全车',
    'Grand Prix': '大奖赛',
    'Grands Prix': '大奖赛',
    'Qualifying': '排位赛',
    'Sprint': '冲刺赛',
    'pit stop': '进站',
    'pit lane': '维修区通道',
    'pit wall': '维修区指挥台',
    'red flag': '红旗',
    'yellow flag': '黄旗',
    'soft tyre': '软胎',
    'medium tyre': '中性胎',
    'hard tyre': '硬胎',
    'intermediate tyre': '半雨胎',
    'wet tyre': '全雨胎',
    'Red Bull': '红牛',
    'Mercedes-AMG': '梅赛德斯-AMG',
    'Mercedes': '梅赛德斯',
    'Ferrari': '法拉利',
    'McLaren': '迈凯伦',
    'Alpine': 'Alpine 车队',
    'Williams': '威廉姆斯',
    'Haas': '哈斯',
    'Audi': '奥迪',
    'Cadillac': '凯迪拉克',
    'Portimao': '波尔蒂芒',
    'Daytona': '戴通纳',
  };
}

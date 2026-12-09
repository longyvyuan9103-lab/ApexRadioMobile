import 'news_translator.dart';
import 'network_status.dart';
import 'online_translation.dart';
import 'translation_settings.dart';

/// Which engine produced a translation.
enum NewsTranslationChannel {
  /// The translation came from a service over the network.
  online,

  /// The translation came from the engine on the device.
  offline,
}

/// Translates over the network first and falls back to the device engine.
///
/// The reader gets the quality of a network service as long as the device
/// is online. When the network is not there, the engine of the device
/// takes over and the reader is told that this happened.
class OnlineFirstNewsTranslator implements NewsTranslator {
  OnlineFirstNewsTranslator({
    required this.settings,
    required this.offline,
    this.networkStatus,
    OnlineNewsTranslator Function(TranslationSettings)? clientFactory,
  }) : _clientFactory = clientFactory ?? _defaultClient;

  /// The settings of the reader, which say which channel is in use.
  final TranslationSettingsController settings;

  /// The engine of the device, used when the network is not there.
  final NewsTranslator offline;

  /// The service that says whether the device is online.
  final NetworkStatusService? networkStatus;

  final OnlineNewsTranslator Function(TranslationSettings) _clientFactory;

  OnlineNewsTranslator? _client;
  String? _clientKey;
  NewsTranslationChannel _channel = NewsTranslationChannel.online;
  String? _networkFailure;
  bool _offlineReady = false;

  NewsTranslationChannel get channel => _channel;

  /// True when the copy was produced by the engine of the device because
  /// the network was not there.
  bool get isOffline => _channel == NewsTranslationChannel.offline;

  /// Why the network was not used, when it was not used.
  String? get networkFailure => _networkFailure;

  @override
  Future<void> prepare() async {
    _offlineReady = false;
    if (!settings.onlineFirst) {
      _channel = NewsTranslationChannel.offline;
      await offline.prepare();
      return;
    }
    try {
      final client = await _resolveClient();
      await client.prepare();
      _channel = NewsTranslationChannel.online;
      _networkFailure = null;
      networkStatus?.reportOnline();
    } on NewsTranslationException catch (error) {
      if (error.reason == NewsTranslationFailure.networkUnavailable) {
        _channel = NewsTranslationChannel.offline;
        _networkFailure = error.message;
        networkStatus?.reportOffline();
      }
      await offline.prepare();
    }
  }

  @override
  Future<String> translate(String text) async {
    if (settings.onlineFirst) {
      final status = networkStatus;
      if (status == null || !status.isOffline) {
        try {
          final client = await _resolveClient();
          final result = await client.translate(text);
          _channel = NewsTranslationChannel.online;
          _networkFailure = null;
          networkStatus?.reportOnline();
          return result;
        } on NewsTranslationException catch (error) {
          if (error.reason == NewsTranslationFailure.networkUnavailable) {
            _channel = NewsTranslationChannel.offline;
            _networkFailure = error.message;
            networkStatus?.reportOffline();
          }
        }
      } else {
        _channel = NewsTranslationChannel.offline;
      }
    }
    // The engine of the device takes over. Its own model may still be
    // missing, so the reader is told when it cannot translate either.
    if (!_offlineReady) {
      await offline.prepare();
      _offlineReady = true;
    }
    return offline.translate(text);
  }

  @override
  void close() {
    _client?.close();
    _client = null;
    offline.close();
  }

  Future<OnlineNewsTranslator> _resolveClient() async {
    final current = await settings.current();
    final key = '${current.channel.name}|${current.baseUrl}|${current.model}'
        '|${current.hasCredentials}';
    final existing = _client;
    if (existing != null && _clientKey == key) return existing;
    existing?.close();
    final created = _clientFactory(current);
    _client = created;
    _clientKey = key;
    return created;
  }

  static OnlineNewsTranslator _defaultClient(TranslationSettings settings) {
    if (settings.channel == TranslationChannel.customService &&
        settings.hasCustomService) {
      return CustomChatNewsTranslator(
        baseUrl: settings.baseUrl,
        apiKey: settings.apiKey,
        model: settings.model,
      );
    }
    return PublicMemoryNewsTranslator();
  }
}
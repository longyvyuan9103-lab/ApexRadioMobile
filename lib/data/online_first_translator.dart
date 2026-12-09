import 'dart:async';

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

  /// The settings the client of the moment was made for.
  ///
  /// The key of the reader is part of them, so a new key is used right
  /// away instead of the one that was set before.
  TranslationSettings? _clientSettings;
  NewsTranslationChannel _channel = NewsTranslationChannel.online;
  String? _networkFailure;
  String? _serviceFailure;
  bool _offlineReady = false;

  NewsTranslationChannel get channel => _channel;

  /// True when the copy was produced by the engine of the device because
  /// the network was not there.
  bool get isOffline => _channel == NewsTranslationChannel.offline;

  /// Why the network was not used, when it was not used.
  String? get networkFailure => _networkFailure;

  /// Why the service of the network did not answer with a translation.
  ///
  /// The reason is kept for every failure of the service, not only for a
  /// missing network. A phone that is online but cannot reach the service
  /// would otherwise look like a phone with a working connection.
  String? get serviceFailure => _serviceFailure;

  @override
  Future<void> prepare() async {
    _offlineReady = false;
    if (!settings.onlineFirst) {
      _channel = NewsTranslationChannel.offline;
      await offline.prepare();
      return;
    }
    NewsTranslationException? onlineFailure;
    try {
      final client = await _resolveClient();
      await client.prepare();
      _channel = NewsTranslationChannel.online;
      _networkFailure = null;
      _serviceFailure = null;
      networkStatus?.reportOnline();
      return;
    } on NewsTranslationException catch (error) {
      // Every reason is kept. The old code remembered only a missing
      // network, so a service that answered with an error stayed silent
      // and the engine of the device covered the truth.
      onlineFailure = error;
      if (error.reason == NewsTranslationFailure.networkUnavailable) {
        _channel = NewsTranslationChannel.offline;
        _networkFailure = error.message;
        // One service of the network can be blocked while the internet
        // is there. The check of the network service decides, so the
        // red sign of the application only appears when the device
        // really has no network.
        final status = networkStatus;
        if (status != null) unawaited(status.check());
      } else {
        _serviceFailure = error.message;
      }
    }
    try {
      await offline.prepare();
      _offlineReady = true;
    } on NewsTranslationException catch (offlineFailure) {
      // Both ways failed, so the reader is told about both reasons
      // instead of only the one of the device.
      throw NewsTranslationException(
        offlineFailure.reason,
        _combinedMessage(onlineFailure, offlineFailure),
      );
    }
  }

  @override
  Future<String> translate(String text) async {
    NewsTranslationException? onlineFailure;
    if (settings.onlineFirst) {
      final status = networkStatus;
      if (status == null || !status.isOffline) {
        try {
          final client = await _resolveClient();
          final result = await client.translate(text);
          _channel = NewsTranslationChannel.online;
          _networkFailure = null;
          _serviceFailure = null;
          networkStatus?.reportOnline();
          return result;
        } on NewsTranslationException catch (error) {
          // The reason is kept for every failure, so a service that
          // answered with an error is not mistaken for a phone that is
          // online and healthy.
          onlineFailure = error;
          if (error.reason == NewsTranslationFailure.networkUnavailable) {
            _channel = NewsTranslationChannel.offline;
            _networkFailure = error.message;
            // The service of the translation could not be reached. That
            // says nothing about the network of the device, so the
            // check of the network service decides whether the red
            // sign of the application appears.
            final status = networkStatus;
            if (status != null) unawaited(status.check());
          } else {
            _serviceFailure = error.message;
          }
        }
      } else {
        _channel = NewsTranslationChannel.offline;
      }
    }
    // The engine of the device takes over. Its own model may still be
    // missing, so the reader is told when it cannot translate either.
    try {
      if (!_offlineReady) {
        await offline.prepare();
        _offlineReady = true;
      }
      return await offline.translate(text);
    } on NewsTranslationException catch (offlineFailure) {
      if (onlineFailure == null) rethrow;
      // Both ways failed, so the reader is told about both reasons
      // instead of only the one of the device.
      throw NewsTranslationException(
        offlineFailure.reason,
        _combinedMessage(onlineFailure, offlineFailure),
      );
    } on Object {
      if (onlineFailure == null) rethrow;
      // The engine of the device can also fail with an ordinary error,
      // for example when it hands back the text it was given. The
      // reason of the service is kept, so the reader learns about both
      // ways instead of only about the device.
      throw NewsTranslationException(
        NewsTranslationFailure.engineError,
        _combinedMessage(
          onlineFailure,
          NewsTranslationException(
            NewsTranslationFailure.engineError,
            NewsTranslationMessages.engineError,
          ),
        ),
      );
    }
  }

  /// The copy that names both reasons.
  ///
  /// The reader learns which way failed and why, so a phone that is
  /// online but cannot reach the service is not sent to check a network
  /// that works.
  String _combinedMessage(
    NewsTranslationException online,
    NewsTranslationException offline,
  ) {
    return '联网翻译不可用（${_reason(online)}）；'
        '设备端离线翻译同样不可用（${_reason(offline)}）';
  }

  /// The reason of a failure without the final full stop.
  String _reason(NewsTranslationException error) {
    final message = error.message.trim();
    if (message.endsWith('。')) {
      return message.substring(0, message.length - 1);
    }
    return message;
  }

  @override
  void close() {
    _client?.close();
    _client = null;
    offline.close();
  }

  Future<OnlineNewsTranslator> _resolveClient() async {
    final current = await settings.current();
    final existing = _client;
    if (existing != null && _sameSettings(_clientSettings, current)) {
      return existing;
    }
    existing?.close();
    final created = _clientFactory(current);
    _client = created;
    _clientSettings = current;
    return created;
  }

  /// True when the client of the moment fits the settings in use.
  ///
  /// Every field is compared, the key of the reader included. The old
  /// code only remembered whether a key was there, so a key that was
  /// replaced kept being ignored until the app was started again.
  static bool _sameSettings(TranslationSettings? a, TranslationSettings b) {
    if (a == null) return false;
    return a.channel == b.channel &&
        a.baseUrl == b.baseUrl &&
        a.apiKey == b.apiKey &&
        a.model == b.model;
  }

  static OnlineNewsTranslator _defaultClient(TranslationSettings settings) {
    if (settings.channel == TranslationChannel.customService) {
      if (settings.hasCustomService) {
        return CustomChatNewsTranslator(
          baseUrl: settings.baseUrl,
          apiKey: settings.apiKey,
          model: settings.model,
        );
      }
      // The reader chose a service of their own but did not finish the
      // setup. The public service is not used in its place without a
      // word: the reader would see the answer of another service and
      // would be sent back to a place they had already filled in.
      return IncompleteCustomServiceTranslator();
    }
    return PublicMemoryNewsTranslator();
  }
}
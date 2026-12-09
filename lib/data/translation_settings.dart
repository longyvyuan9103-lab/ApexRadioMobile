import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:sqflite/sqflite.dart';

/// Which translation channel the reader uses.
enum TranslationChannel {
  /// A public service that needs no key.
  publicService,

  /// A service of the reader's own, with a key.
  customService,
}

/// How the Chinese copy of the news is produced.
class TranslationSettings {
  const TranslationSettings({
    this.channel = TranslationChannel.publicService,
    this.baseUrl = '',
    this.apiKey = '',
    this.model = 'deepseek-chat',
    this.onlineFirst = true,
  });

  final TranslationChannel channel;

  /// The address of the service, when the reader brings one.
  final String baseUrl;

  /// The key of the service. It stays on the device.
  final String apiKey;

  /// The model of the service.
  final String model;

  /// True when the network service is tried before the device engine.
  final bool onlineFirst;

  bool get hasCredentials => apiKey.trim().isNotEmpty;

  bool get hasCustomService =>
      channel == TranslationChannel.customService &&
      hasCredentials &&
      baseUrl.trim().isNotEmpty;

  TranslationSettings copyWith({
    TranslationChannel? channel,
    String? baseUrl,
    String? apiKey,
    String? model,
    bool? onlineFirst,
  }) {
    return TranslationSettings(
      channel: channel ?? this.channel,
      baseUrl: baseUrl ?? this.baseUrl,
      apiKey: apiKey ?? this.apiKey,
      model: model ?? this.model,
      onlineFirst: onlineFirst ?? this.onlineFirst,
    );
  }
}

/// Where the settings are kept.
abstract class TranslationSettingsStore {
  Future<TranslationSettings> load();

  Future<void> save(TranslationSettings settings);

  Future<void> close() async {}
}

/// Keeps the settings in a small database of the device.
///
/// The key of the service is written to the device only. It is never part
/// of the source, of the log or of a delivery.
class SqfliteTranslationSettingsStore extends TranslationSettingsStore {
  SqfliteTranslationSettingsStore({this.databaseName = 'apex_radio_settings.db'});

  final String databaseName;
  Database? _database;

  Future<Database> _open() async {
    final existing = _database;
    if (existing != null) return existing;
    final database = await openDatabase(
      databaseName,
      version: 1,
      onCreate: (db, version) async {
        const statement = 'CREATE TABLE IF NOT EXISTS apex_radio_settings '
            '(name TEXT PRIMARY KEY, value TEXT NOT NULL)';
        await db.execute(statement);
      },
    );
    _database = database;
    return database;
  }

  @override
  Future<TranslationSettings> load() async {
    try {
      final database = await _open();
      final rows = await database.query('apex_radio_settings');
      final values = <String, String>{};
      for (final row in rows) {
        final name = row['name'];
        final value = row['value'];
        if (name is String && value is String) values[name] = value;
      }
      return TranslationSettings(
        channel: values['channel'] == TranslationChannel.customService.name
            ? TranslationChannel.customService
            : TranslationChannel.publicService,
        baseUrl: values['baseUrl'] ?? '',
        apiKey: values['apiKey'] ?? '',
        model: values['model'] ?? 'deepseek-chat',
        onlineFirst: values['onlineFirst'] != 'false',
      );
    } on Object {
      return const TranslationSettings();
    }
  }

  @override
  Future<void> save(TranslationSettings settings) async {
    final database = await _open();
    final entries = <String, String>{
      'channel': settings.channel.name,
      'baseUrl': settings.baseUrl,
      'apiKey': settings.apiKey,
      'model': settings.model,
      'onlineFirst': settings.onlineFirst ? 'true' : 'false',
    };
    for (final entry in entries.entries) {
      await database.insert(
        'apex_radio_settings',
        {'name': entry.key, 'value': entry.value},
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    }
  }

  @override
  Future<void> close() async {
    final database = _database;
    _database = null;
    await database?.close();
  }
}

/// Keeps the settings in memory, for the tests.
class InMemoryTranslationSettingsStore extends TranslationSettingsStore {
  InMemoryTranslationSettingsStore([this.settings = const TranslationSettings()]);

  TranslationSettings settings;

  @override
  Future<TranslationSettings> load() async => settings;

  @override
  Future<void> save(TranslationSettings next) async {
    settings = next;
  }
}

/// Holds the settings the reader chose and tells the pages about a change.
class TranslationSettingsController extends ChangeNotifier {
  TranslationSettingsController({TranslationSettingsStore? store})
      : _store = store ?? SqfliteTranslationSettingsStore();

  final TranslationSettingsStore _store;
  TranslationSettings _settings = const TranslationSettings();
  bool _loaded = false;

  TranslationSettings get settings => _settings;

  /// True when the network service is tried before the device engine.
  bool get onlineFirst => _settings.onlineFirst;

  bool get loaded => _loaded;

  /// The settings that are in use right now.
  Future<TranslationSettings> current() async {
    if (!_loaded) await load();
    return _settings;
  }

  Future<void> load() async {
    try {
      _settings = await _store.load();
    } on Object {
      _settings = const TranslationSettings();
    }
    _loaded = true;
    notifyListeners();
  }

  Future<void> save(TranslationSettings next) async {
    _settings = next;
    notifyListeners();
    try {
      await _store.save(next);
    } on Object {
      // The setting stays in memory even when the device refused it.
    }
  }

  @override
  void dispose() {
    unawaited(_store.close());
    super.dispose();
  }
}
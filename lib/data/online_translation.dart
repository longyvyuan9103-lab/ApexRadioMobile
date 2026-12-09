import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'news_translator.dart';

/// A translation service that answers over the network.
abstract class OnlineNewsTranslator {
  OnlineNewsTranslator({this.injectedClient});

  /// The client the service was given, when one was given.
  HttpClient? injectedClient;

  /// The client of the service. It is made when the first request needs it.
  HttpClient get httpClient => injectedClient ??= HttpClient();

  /// Checks that the service can be reached.
  Future<void> prepare();

  /// Translates one piece of English text into Chinese.
  Future<String> translate(String text);

  void close() {
    injectedClient?.close(force: true);
  }
}

/// The public translation service that needs no key.
///
/// The service is free and needs no account, so the reader can use the
/// translation right away. It has a daily limit for anonymous use;
/// when the limit is reached the service answers with an error and the
/// engine of the device takes over.
class PublicMemoryNewsTranslator extends OnlineNewsTranslator {
  PublicMemoryNewsTranslator({
    super.injectedClient,
    this.endpoint = 'https://api.mymemory.translated.net/get',
  });

  final String endpoint;

  /// The language pair of the news: English to Simplified Chinese.
  static const languagePair = 'en|zh-CN';

  @override
  Future<void> prepare() async {
    // A very short text is enough to know that the service answers.
    await _get('Apex Radio');
  }

  @override
  Future<String> translate(String text) async {
    final source = text.trim();
    if (source.isEmpty) return '';
    final data = await _get(source);
    final response = data['responseData'];
    final translated = response is Map ? response['translatedText'] : null;
    if (translated is! String || translated.trim().isEmpty) {
      throw const NewsTranslationException(
        NewsTranslationFailure.serviceError,
        '联网翻译服务没有返回译文。',
      );
    }
    return translated.trim();
  }

  Future<Map<String, dynamic>> _get(String text) async {
    final uri = Uri.parse(endpoint).replace(
      queryParameters: {'q': text, 'langpair': languagePair},
    );
    HttpClientRequest request;
    try {
      request = await httpClient.getUrl(uri).timeout(const Duration(seconds: 12));
    } on Object {
      throw const NewsTranslationException(
        NewsTranslationFailure.networkUnavailable,
        '网络连接超时。',
      );
    }
    try {
      request.headers.set(HttpHeaders.acceptHeader, 'application/json');
      final response = await request.close().timeout(const Duration(seconds: 12));
      final body = await response.transform(utf8.decoder).join();
      if (response.statusCode != 200) {
        throw NewsTranslationException(
          NewsTranslationFailure.serviceError,
          '联网翻译服务返回 ${response.statusCode}。',
        );
      }
      final decoded = jsonDecode(body);
      if (decoded is! Map<String, dynamic>) {
        throw const NewsTranslationException(
          NewsTranslationFailure.serviceError,
          '联网翻译服务返回了无法识别的内容。',
        );
      }
      final status = decoded['responseStatus'];
      if (status is int && status != 200) {
        throw const NewsTranslationException(
          NewsTranslationFailure.serviceError,
          '联网翻译服务暂时不可用，请稍后重试。',
        );
      }
      return decoded;
    } on NewsTranslationException {
      rethrow;
    } on SocketException {
      throw const NewsTranslationException(
        NewsTranslationFailure.networkUnavailable,
        '网络连接超时。',
      );
    } on TimeoutException {
      throw const NewsTranslationException(
        NewsTranslationFailure.networkUnavailable,
        '网络连接超时。',
      );
    } on Object {
      throw const NewsTranslationException(
        NewsTranslationFailure.serviceError,
        '联网翻译失败。',
      );
    }
  }
}

/// A translation service of the reader's own, with a key.
///
/// The service speaks the OpenAI chat format, so the reader can point
/// the app at any server that does. The key is only sent to that server
/// and is never written to a log or to a delivery.
class CustomChatNewsTranslator extends OnlineNewsTranslator {
  CustomChatNewsTranslator({
    required this.baseUrl,
    required this.apiKey,
    this.model = 'deepseek-chat',
    super.injectedClient,
  });

  final String baseUrl;
  final String apiKey;
  final String model;

  /// The instruction that keeps the translation a translation.
  static const instruction =
      'You translate Formula 1 news from English into Simplified Chinese. '
      'Keep names, numbers, lap counts and team names in the form they are '
      'written. Answer with the Chinese translation only, no notes.';

  @override
  Future<void> prepare() async {
    // A tiny request is enough to know that the key and the server work.
    await _chat('Apex Radio');
  }

  @override
  Future<String> translate(String text) async {
    final source = text.trim();
    if (source.isEmpty) return '';
    return _chat(source);
  }

  Future<String> _chat(String text) async {
    final uri = _endpoint();
    HttpClientRequest request;
    try {
      request = await httpClient.postUrl(uri).timeout(const Duration(seconds: 15));
    } on Object {
      throw const NewsTranslationException(
        NewsTranslationFailure.networkUnavailable,
        '网络连接超时。',
      );
    }
    try {
      request.headers.set(HttpHeaders.contentTypeHeader, 'application/json');
      request.headers.set(HttpHeaders.authorizationHeader, 'Bearer $apiKey');
      request.write(
        jsonEncode({
          'model': model,
          'temperature': 0,
          'messages': [
            {'role': 'system', 'content': instruction},
            {'role': 'user', 'content': text},
          ],
        }),
      );
      final response = await request.close().timeout(const Duration(seconds: 20));
      final body = await response.transform(utf8.decoder).join();
      if (response.statusCode != 200) {
        throw NewsTranslationException(
          NewsTranslationFailure.serviceError,
          '联网翻译服务返回 ${response.statusCode}。',
        );
      }
      final decoded = jsonDecode(body);
      if (decoded is! Map<String, dynamic>) {
        throw const NewsTranslationException(
          NewsTranslationFailure.serviceError,
          '联网翻译服务返回了无法识别的内容。',
        );
      }
      final choices = decoded['choices'];
      final message = choices is List && choices.isNotEmpty
          ? choices.first
          : null;
      final content = message is Map ? message['message'] : null;
      final answer = content is Map ? content['content'] : null;
      if (answer is! String || answer.trim().isEmpty) {
        throw const NewsTranslationException(
          NewsTranslationFailure.serviceError,
          '联网翻译服务没有返回译文。',
        );
      }
      return answer.trim();
    } on NewsTranslationException {
      rethrow;
    } on SocketException {
      throw const NewsTranslationException(
        NewsTranslationFailure.networkUnavailable,
        '网络连接超时。',
      );
    } on TimeoutException {
      throw const NewsTranslationException(
        NewsTranslationFailure.networkUnavailable,
        '网络连接超时。',
      );
    } on Object {
      throw const NewsTranslationException(
        NewsTranslationFailure.serviceError,
        '联网翻译失败。',
      );
    }
  }

  Uri _endpoint() {
    var base = baseUrl.trim();
    while (base.endsWith('/')) {
      base = base.substring(0, base.length - 1);
    }
    if (base.endsWith('/chat/completions')) return Uri.parse(base);
    if (!base.endsWith('/v1')) base = '$base/v1';
    return Uri.parse('$base/chat/completions');
  }
}
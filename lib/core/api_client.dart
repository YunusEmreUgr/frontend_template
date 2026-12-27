import 'dart:async';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../app_config.dart';
import 'l10n.dart';

class ApiException implements Exception {
  const ApiException(this.message, {this.status = 0, this.code = '', this.fields = const {}});
  final String message;
  final int status;
  final String code;

  /// Alan adi -> ilk hata
  final Map<String, String> fields;

  factory ApiException.from(DioException e) {
    final body = e.response?.data;
    final error = body is Map ? body['error'] : null;
    if (e.response == null) return ApiException(t('Sunucuya ulaşılamıyor. Bağlantınızı kontrol edin.'));
    final details = error is Map && error['details'] is Map ? error['details'] as Map : const {};
    final fields = {for (final d in details.entries) _camel('${d.key}'): '${(d.value as List).first}'};
    return ApiException(fields.values.firstOrNull ?? (error is Map ? '${error['message']}' : t('İşlem tamamlanamadı.')),
        status: e.response!.statusCode ?? 0, code: error is Map ? '${error['code']}' : '', fields: fields);
  }
  static String _camel(String s) => s.isEmpty ? s : s[0].toLowerCase() + s.substring(1);

  @override
  String toString() => message;
}

abstract class TokenStore {
  Future<String?> read();
  Future<void> write(String? token);
}

/// iOS Keychain / Android Keystore. Webde kullanilmaz: orada anahtar HttpOnly cerezde durur.
class SecureTokenStore implements TokenStore {
  static const _storage = FlutterSecureStorage(iOptions: IOSOptions(accessibility: KeychainAccessibility.first_unlock_this_device));
  static const _key = 'refresh_token';
  @override
  Future<String?> read() async {
    try {
      return await _storage.read(key: _key);
    } catch (_) {
      return null; // Cihaz degisimi gibi nedenlerle cozulemeyen kayit: yeniden giris istenir
    }
  }

  @override
  Future<void> write(String? token) => token == null ? _storage.delete(key: _key) : _storage.write(key: _key, value: token);
}

/// Tum istekler buradan gecer. Erisim jetonu bellekte tutulur; suresi dolunca bir kez yenilenir
/// ve ayni anda bekleyen istekler ayni yenilemeyi paylasir.
class ApiClient {
  ApiClient(this._store, {Dio? dio}) : _dio = dio ?? Dio() {
    _dio.options
      ..baseUrl = '${AppConfig.apiUrl}/api/v1'
      ..connectTimeout = const Duration(seconds: 10)
      ..receiveTimeout = const Duration(seconds: 20);
    if (kIsWeb) _dio.options.extra['withCredentials'] = true;
  }

  final Dio _dio;
  final TokenStore _store;
  String? _access;
  Future<bool>? _refreshing;
  String deviceName = '';
  void Function()? onSessionEnded;

  Future<void> saveTokens(Map<String, dynamic> tokens) async {
    _access = tokens['accessToken'] as String;
    if (!kIsWeb) await _store.write(tokens['refreshToken'] as String?);
  }

  Future<void> clear() async {
    _access = null;
    await _store.write(null);
  }

  /// Uygulama acilisinda kayitli oturumu surdurur.
  Future<bool> resume() => _refresh();

  Future<String?> readRefreshToken() => kIsWeb ? Future.value() : _store.read();

  Future<bool> _refresh() => _refreshing ??= _doRefresh().whenComplete(() => _refreshing = null);

  Future<bool> _doRefresh() async {
    for (var attempt = 0; attempt < 3; attempt++) {
      final token = await readRefreshToken();
      if (!kIsWeb && token == null) return false;
      try {
        final response = await _dio.post('/auth/refresh', data: {'refreshToken': token}, options: Options(headers: _headers()));
        await saveTokens(Map<String, dynamic>.from(response.data['data']));
        return true;
      } on DioException catch (e) {
        final status = e.response?.statusCode;
        if (status == 409) {
          await Future.delayed(const Duration(milliseconds: 400));
          continue;
        }
        // Ag kesintisinde oturumu silme; yalnizca sunucu reddederse kapat
        if (status == 401) {
          await clear();
          return false;
        }
        throw ApiException.from(e);
      }
    }
    return false;
  }

  Map<String, String> _headers() => {
        'Accept-Language': isEnglish ? 'en-US' : 'tr-TR',
        if (kIsWeb) 'X-Client': 'web',
        if (deviceName.isNotEmpty) 'X-Device-Name': deviceName,
        if (_access != null) 'Authorization': 'Bearer $_access',
      };

  Future<dynamic> _send(String method, String path, {Object? body, Map<String, dynamic>? query}) async {
    Future<Response> go() => _dio.request(path, data: body is FormData ? body.clone() : body, queryParameters: query, options: Options(method: method, headers: _headers()));
    try {
      return (await go()).data['data'];
    } on DioException catch (e) {
      if (e.response?.statusCode != 401 || _access == null) throw ApiException.from(e);
      if (!await _refresh()) {
        onSessionEnded?.call();
        throw ApiException.from(e);
      }
      try {
        return (await go()).data['data'];
      } on DioException catch (again) {
        throw ApiException.from(again);
      }
    }
  }

  Future<dynamic> get(String path, [Map<String, dynamic>? query]) => _send('GET', path, query: query);
  Future<dynamic> post(String path, [Object? body]) => _send('POST', path, body: body ?? {});
  Future<dynamic> put(String path, Object body) => _send('PUT', path, body: body);
  Future<dynamic> delete(String path) => _send('DELETE', path);

  Future<String> upload(Uint8List bytes) async {
    final result = await _send('POST', '/files', body: FormData.fromMap({'file': MultipartFile.fromBytes(bytes, filename: 'upload')}));
    return result['url'] as String;
  }

  /// Sunucudaki dosya yolunu tam adrese cevirir; http(s) disindaki adresleri reddeder.
  static String? fileUrl(Object? value) {
    final url = value?.toString() ?? '';
    if (url.startsWith('/uploads/')) return '${AppConfig.apiUrl}$url';
    return url.startsWith('https://') || url.startsWith('http://') ? url : null;
  }
}

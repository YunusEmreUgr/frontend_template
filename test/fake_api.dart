import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:flutter/services.dart';
import 'package:frontend_template/core/api_client.dart';

class MemoryStore implements TokenStore {
  MemoryStore([this.token]);
  String? token;
  @override
  Future<String?> read() async => token;
  @override
  Future<void> write(String? value) async => token = value;
}

typedef Handler = (int, Object?) Function(RequestOptions);

/// Gercek ag yerine gecer; istemcinin kendisi oldugu gibi calisir.
class FakeServer implements HttpClientAdapter {
  FakeServer(this.routes);
  final Map<String, Handler> routes;
  final requests = <RequestOptions>[];

  @override
  Future<ResponseBody> fetch(RequestOptions options, Stream<Uint8List>? body, Future<void>? cancel) async {
    requests.add(options);
    final handler = routes['${options.method} ${options.path}'];
    final (status, data) = handler?.call(options) ?? (404, {'success': false, 'error': {'code': 'not_found', 'message': 'yok: ${options.method} ${options.path}'}});
    return ResponseBody.fromString(jsonEncode(data), status, headers: {'content-type': ['application/json']});
  }

  @override
  void close({bool force = false}) {}
}

(int, Object?) ok(Object? data) => (200, {'success': true, 'data': data});
(int, Object?) failure(int status, String code, [String message = 'hata']) => (status, {'success': false, 'error': {'code': code, 'message': message}});
Map<String, Object?> tokens(String n) => {'accessToken': 'access-$n', 'refreshToken': 'refresh-$n'};

const user = {'userId': 1, 'firstName': 'Ada', 'lastName': 'Test', 'email': 'ada@example.com', 'roles': ['User'], 'hasPassword': true, 'twoFactorEnabled': false};
Map<String, Object?> config({bool maintenance = false, String? minVersion}) => {
      'maintenance': maintenance, 'minVersion': minVersion,
      'features': {for (final f in ['google', 'twoFactor', 'notifications', 'uploads']) f: {'enabled': true, 'configured': f != 'google'}},
    };
Map<String, Object?> page(List<Object?> items, {bool more = false}) => {'items': items, 'hasNextPage': more};

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend_template/core/api_client.dart';
import 'package:frontend_template/core/session.dart';
import 'fake_api.dart';

void main() {
  (ApiClient, FakeServer, MemoryStore) build(Map<String, Handler> routes, [String? token = 'refresh-0']) {
    final server = FakeServer(routes);
    final store = MemoryStore(token);
    return (ApiClient(store, dio: Dio()..httpClientAdapter = server), server, store);
  }

  test('suresi dolan jeton bir kez yenilenir, bekleyen isteklerin hepsi tamamlanir', () async {
    var n = 0;
    final (api, server, store) = build({
      'POST /auth/refresh': (_) => ok(tokens('${++n}')),
      'GET /notes': (r) => r.headers['Authorization'] == 'Bearer access-2' ? ok('tamam') : failure(401, 'authentication_failed'),
    });
    await api.resume();
    expect(await Future.wait([for (var i = 0; i < 5; i++) api.get('/notes')]), everyElement('tamam'));
    expect(server.requests.where((r) => r.path == '/auth/refresh').length, 2);
    expect(store.token, 'refresh-2');
  });

  test('sunucu oturumu reddederse anahtar silinir ve haber verilir', () async {
    var first = true, ended = false;
    final (api, _, store) = build({
      'POST /auth/refresh': (_) { if (first) { first = false; return ok(tokens('1')); } return failure(401, 'authentication_failed'); },
      'GET /notes': (_) => failure(401, 'authentication_failed'),
    });
    api.onSessionEnded = () => ended = true;
    await api.resume();
    await expectLater(api.get('/notes'), throwsA(isA<ApiException>()));
    expect((store.token, ended), (null, true));
  });

  test('sunucu arizasi oturumu silmez', () async {
    final (api, _, store) = build({'POST /auth/refresh': (_) => failure(500, 'unexpected_error')});
    await expectLater(api.resume(), throwsA(isA<ApiException>()));
    expect(store.token, 'refresh-0');
  });

  test('es zamanli yenileme cakismasinda tekrar denenir', () async {
    var n = 0;
    final (api, _, _) = build({'POST /auth/refresh': (_) => n++ == 0 ? failure(409, 'refresh_race') : ok(tokens('9'))});
    expect(await api.resume(), isTrue);
  });

  test('guvensiz adresler acilmaz', () {
    expect(ApiClient.fileUrl('javascript:alert(1)'), isNull);
    expect(ApiClient.fileUrl('/uploads/a.png'), endsWith('/uploads/a.png'));
  });

  test('surum karsilastirmasi', () {
    expect(Session.isOlder('1.2.9', '1.10.0'), isTrue);
    expect(Session.isOlder('2.0.0+5', '1.9.9'), isFalse);
    expect(Session.isOlder('1.0.0', null), isFalse);
  });
}

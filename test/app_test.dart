import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend_template/app_config.dart';
import 'package:frontend_template/core/api_client.dart';
import 'package:frontend_template/core/preferences.dart';
import 'package:frontend_template/core/session.dart';
import 'package:frontend_template/main.dart';
import 'package:frontend_template/screens/auth/login_screen.dart';
import 'package:frontend_template/screens/home_screen.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'fake_api.dart';

final base = <String, Handler>{
  'GET /app/config': (_) => ok(config()),
  'GET /account': (_) => ok(user),
  'GET /notifications/unread': (_) => ok({'count': 2}),
  'GET /products': (_) => ok(page([{'id': 1, 'name': 'Çok uzun adı olan bir örnek ürün kaydı', 'price': 1450.5, 'categoryId': 1}])),
  'GET /categories': (_) => ok(page([{'id': 1, 'name': 'Ekipman'}])),
  'GET /notes': (_) => ok(page([{'id': 7, 'title': 'İlk not', 'content': 'metin', 'priority': 'high', 'dueDate': '2027-01-15', 'done': false}])),
};

Future<FakeServer> pump(WidgetTester tester, {Map<String, Handler> routes = const {}, String? token = 'refresh-0', bool onboarded = true, Size size = const Size(390, 844)}) async {
  tester.view..physicalSize = size..devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  SharedPreferences.setMockInitialValues({'onboarded': onboarded, 'language': 'tr'});
  final server = FakeServer({...base, 'POST /auth/refresh': (_) => ok(tokens('1')), ...routes});
  final session = Session(ApiClient(MemoryStore(token), dio: Dio()..httpClientAdapter = server));
  final prefs = Preferences(await SharedPreferences.getInstance());
  await tester.pumpWidget(App(preferences: prefs, session: session));
  await tester.runAsync(session.start);
  await settle(tester);
  return server;
}

Future<void> settle(WidgetTester tester) async {
  for (var i = 0; i < 4; i++) {
    await tester.runAsync(() => Future.delayed(const Duration(milliseconds: 20)));
    await tester.pump(const Duration(milliseconds: 400));
  }
}

void main() {
  testWidgets('kayitli oturum ana sayfayi acar, moduller gezilir', (tester) async {
    await pump(tester);
    expect(find.text('Merhaba, Ada'), findsOneWidget);
    await tester.tap(find.descendant(of: find.byType(NavigationBar), matching: find.text('Ürünler')));
    await settle(tester);
    expect(find.text('1.450,50 ₺'), findsWidgets);
    expect(find.widgetWithText(FilterChip, 'Ekipman'), findsOneWidget);
    expect(find.widgetWithText(FloatingActionButton, 'Ürün ekle'), findsNothing);
  });

  testWidgets('not ekleme formu dogrular ve dogru govdeyi gonderir', (tester) async {
    final server = await pump(tester, routes: {'POST /notes': (_) => ok({'id': 8})});
    await tester.tap(find.descendant(of: find.byType(NavigationBar), matching: find.text('Notlar')));
    await settle(tester);
    await tester.tap(find.byType(FloatingActionButton));
    await settle(tester);
    await tester.tap(find.text('Kaydet'));
    await settle(tester);
    expect(find.text('Bu alan gerekli.'), findsOneWidget);
    await tester.enterText(find.widgetWithText(TextFormField, 'Başlık'), 'Yeni');
    await tester.tap(find.text('Kaydet'));
    await settle(tester);
    final sent = server.requests.lastWhere((r) => r.method == 'POST' && r.path == '/notes').data as Map;
    expect(sent, {'priority': 'normal', 'dueDate': null, 'done': false, 'title': 'Yeni', 'content': null});
    expect(find.text('Kaydet'), findsNothing);
  });

  testWidgets('iki adimli giris kodu sorar ve tamamlar', (tester) async {
    await pump(tester, token: null, routes: {
      'POST /auth/login': (_) => ok({'tokens': null, 'nextStep': 'mfa', 'mfaToken': 'bilet'}),
      'POST /auth/mfa': (r) => (r.data as Map)['mfaToken'] == 'bilet' ? ok({'tokens': tokens('5'), 'user': user}) : failure(400, 'invalid_code'),
    });
    await tester.enterText(find.widgetWithText(TextFormField, 'E-posta'), 'ada@example.com');
    await tester.enterText(find.widgetWithText(TextFormField, 'Şifre'), 'Deneme-1234');
    await tester.tap(find.text('Giriş yap'));
    await settle(tester);
    await tester.enterText(find.byType(TextFormField).last, '123456');
    await tester.tap(find.text('Doğrula'));
    await settle(tester);
    expect(find.text('Merhaba, Ada'), findsOneWidget);
  });

  testWidgets('yanlis sifre iletisi gorunur, varsayilan sifre doldurulmaz', (tester) async {
    await pump(tester, token: null, routes: {'POST /auth/login': (_) => failure(401, 'authentication_failed', 'E-posta veya şifre hatalı.')});
    expect(tester.widgetList<EditableText>(find.byType(EditableText)).every((e) => e.controller.text.isEmpty), isTrue);
    expect(find.text('Google ile devam et (ayar eksik)'), findsOneWidget);
    await tester.enterText(find.widgetWithText(TextFormField, 'E-posta'), 'ada@example.com');
    await tester.enterText(find.widgetWithText(TextFormField, 'Şifre'), 'x');
    await tester.tap(find.text('Giriş yap'));
    await settle(tester);
    expect(find.text('E-posta veya şifre hatalı.'), findsOneWidget);
  });

  testWidgets('bakim, zorunlu guncelleme ve tanitim ekranlari', (tester) async {
    await pump(tester, routes: {'GET /app/config': (_) => ok(config(maintenance: true))});
    expect(find.textContaining('bakımda'), findsOneWidget);
    await pump(tester, routes: {'GET /app/config': (_) => ok(config(minVersion: '9.0.0'))});
    expect(find.textContaining('güncelleyin'), findsOneWidget);
    await pump(tester, onboarded: false);
    expect(find.text('Atla'), findsOneWidget);
  });

  testWidgets('hesap sayfalari kucuk ekranda tasmaz', (tester) async {
    await pump(tester, size: const Size(320, 568));
    await tester.tap(find.text('Hesap'));
    await settle(tester);
    for (final item in ['Profili düzenle', 'Şifre değiştir', 'İki adımlı doğrulama']) {
      await tester.scrollUntilVisible(find.text(item), 80, scrollable: find.byType(Scrollable).last);
      await tester.tap(find.text(item));
      await settle(tester);
      expect(tester.takeException(), isNull);
      await tester.tap(find.byType(BackButton));
      await settle(tester);
    }
  });

  for (final size in [const Size(320, 640), const Size(1200, 800)]) {
    testWidgets('tum giris ve ana sayfa duzenleri ${size.width.toInt()} genislikte tasmaz', (tester) async {
      await pump(tester, size: size);
      expect(tester.takeException(), isNull, reason: 'ilk sayfa');
      final session = tester.element(find.byType(HomeScreen).first).read<Session>();
      for (final page in [for (final s in LoginStyle.values) LoginScreen(style: s), for (final s in HomeStyle.values) HomeScreen(style: s, onOpenModule: (_) {})]) {
        await tester.pumpWidget(ChangeNotifierProvider.value(value: session, child: MaterialApp(home: page)));
        await settle(tester);
        final error = tester.takeException(); expect(error == null ? null : (error as FlutterError).toStringDeep(), isNull, reason: page is LoginScreen ? '${page.style}' : '${(page as HomeScreen).style}');
      }
    });
  }
}

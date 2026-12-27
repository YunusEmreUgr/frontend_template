import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

enum LoginStyle { simple, hero, card }
enum HomeStyle { dashboard, tiles, feed }
enum NavStyle { bottomBar, drawer }

/// Uygulamanin adi, renkleri ve ekran duzenleri buradan secilir.
/// Genis ekranlarda alt menu otomatik olarak yan menuye donusur.
abstract final class AppConfig {
  static const name = 'Uygulamam';
  static const seedColor = Color(0xFF0F6E5C);
  static const double radius = 12;
  static const currency = '₺';

  static const loginStyle = LoginStyle.hero;
  static const homeStyle = HomeStyle.dashboard;
  static const navStyle = NavStyle.bottomBar;

  /// Bos liste tanitim ekranlarini kapatir.
  static const onboarding = [
    (icon: Icons.inventory_2_outlined, title: 'Her şey elinizin altında', body: 'Ürünlere göz atın, kategorilere göre süzün ve hızlıca arayın.'),
    (icon: Icons.checklist_rounded, title: 'Notlarınızı düzenleyin', body: 'Öncelik ve tarih verin. Notlarınızı yalnızca siz görürsünüz.'),
  ];

  static const _apiUrl = String.fromEnvironment('API_URL');

  /// Yayin derlemesi: flutter build appbundle --dart-define=API_URL=https://api.alanadiniz.com
  static String get apiUrl {
    if (_apiUrl.isNotEmpty) {
      if (kReleaseMode && !_apiUrl.startsWith('https://')) throw StateError('Yayın sürümünde API_URL https ile başlamalı.');
      return _apiUrl;
    }
    if (kReleaseMode) throw StateError('Yayın derlemesinde --dart-define=API_URL=https://... verilmeli.');
    return !kIsWeb && defaultTargetPlatform == TargetPlatform.android ? 'http://10.0.2.2:5212' : 'http://localhost:5212';
  }
}

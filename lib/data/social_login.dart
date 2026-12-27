import 'dart:convert';
import 'dart:math';
import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:sign_in_with_apple/sign_in_with_apple.dart';
import '../core/api_client.dart';
import '../core/l10n.dart';
import '../core/session.dart';

/// Saglayicidan kimlik jetonu alir; jetonu her zaman sunucu dogrular.
class SocialLogin {
  SocialLogin(this.session);
  final Session session;
  static Future<void>? _googleReady;

  static bool get appleSupported => !kIsWeb && (defaultTargetPlatform == TargetPlatform.iOS || defaultTargetPlatform == TargetPlatform.macOS);

  /// Kullanici vazgecerse null doner.
  Future<Map<String, dynamic>?> google() async {
    final config = session.config!;
    if (!config.ready('google')) throw ApiException(t('Google girişi henüz yapılandırılmadı.'));
    final google = GoogleSignIn.instance;
    if (!google.supportsAuthenticate()) throw ApiException(t('Google girişi bu platformda desteklenmiyor. Mobil uygulamayı kullanın.'));
    try {
      await (_googleReady ??= google.initialize(clientId: defaultTargetPlatform == TargetPlatform.iOS ? config.googleIosClientId : null, serverClientId: config.googleWebClientId));
      final account = await google.authenticate();
      return Map<String, dynamic>.from(await session.api.post('/auth/google', {'idToken': account.authentication.idToken}));
    } on GoogleSignInException catch (e) {
      if (e.code == GoogleSignInExceptionCode.canceled) return null;
      throw ApiException(t('Google ile giriş tamamlanamadı.'));
    }
  }

  Future<Map<String, dynamic>?> apple() async {
    if (!session.config!.ready('apple')) throw ApiException(t('Apple girişi henüz yapılandırılmadı.'));
    // Tek kullanimlik deger, ele gecirilen jetonun yeniden kullanilmasini engeller
    final random = Random.secure();
    final nonce = List.generate(32, (_) => random.nextInt(16).toRadixString(16)).join();
    try {
      final credential = await SignInWithApple.getAppleIDCredential(
          scopes: [AppleIDAuthorizationScopes.email, AppleIDAuthorizationScopes.fullName], nonce: sha256.convert(utf8.encode(nonce)).toString());
      return Map<String, dynamic>.from(await session.api.post('/auth/apple',
          {'identityToken': credential.identityToken, 'firstName': credential.givenName, 'lastName': credential.familyName, 'nonce': nonce}));
    } on SignInWithAppleAuthorizationException catch (e) {
      if (e.code == AuthorizationErrorCode.canceled) return null;
      throw ApiException(t('Apple ile giriş tamamlanamadı.'));
    }
  }
}

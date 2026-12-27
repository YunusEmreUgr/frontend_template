import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'api_client.dart';

enum SessionState { loading, offline, signedOut, signedIn }

class PublicConfig {
  PublicConfig(Map<String, dynamic> json)
      : maintenance = json['maintenance'] == true,
        maintenanceMessage = json['maintenanceMessage'] as String?,
        minVersion = json['minVersion'] as String?,
        supportEmail = json['supportEmail'] as String?,
        googleWebClientId = json['googleWebClientId'] as String?,
        googleIosClientId = json['googleIosClientId'] as String?,
        products = List<String>.from(json['subscriptionProducts'] ?? const []),
        _features = Map<String, dynamic>.from(json['features'] ?? const {});
  final bool maintenance;
  final String? maintenanceMessage, minVersion, supportEmail, googleWebClientId, googleIosClientId;
  final List<String> products;
  final Map<String, dynamic> _features;

  bool enabled(String id) => _features[id]?['enabled'] == true;
  bool ready(String id) => enabled(id) && _features[id]?['configured'] == true;
}

/// Oturum, kullanici ve sunucu ayarlari. Ekranlar buradaki duruma gore acilir.
class Session extends ChangeNotifier {
  Session(this.api) {
    api.onSessionEnded = () {
      user = null;
      _set(SessionState.signedOut);
    };
  }

  final ApiClient api;
  SessionState state = SessionState.loading;
  PublicConfig? config;
  Map<String, dynamic>? user;
  String version = '0.0.0';
  int unread = 0;

  List<String> get roles => List<String>.from(user?['roles'] ?? const []);
  bool get isPremium => roles.contains('Premium') || roles.contains('Admin');
  bool get needsUpdate => isOlder(version, config?.minVersion);

  Future<void> start() async {
    _set(SessionState.loading);
    try {
      version = (await PackageInfo.fromPlatform()).version;
    } catch (_) {/* Testlerde paket bilgisi yok */}
    try {
      config = PublicConfig(Map<String, dynamic>.from(await api.get('/app/config')));
      if (await api.resume()) {
        await reloadUser();
        _set(SessionState.signedIn);
      } else {
        _set(SessionState.signedOut);
      }
    } on ApiException catch (e) {
      _set(e.status == 0 ? SessionState.offline : SessionState.signedOut);
    }
  }

  /// Giris yanitini isler. Ek adim gerekiyorsa yaniti geri verir, giris tamamsa null doner.
  Future<Map<String, dynamic>?> handleAuth(dynamic result) async {
    final data = Map<String, dynamic>.from(result);
    if (data['tokens'] == null) return data;
    await api.saveTokens(Map<String, dynamic>.from(data['tokens']));
    user = Map<String, dynamic>.from(data['user']);
    _set(SessionState.signedIn);
    refreshUnread();
    return null;
  }

  Future<void> reloadUser() async {
    user = Map<String, dynamic>.from(await api.get('/account'));
    notifyListeners();
    refreshUnread();
  }

  void setUser(dynamic value) {
    user = Map<String, dynamic>.from(value);
    notifyListeners();
  }

  Future<void> refreshUnread() async {
    if (config?.ready('notifications') != true) return;
    try {
      unread = (await api.get('/notifications/unread'))['count'] as int;
      notifyListeners();
    } on ApiException {/* Rozet bir sonraki acilista guncellenir */}
  }

  Future<void> signOut() async {
    try {
      await api.post('/auth/logout', {'refreshToken': await api.readRefreshToken()});
    } on ApiException {/* Cevrimdisi olsa da cihazdaki oturum kapanir */}
    await forget();
  }

  Future<void> forget() async {
    await api.clear();
    user = null;
    unread = 0;
    _set(SessionState.signedOut);
  }

  void _set(SessionState value) {
    state = value;
    notifyListeners();
  }

  @visibleForTesting
  static bool isOlder(String current, String? minimum) {
    if (minimum == null || minimum.isEmpty) return false;
    List<int> parts(String v) => [for (final p in '${v.split('+').first}.0.0'.split('.').take(3)) int.tryParse(p) ?? 0];
    final a = parts(current), b = parts(minimum);
    for (var i = 0; i < 3; i++) {
      if (a[i] != b[i]) return a[i] < b[i];
    }
    return false;
  }
}

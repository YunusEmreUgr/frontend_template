import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'app_config.dart';
import 'core/api_client.dart';
import 'core/l10n.dart';
import 'core/preferences.dart';
import 'core/session.dart';
import 'core/theme.dart';
import 'screens/auth/login_screen.dart';
import 'screens/onboarding_screen.dart';
import 'screens/shell.dart';
import 'widgets/common.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final api = ApiClient(SecureTokenStore())..deviceName = kIsWeb ? 'Web' : defaultTargetPlatform.name;
  runApp(App(preferences: Preferences(await SharedPreferences.getInstance()), session: Session(api)..start()));
}

class App extends StatelessWidget {
  const App({super.key, required this.preferences, required this.session});
  final Preferences preferences;
  final Session session;

  @override
  Widget build(BuildContext context) => MultiProvider(
        providers: [ChangeNotifierProvider.value(value: preferences), ChangeNotifierProvider.value(value: session)],
        child: Consumer2<Preferences, Session>(
          builder: (context, prefs, session, _) => MaterialApp(
            // Oturum acilip kapaninca acik kalan sayfalar da kapanir
            key: ValueKey('${session.state == SessionState.signedIn}-$isEnglish'),
            title: AppConfig.name,
            debugShowCheckedModeBanner: false,
            theme: buildTheme(Brightness.light),
            darkTheme: buildTheme(Brightness.dark),
            themeMode: prefs.theme,
            locale: Locale(isEnglish ? 'en' : 'tr'),
            supportedLocales: const [Locale('tr'), Locale('en')],
            localizationsDelegates: GlobalMaterialLocalizations.delegates,
            home: _home(prefs, session),
          ),
        ),
      );

  Widget _home(Preferences prefs, Session session) {
    final config = session.config;
    if (session.state == SessionState.loading) return const Scaffold(body: Center(child: CircularProgressIndicator()));
    if (session.state == SessionState.offline) {
      return Scaffold(body: StateView(icon: Icons.cloud_off_outlined, text: t('Sunucuya ulaşılamıyor. Bağlantınızı kontrol edin.'), action: t('Tekrar dene'), onAction: session.start));
    }
    if (session.needsUpdate) return Scaffold(body: StateView(icon: Icons.system_update_outlined, text: t('Devam etmek için uygulamayı mağazadan güncelleyin.')));
    if (config != null && config.maintenance && !session.roles.contains('Admin')) {
      final message = config.maintenanceMessage ?? '';
      return Scaffold(body: StateView(icon: Icons.construction_outlined, text: message.isEmpty ? t('Uygulama bakımda. Lütfen daha sonra tekrar deneyin.') : message, action: t('Tekrar dene'), onAction: session.start));
    }
    if (!prefs.onboarded && AppConfig.onboarding.isNotEmpty) return const OnboardingScreen();
    return session.state == SessionState.signedIn ? const Shell() : const LoginScreen();
  }
}

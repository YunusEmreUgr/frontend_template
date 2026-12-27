import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../app_config.dart';
import '../../core/api_client.dart';
import '../../core/l10n.dart';
import '../../core/session.dart';
import '../../data/social_login.dart';
import '../../widgets/common.dart';
import 'code_screens.dart';
import 'register_screen.dart';

/// Giris yanitindaki ek adima gore ilgili ekrani acar.
Future<void> continueAuth(BuildContext context, Map<String, dynamic>? result, {String email = ''}) async {
  if (result == null) return;
  final next = await context.read<Session>().handleAuth(result);
  if (next == null || !context.mounted) return;
  final page = next['nextStep'] == 'mfa' ? MfaScreen(ticket: next['mfaToken'] as String) : EmailCodeScreen(email: email, purpose: CodePurpose.verifyEmail);
  await Navigator.push(context, MaterialPageRoute(builder: (_) => page));
}

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key, this.style = AppConfig.loginStyle});
  final LoginStyle style;
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _form = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _login() async {
    if (!_form.currentState!.validate()) return;
    final email = _email.text.trim();
    final result = await context.read<Session>().api.post('/auth/login', {'email': email, 'password': _password.text});
    if (mounted) await continueAuth(context, Map<String, dynamic>.from(result), email: email);
  }

  Future<void> _social(Future<Map<String, dynamic>?> Function() run) async {
    final result = await run();
    if (mounted) await continueAuth(context, result);
  }

  void _open(Widget page) => Navigator.push(context, MaterialPageRoute(builder: (_) => page));

  @override
  Widget build(BuildContext context) {
    final session = context.watch<Session>();
    final config = session.config;
    final social = SocialLogin(session);
    final theme = Theme.of(context);
    // Yapilandirilmamis saglayici yayinda gizlenir; gelistirmede eksik oldugu gorunur
    bool show(String id) => config?.ready(id) == true || (!kReleaseMode && config?.enabled(id) == true);
    String label(String id, String text) => config?.ready(id) == true ? text : '$text (${t('ayar eksik')})';
    final google = show('google'), apple = SocialLogin.appleSupported && show('apple');

    final fields = [
      AppField(_email, t('E-posta'), keyboard: TextInputType.emailAddress, validator: Check.email, autofill: AutofillHints.username),
      AppField(_password, t('Şifre'), password: true, validator: Check.required, autofill: AutofillHints.password, onSubmitted: () => _login().catchError((Object e) { if (context.mounted) showMessage(context, '$e'); }, test: (e) => e is ApiException)),
      Align(alignment: Alignment.centerRight, child: TextButton(onPressed: () => _open(const ForgotPasswordScreen()), child: Text(t('Şifremi unuttum')))),
      ActionButton(t('Giriş yap'), onPressed: _login),
      if (config?.enabled('emailCode') == true) ActionButton(t('E-posta koduyla giriş yap'), icon: Icons.mail_outline, outlined: true, onPressed: () async => _open(const EmailCodeScreen(purpose: CodePurpose.login))),
      if (google || apple) Row(children: [const Expanded(child: Divider()), Padding(padding: const EdgeInsets.symmetric(horizontal: 12), child: Text(t('veya'))), const Expanded(child: Divider())]),
      if (google) ActionButton(label('google', t('Google ile devam et')), icon: Icons.g_mobiledata, outlined: true, onPressed: () => _social(social.google)),
      if (apple) ActionButton(label('apple', t('Apple ile devam et')), icon: Icons.apple, outlined: true, onPressed: () => _social(social.apple)),
      Wrap(alignment: WrapAlignment.center, crossAxisAlignment: WrapCrossAlignment.center, children: [
        Text(t('Hesabınız yok mu?')),
        TextButton(onPressed: () => _open(const RegisterScreen()), child: Text(t('Kayıt ol'))),
      ]),
    ];
    final title = Text(AppConfig.name, style: theme.textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w700));

    if (widget.style == LoginStyle.simple) return FormPage(formKey: _form, children: [title, Text(t('Hesabınıza giriş yapın.')), ...fields]);

    final body = Form(
      key: _form,
      child: AutofillGroup(child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [for (final f in fields) Padding(padding: const EdgeInsets.only(bottom: 14), child: f)])),
    );
    if (widget.style == LoginStyle.card) {
      return Scaffold(
        backgroundColor: theme.colorScheme.primaryContainer,
        body: SafeArea(child: Center(child: SingleChildScrollView(padding: const EdgeInsets.all(20), child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 440),
          child: Card(color: theme.colorScheme.surface, child: Padding(padding: const EdgeInsets.all(24), child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [title, const SizedBox(height: 24), body]))),
        )))),
      );
    }
    // hero: ustte marka alani, altta form
    return Scaffold(
      body: SingleChildScrollView(
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Container(
            decoration: BoxDecoration(color: theme.colorScheme.primary, borderRadius: const BorderRadius.vertical(bottom: Radius.circular(AppConfig.radius * 2))),
            child: SafeArea(
              bottom: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(28, 56, 28, 40),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(AppConfig.name, style: theme.textTheme.displaySmall?.copyWith(color: theme.colorScheme.onPrimary, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 8),
                  Text(t('Hesabınıza giriş yapın.'), style: theme.textTheme.bodyLarge?.copyWith(color: theme.colorScheme.onPrimary)),
                ]),
              ),
            ),
          ),
          Center(child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 488), child: Padding(padding: const EdgeInsets.all(24), child: body))),
        ]),
      ),
    );
  }
}

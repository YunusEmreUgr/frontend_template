import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/l10n.dart';
import '../../core/session.dart';
import '../../widgets/common.dart';
import 'login_screen.dart';

enum CodePurpose { login, verifyEmail }

/// E-posta koduyla giris ve e-posta dogrulama ayni akisi kullanir.
class EmailCodeScreen extends StatefulWidget {
  const EmailCodeScreen({super.key, required this.purpose, this.email = ''});
  final CodePurpose purpose;
  final String email;
  @override
  State<EmailCodeScreen> createState() => _EmailCodeScreenState();
}

class _EmailCodeScreenState extends State<EmailCodeScreen> {
  final _form = GlobalKey<FormState>();
  late final _email = TextEditingController(text: widget.email);
  final _code = TextEditingController();
  late bool _sent = widget.email.isNotEmpty;
  bool get _isLogin => widget.purpose == CodePurpose.login;
  @override
  void dispose() {
    _email.dispose();
    _code.dispose();
    super.dispose();
  }

  Future<void> _request() async {
    if (!_form.currentState!.validate()) return;
    await context.read<Session>().api.post(_isLogin ? '/auth/code/request' : '/auth/email/request', {'email': _email.text.trim()});
    if (!mounted) return;
    setState(() => _sent = true);
    showMessage(context, t('Adres kayıtlıysa kod gönderildi.'));
  }

  Future<void> _verify() async {
    if (!_form.currentState!.validate()) return;
    final result = await context.read<Session>().api.post(_isLogin ? '/auth/code/verify' : '/auth/email/confirm', {'email': _email.text.trim(), 'code': _code.text.trim()});
    if (mounted) await continueAuth(context, Map<String, dynamic>.from(result));
  }

  @override
  Widget build(BuildContext context) => FormPage(title: _isLogin ? t('E-posta koduyla giriş') : t('E-postanızı doğrulayın'), formKey: _form, children: [
        if (!_sent) AppField(_email, t('E-posta'), keyboard: TextInputType.emailAddress, validator: Check.email, autofill: AutofillHints.email),
        if (_sent) ...[
          Text(t('E-postanıza gelen 6 haneli kodu girin. Kod 10 dakika geçerlidir.')),
          AppField(_code, t('Doğrulama kodu'), keyboard: TextInputType.number, validator: Check.required, autofill: AutofillHints.oneTimeCode),
          ActionButton(t('Doğrula'), onPressed: _verify),
        ],
        ActionButton(_sent ? t('Kodu yeniden gönder') : t('Kod gönder'), outlined: _sent, onPressed: _request),
      ]);
}

class MfaScreen extends StatefulWidget {
  const MfaScreen({super.key, required this.ticket});
  final String ticket;
  @override
  State<MfaScreen> createState() => _MfaScreenState();
}

class _MfaScreenState extends State<MfaScreen> {
  final _form = GlobalKey<FormState>();
  final _code = TextEditingController();
  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  Future<void> _verify() async {
    if (!_form.currentState!.validate()) return;
    final session = context.read<Session>();
    await session.handleAuth(await session.api.post('/auth/mfa', {'mfaToken': widget.ticket, 'code': _code.text.trim()}));
  }

  @override
  Widget build(BuildContext context) => FormPage(title: t('İki adımlı doğrulama'), formKey: _form, children: [
        Text(t('Doğrulama uygulamanızdaki 6 haneli kodu veya bir kurtarma kodunu girin.')),
        AppField(_code, t('Doğrulama kodu'), validator: Check.required, autofill: AutofillHints.oneTimeCode),
        ActionButton(t('Doğrula'), onPressed: _verify),
      ]);
}

class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key});
  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final _form = GlobalKey<FormState>();
  final _email = TextEditingController(), _code = TextEditingController(), _password = TextEditingController();
  bool _sent = false;
  @override
  void dispose() {
    for (final c in [_email, _code, _password]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _request() async {
    if (!_form.currentState!.validate()) return;
    await context.read<Session>().api.post('/auth/password/forgot', {'email': _email.text.trim()});
    if (!mounted) return;
    setState(() => _sent = true);
    showMessage(context, t('Adres kayıtlıysa kod gönderildi.'));
  }

  Future<void> _reset() async {
    if (!_form.currentState!.validate()) return;
    await context.read<Session>().api.post('/auth/password/reset', {'email': _email.text.trim(), 'code': _code.text.trim(), 'newPassword': _password.text});
    if (!mounted) return;
    showMessage(context, t('Şifreniz değişti. Yeni şifrenizle giriş yapın.'));
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) => FormPage(title: t('Şifre sıfırlama'), formKey: _form, children: [
        if (!_sent) ...[
          AppField(_email, t('E-posta'), keyboard: TextInputType.emailAddress, validator: Check.email, autofill: AutofillHints.email),
          ActionButton(t('Kod gönder'), onPressed: _request),
        ] else ...[
          Text(t('E-postanıza gelen 6 haneli kodu girin. Kod 10 dakika geçerlidir.')),
          AppField(_code, t('Doğrulama kodu'), keyboard: TextInputType.number, validator: Check.required, autofill: AutofillHints.oneTimeCode),
          AppField(_password, t('Yeni şifre'), password: true, validator: Check.password, autofill: AutofillHints.newPassword),
          ActionButton(t('Şifreyi değiştir'), onPressed: _reset),
        ],
      ]);
}

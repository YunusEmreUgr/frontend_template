import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/l10n.dart';
import '../../core/session.dart';
import '../../widgets/common.dart';
import 'login_screen.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});
  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _form = GlobalKey<FormState>();
  final _first = TextEditingController(), _last = TextEditingController(), _email = TextEditingController(), _password = TextEditingController();
  @override
  void dispose() {
    for (final c in [_first, _last, _email, _password]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    final email = _email.text.trim();
    final result = await context.read<Session>().api.post('/auth/register', {'firstName': _first.text, 'lastName': _last.text, 'email': email, 'password': _password.text});
    if (mounted) await continueAuth(context, Map<String, dynamic>.from(result), email: email);
  }

  @override
  Widget build(BuildContext context) => FormPage(title: t('Kayıt ol'), formKey: _form, children: [
        AppField(_first, t('Ad'), validator: Check.required, maxLength: 80, autofill: AutofillHints.givenName),
        AppField(_last, t('Soyad'), validator: Check.required, maxLength: 80, autofill: AutofillHints.familyName),
        AppField(_email, t('E-posta'), keyboard: TextInputType.emailAddress, validator: Check.email, autofill: AutofillHints.email),
        AppField(_password, t('Şifre'), password: true, validator: Check.password, autofill: AutofillHints.newPassword),
        ActionButton(t('Hesap oluştur'), onPressed: _submit),
      ]);
}

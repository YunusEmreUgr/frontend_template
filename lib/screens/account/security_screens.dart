import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:qr_flutter/qr_flutter.dart';
import '../../core/api_client.dart';
import '../../core/l10n.dart';
import '../../core/session.dart';
import '../../widgets/common.dart';
import '../modules/record_tile.dart';

class ChangePasswordScreen extends StatefulWidget {
  const ChangePasswordScreen({super.key});
  @override
  State<ChangePasswordScreen> createState() => _ChangePasswordScreenState();
}

class _ChangePasswordScreenState extends State<ChangePasswordScreen> {
  final _form = GlobalKey<FormState>();
  final _current = TextEditingController(), _next = TextEditingController();
  @override
  void dispose() {
    _current.dispose();
    _next.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    final session = context.read<Session>();
    await session.api.post('/account/password', {'currentPassword': _current.text, 'newPassword': _next.text});
    await session.reloadUser();
    if (!mounted) return;
    showMessage(context, t('Şifreniz değişti, diğer oturumlar kapatıldı.'));
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) => FormPage(title: t('Şifre değiştir'), formKey: _form, children: [
        if (context.read<Session>().user?['hasPassword'] == true) AppField(_current, t('Mevcut şifre'), password: true, validator: Check.required, autofill: AutofillHints.password),
        AppField(_next, t('Yeni şifre'), password: true, validator: Check.password, autofill: AutofillHints.newPassword),
        ActionButton(t('Kaydet'), onPressed: _save),
      ]);
}

class TwoFactorScreen extends StatefulWidget {
  const TwoFactorScreen({super.key});
  @override
  State<TwoFactorScreen> createState() => _TwoFactorScreenState();
}

class _TwoFactorScreenState extends State<TwoFactorScreen> {
  final _form = GlobalKey<FormState>();
  final _code = TextEditingController();
  Map<String, dynamic>? _setup;
  List<String>? _recovery;
  ApiClient get _api => context.read<Session>().api;
  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  Future<void> _begin() async {
    final setup = Map<String, dynamic>.from(await _api.post('/account/two-factor/begin'));
    if (mounted) setState(() => _setup = setup);
  }

  Future<void> _enable() async {
    if (!_form.currentState!.validate()) return;
    final result = await _api.post('/account/two-factor/enable', {'code': _code.text.trim()});
    if (mounted) setState(() => _recovery = List<String>.from(result['recoveryCodes']));
  }

  Future<void> _finish() async {
    await context.read<Session>().reloadUser();
    if (mounted) Navigator.pop(context);
  }

  Future<void> _disable() async {
    if (!_form.currentState!.validate()) return;
    await _api.post('/account/two-factor/disable', {'code': _code.text.trim()});
    await _finish();
  }

  @override
  Widget build(BuildContext context) {
    final code = AppField(_code, t('Doğrulama kodu'), validator: Check.required, autofill: AutofillHints.oneTimeCode);
    final mono = Theme.of(context).textTheme.titleMedium?.copyWith(fontFamily: 'monospace');
    return FormPage(title: t('İki adımlı doğrulama'), formKey: _form, children: [
      if (_recovery != null) ...[
        Text(t('Bu kurtarma kodlarını güvenli bir yere kaydedin. Telefonunuzu kaybederseniz giriş için gerekir ve bir daha gösterilmez.')),
        SelectableText(_recovery!.join('\n'), style: mono),
        ActionButton(t('Kodları kopyala'), outlined: true, icon: Icons.copy, onPressed: () => Clipboard.setData(ClipboardData(text: _recovery!.join('\n')))),
        ActionButton(t('Kaydettim'), onPressed: _finish),
      ] else if (context.read<Session>().user?['twoFactorEnabled'] == true) ...[
        Text(t('Kapatmak için doğrulama uygulamanızdaki kodu girin.')),
        code,
        ActionButton(t('Kapat'), onPressed: _disable),
      ] else if (_setup == null) ...[
        Text(t('Şifreniz ele geçirilse bile hesabınızı korur. Google Authenticator gibi bir uygulama gerekir.')),
        ActionButton(t('Kuruluma başla'), onPressed: _begin),
      ] else ...[
        Text(t('Kodu doğrulama uygulamanızla tarayın veya anahtarı elle girin.')),
        Center(child: Container(color: Colors.white, padding: const EdgeInsets.all(12), child: QrImageView(data: '${_setup!['uri']}', size: 196))),
        SelectableText('${_setup!['secret']}', textAlign: TextAlign.center, style: mono),
        code,
        ActionButton(t('Aç'), onPressed: _enable),
      ],
    ]);
  }
}

class SessionsScreen extends StatelessWidget {
  const SessionsScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final api = context.read<Session>().api;
    return Scaffold(
      appBar: AppBar(title: Text(t('Açık oturumlar'))),
      body: Loader(
        load: () async => List<Map<String, dynamic>>.from(await api.get('/account/sessions')),
        builder: (context, items, reload) {
          Future<void> close(String path) async {
            try {
              await api.delete(path);
              reload();
            } on ApiException catch (e) {
              if (context.mounted) showMessage(context, e.message);
            }
          }
          return ListView(children: [
            for (final s in items)
              ListTile(
                leading: const Icon(Icons.devices_outlined),
                title: Text('${s['deviceName']}', maxLines: 2, overflow: TextOverflow.ellipsis),
                subtitle: Text('${s['ipAddress']}\n${formatDateTime(s['lastUsedAt'])}'),
                isThreeLine: true,
                trailing: s['current'] == true ? Text(t('Bu cihaz')) : TextButton(onPressed: () => close('/account/sessions/${s['sessionId']}'), child: Text(t('Kapat'))),
              ),
            if (items.length > 1) Padding(padding: const EdgeInsets.all(16), child: OutlinedButton(onPressed: () => close('/account/sessions'), child: Text(t('Diğer oturumların hepsini kapat')))),
          ]);
        },
      ),
    );
  }
}

class DeleteAccountScreen extends StatefulWidget {
  const DeleteAccountScreen({super.key});
  @override
  State<DeleteAccountScreen> createState() => _DeleteAccountScreenState();
}

class _DeleteAccountScreenState extends State<DeleteAccountScreen> {
  final _form = GlobalKey<FormState>();
  final _proof = TextEditingController();
  late final bool _hasPassword = context.read<Session>().user?['hasPassword'] == true;
  @override
  void dispose() {
    _proof.dispose();
    super.dispose();
  }

  Future<void> _delete() async {
    if (!_form.currentState!.validate()) return;
    if (!await confirm(context, title: t('Hesap silinsin mi?'), body: t('Hesabınız ve içeriğiniz kalıcı olarak silinir. Bu işlem geri alınamaz.'), action: t('Hesabı sil')) || !mounted) return;
    final session = context.read<Session>();
    await session.api.post('/account/delete', _hasPassword ? {'password': _proof.text} : {'code': _proof.text.trim()});
    await session.forget();
  }

  @override
  Widget build(BuildContext context) => FormPage(title: t('Hesabı sil'), formKey: _form, children: [
        Text(t('Hesabınız ve içeriğiniz kalıcı olarak silinir. Bu işlem geri alınamaz.')),
        Text(t('Mağaza aboneliğiniz varsa App Store veya Google Play üzerinden ayrıca iptal edin.')),
        if (!_hasPassword) ActionButton(t('E-postama kod gönder'), outlined: true, onPressed: () async {
          await context.read<Session>().api.post('/account/delete/code');
          if (context.mounted) showMessage(context, t('Kod gönderildi.'));
        }),
        AppField(_proof, _hasPassword ? t('Şifre') : t('Doğrulama kodu'), password: _hasPassword, validator: Check.required),
        ActionButton(t('Hesabı sil'), icon: Icons.delete_outline, onPressed: _delete),
      ]);
}

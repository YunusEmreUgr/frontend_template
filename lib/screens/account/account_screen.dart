import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/api_client.dart';
import '../../core/l10n.dart';
import '../../core/preferences.dart';
import '../../core/session.dart';
import '../../widgets/common.dart';
import '../modules/module_form_screen.dart';
import 'security_screens.dart';
import 'subscription_screen.dart';

class AccountScreen extends StatelessWidget {
  const AccountScreen({super.key, this.drawer});
  final Widget? drawer;
  @override
  Widget build(BuildContext context) {
    final session = context.watch<Session>();
    final prefs = context.watch<Preferences>();
    final user = session.user ?? const {};
    final config = session.config;
    void open(Widget page) => Navigator.push(context, MaterialPageRoute(builder: (_) => page));
    ListTile row(IconData icon, String title, VoidCallback onTap, {String? subtitle}) =>
        ListTile(leading: Icon(icon), title: Text(title), subtitle: subtitle == null ? null : Text(subtitle), trailing: const Icon(Icons.chevron_right), onTap: onTap);
    return Scaffold(
      drawer: drawer,
      appBar: AppBar(title: Text(t('Hesap'))),
      body: ListView(children: [
        ListTile(
          contentPadding: const EdgeInsets.all(16),
          leading: ClipOval(child: NetImage(user['profileImageUrl'], size: 56, icon: Icons.person_outline)),
          title: Text('${user['firstName'] ?? ''} ${user['lastName'] ?? ''}', style: Theme.of(context).textTheme.titleLarge),
          subtitle: Text('${user['email'] ?? ''}'),
          trailing: session.isPremium ? Chip(label: Text(t('Premium'))) : null,
        ),
        row(Icons.edit_outlined, t('Profili düzenle'), () => open(const ProfileEditScreen())),
        if (config?.enabled('subscriptions') == true) row(Icons.workspace_premium_outlined, t('Premium üyelik'), () => open(const SubscriptionScreen())),
        const Divider(),
        row(Icons.lock_outline, user['hasPassword'] == true ? t('Şifre değiştir') : t('Şifre belirle'), () => open(const ChangePasswordScreen())),
        if (config?.enabled('twoFactor') == true) row(Icons.verified_user_outlined, t('İki adımlı doğrulama'), () => open(const TwoFactorScreen()), subtitle: user['twoFactorEnabled'] == true ? t('Açık') : t('Kapalı')),
        row(Icons.devices_outlined, t('Açık oturumlar'), () => open(const SessionsScreen())),
        const Divider(),
        ListTile(
          leading: const Icon(Icons.brightness_6_outlined),
          title: Text(t('Tema')),
          trailing: DropdownButton<ThemeMode>(value: prefs.theme, underline: const SizedBox(), onChanged: (v) => prefs.setTheme(v!), items: [
            DropdownMenuItem(value: ThemeMode.system, child: Text(t('Sistem'))),
            DropdownMenuItem(value: ThemeMode.light, child: Text(t('Açık tema'))),
            DropdownMenuItem(value: ThemeMode.dark, child: Text(t('Koyu tema'))),
          ]),
        ),
        ListTile(
          leading: const Icon(Icons.language),
          title: Text(t('Dil')),
          trailing: DropdownButton<bool>(value: isEnglish, underline: const SizedBox(), onChanged: (v) => prefs.setEnglish(v!), items: const [
            DropdownMenuItem(value: false, child: Text('Türkçe')),
            DropdownMenuItem(value: true, child: Text('English')),
          ]),
        ),
        const Divider(),
        if (config?.supportEmail case final email? when email.isNotEmpty) row(Icons.help_outline, t('Destek'), () => launchUrl(Uri(scheme: 'mailto', path: email)), subtitle: email),
        row(Icons.download_outlined, t('Verilerimi kopyala'), () async {
          try {
            final data = await session.api.get('/account/export');
            await Clipboard.setData(ClipboardData(text: const JsonEncoder.withIndent('  ').convert(data)));
            if (context.mounted) showMessage(context, t('Verileriniz panoya kopyalandı.'));
          } on ApiException catch (e) {
            if (context.mounted) showMessage(context, e.message);
          }
        }),
        ListTile(leading: const Icon(Icons.logout), title: Text(t('Çıkış yap')), onTap: session.signOut),
        ListTile(
          leading: Icon(Icons.delete_outline, color: Theme.of(context).colorScheme.error),
          title: Text(t('Hesabı sil'), style: TextStyle(color: Theme.of(context).colorScheme.error)),
          onTap: () => open(const DeleteAccountScreen()),
        ),
        Padding(padding: const EdgeInsets.all(16), child: Text('${t('Sürüm')} ${session.version}', style: Theme.of(context).textTheme.bodySmall)),
      ]),
    );
  }
}

class ProfileEditScreen extends StatefulWidget {
  const ProfileEditScreen({super.key});
  @override
  State<ProfileEditScreen> createState() => _ProfileEditScreenState();
}

class _ProfileEditScreenState extends State<ProfileEditScreen> {
  final _form = GlobalKey<FormState>();
  late final Map<String, dynamic> _user = context.read<Session>().user!;
  late final _c = {for (final k in ['firstName', 'lastName', 'phoneNumber', 'bio']) k: TextEditingController(text: '${_user[k] ?? ''}')};
  late Object? _image = _user['profileImageUrl'];
  @override
  void dispose() {
    for (final c in _c.values) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    final session = context.read<Session>();
    session.setUser(await session.api.put('/account', {for (final e in _c.entries) e.key: e.value.text.trim(), 'profileImageUrl': _image}));
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) => FormPage(title: t('Profili düzenle'), formKey: _form, children: [
        Center(child: ClipOval(child: NetImage(_image, size: 104, icon: Icons.person_outline))),
        if (context.read<Session>().config?.ready('uploads') == true)
          ActionButton(t('Görsel seç'), outlined: true, onPressed: () async {
            final url = await pickAndUpload(context.read<Session>().api);
            if (url != null && mounted) setState(() => _image = url);
          }),
        AppField(_c['firstName']!, t('Ad'), validator: Check.required, maxLength: 80),
        AppField(_c['lastName']!, t('Soyad'), validator: Check.required, maxLength: 80),
        AppField(_c['phoneNumber']!, t('Telefon'), keyboard: TextInputType.phone, maxLength: 32),
        AppField(_c['bio']!, t('Hakkımda'), lines: 4, maxLength: 500),
        ActionButton(t('Kaydet'), onPressed: _save),
      ]);
}

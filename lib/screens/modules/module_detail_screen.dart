import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/api_client.dart';
import '../../core/l10n.dart';
import '../../core/session.dart';
import '../../modules.dart';
import '../../widgets/common.dart';
import 'module_form_screen.dart';
import 'module_list_screen.dart';
import 'record_tile.dart';

class ModuleDetailScreen extends StatefulWidget {
  const ModuleDetailScreen({super.key, required this.module, required this.id});
  final ModuleSpec module;
  final int id;
  @override
  State<ModuleDetailScreen> createState() => _ModuleDetailScreenState();
}

class _ModuleDetailScreenState extends State<ModuleDetailScreen> {
  bool _changed = false;
  int _version = 0;

  Future<(Map<String, dynamic>, Map<Object?, String>)> _load() async {
    final api = context.read<Session>().api;
    final record = Map<String, dynamic>.from(await api.get('/${widget.module.key}/${widget.id}'));
    final relations = <Object?, String>{};
    for (final f in widget.module.fields.where((f) => f.type == FieldType.relation)) {
      try {
        relations.addAll(await loadRelation(api, f.to!));
      } on ApiException {/* Ad yuklenemezse numara gorunur */}
    }
    return (record, relations);
  }

  Future<void> _edit(Map<String, dynamic> record) async {
    final saved = await Navigator.push<bool>(context, MaterialPageRoute(builder: (_) => ModuleFormScreen(module: widget.module, record: record)));
    if (saved == true && mounted) setState(() { _changed = true; _version++; });
  }

  Future<void> _delete() async {
    if (!await confirm(context, title: t('Kayıt silinsin mi?'), body: t('Bu işlem geri alınamaz.'), action: t('Sil')) || !mounted) return;
    try {
      await context.read<Session>().api.delete('/${widget.module.key}/${widget.id}');
      if (mounted) Navigator.pop(context, true);
    } on ApiException catch (e) {
      if (mounted) showMessage(context, e.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final m = widget.module;
    final theme = Theme.of(context);
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (popped, _) { if (!popped) Navigator.pop(context, _changed); },
      child: Loader(
        key: ValueKey(_version),
        load: _load,
        builder: (context, data, reload) {
          final (record, relations) = data;
          return Scaffold(
            appBar: AppBar(title: Text(t(m.singular)), actions: [
              if (m.canWrite) ...[
                IconButton(tooltip: t('Düzenle'), icon: const Icon(Icons.edit_outlined), onPressed: () => _edit(record)),
                IconButton(tooltip: t('Sil'), icon: const Icon(Icons.delete_outline), onPressed: _delete),
              ],
            ]),
            body: ListView(children: [
              if (m.imageField != null) SizedBox(height: 280, child: NetImage(record[m.imageField], icon: m.icon)),
              Padding(padding: const EdgeInsets.fromLTRB(16, 20, 16, 8), child: Text('${record[m.titleField]}', style: theme.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700))),
              for (final f in m.fields.where((f) => f.name != m.titleField && f.name != m.imageField && record[f.name] != null && record[f.name] != ''))
                ListTile(
                  title: Text(t(f.label), style: theme.textTheme.labelMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
                  subtitle: Text(displayValue(f, record[f.name], relations), style: theme.textTheme.bodyLarge),
                  onTap: f.type == FieldType.url && ApiClient.fileUrl(record[f.name]) != null ? () => launchUrl(Uri.parse(ApiClient.fileUrl(record[f.name])!), mode: LaunchMode.externalApplication) : null,
                ),
              const SizedBox(height: 32),
            ]),
          );
        },
      ),
    );
  }
}

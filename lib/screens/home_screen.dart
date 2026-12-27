import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../app_config.dart';
import '../core/l10n.dart';
import '../core/session.dart';
import '../modules.dart';
import '../widgets/common.dart';
import 'modules/module_detail_screen.dart';
import 'modules/record_tile.dart';
import 'notifications_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key, required this.onOpenModule, this.drawer, this.style = AppConfig.homeStyle});
  final void Function(ModuleSpec) onOpenModule;
  final Widget? drawer;
  final HomeStyle style;

  @override
  Widget build(BuildContext context) {
    final session = context.watch<Session>();
    final theme = Theme.of(context);
    final inNav = modules.where((m) => m.showInNav).toList();
    final hello = Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
      child: Text('${t('Merhaba')}, ${session.user?['firstName'] ?? ''}', style: theme.textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w700)),
    );
    final tiles = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: GridView(
        gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(maxCrossAxisExtent: 240, mainAxisSpacing: 12, crossAxisSpacing: 12, mainAxisExtent: 128), shrinkWrap: true, physics: const NeverScrollableScrollPhysics(),
        children: [
          for (final m in inNav)
            Card(
              color: theme.colorScheme.primaryContainer,
              child: InkWell(
                onTap: () => onOpenModule(m),
                child: Padding(padding: const EdgeInsets.all(18), child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                  Icon(m.icon, size: 30, color: theme.colorScheme.onPrimaryContainer),
                  Text(t(m.title), maxLines: 2, overflow: TextOverflow.ellipsis, style: theme.textTheme.titleMedium?.copyWith(color: theme.colorScheme.onPrimaryContainer)),
                ])),
              ),
            ),
        ],
      ),
    );
    return Scaffold(
      drawer: drawer,
      appBar: AppBar(title: const Text(AppConfig.name), actions: [
        if (session.config?.ready('notifications') == true)
          IconButton(
            tooltip: t('Bildirimler'),
            icon: Badge(isLabelVisible: session.unread > 0, label: Text('${session.unread}'), child: const Icon(Icons.notifications_outlined)),
            onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const NotificationsScreen())),
          ),
        const SizedBox(width: 8),
      ]),
      body: RefreshIndicator(
        onRefresh: session.reloadUser,
        child: ListView(padding: const EdgeInsets.only(bottom: 24), children: [
          hello,
          if (style != HomeStyle.feed) tiles,
          if (style != HomeStyle.tiles) for (final m in inNav) _Recent(key: ValueKey('${m.key}-${session.user?.hashCode}'), module: m, onAll: () => onOpenModule(m), feed: style == HomeStyle.feed),
        ]),
      ),
    );
  }
}

class _Recent extends StatelessWidget {
  const _Recent({super.key, required this.module, required this.onAll, required this.feed});
  final ModuleSpec module;
  final VoidCallback onAll;
  final bool feed;
  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 24, 8, 4),
          child: Row(children: [
            Expanded(child: Text('${t('Son eklenenler')}: ${t(module.title)}', style: Theme.of(context).textTheme.titleMedium)),
            TextButton(onPressed: onAll, child: Text(t('Tümü'))),
          ]),
        ),
        SizedBox(
          height: feed ? 340 : 224,
          child: Loader(
            load: () => context.read<Session>().api.get('/${module.key}', {'pageSize': feed ? 5 : 3}),
            builder: (context, page, reload) {
              final items = List<Map<String, dynamic>>.from(page['items']);
              if (items.isEmpty) return Center(child: Text(t('Henüz kayıt yok.')));
              return ListView(physics: feed ? null : const NeverScrollableScrollPhysics(), children: [
                for (final r in items) RecordTile(module: module, record: r, onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => ModuleDetailScreen(module: module, id: r['id'] as int)))),
              ]);
            },
          ),
        ),
      ]);
}

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../app_config.dart';
import '../core/l10n.dart';
import '../core/session.dart';
import '../modules.dart';
import 'account/account_screen.dart';
import 'home_screen.dart';
import 'modules/module_list_screen.dart';

/// Ana gezinme: telefonda alt menu veya cekmece, genis ekranda yan menu.
class Shell extends StatefulWidget {
  const Shell({super.key});
  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> with WidgetsBindingObserver {
  int _index = 0;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) context.read<Session>().refreshUnread();
  }

  @override
  Widget build(BuildContext context) {
    final inNav = modules.where((m) => m.showInNav).toList();
    final items = [
      (icon: Icons.home_outlined, label: t('Ana sayfa')),
      for (final m in inNav) (icon: m.icon, label: t(m.title)),
      (icon: Icons.person_outline, label: t('Hesap')),
    ];
    void select(int i) => setState(() => _index = i);
    final drawer = AppConfig.navStyle == NavStyle.drawer
        ? NavigationDrawer(
            selectedIndex: _index,
            onDestinationSelected: (i) { select(i); Navigator.pop(context); },
            children: [
              Padding(padding: const EdgeInsets.fromLTRB(28, 24, 16, 12), child: Text(AppConfig.name, style: Theme.of(context).textTheme.titleLarge)),
              for (final i in items) NavigationDrawerDestination(icon: Icon(i.icon), label: Text(i.label)),
            ],
          )
        : null;
    final pages = [HomeScreen(onOpenModule: (m) => select(inNav.indexOf(m) + 1), drawer: drawer), for (final m in inNav) ModuleListScreen(module: m, drawer: drawer), AccountScreen(drawer: drawer)];
    return LayoutBuilder(builder: (context, box) {
      final wide = box.maxWidth >= 800;
      final body = IndexedStack(index: _index, children: pages);
      if (wide && drawer == null) {
        return Scaffold(
          body: Row(children: [
            NavigationRail(selectedIndex: _index, onDestinationSelected: select, labelType: NavigationRailLabelType.all,
                destinations: [for (final i in items) NavigationRailDestination(icon: Icon(i.icon), label: Text(i.label))]),
            const VerticalDivider(width: 1),
            Expanded(child: body),
          ]),
        );
      }
      return Scaffold(
        body: body,
        bottomNavigationBar: drawer != null ? null : NavigationBar(selectedIndex: _index, onDestinationSelected: select, destinations: [for (final i in items) NavigationDestination(icon: Icon(i.icon), label: i.label)]),
      );
    });
  }
}

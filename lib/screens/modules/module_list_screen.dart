import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/api_client.dart';
import '../../core/l10n.dart';
import '../../core/session.dart';
import '../../modules.dart';
import '../../widgets/common.dart';
import 'module_detail_screen.dart';
import 'module_form_screen.dart';
import 'record_tile.dart';

/// Iliskili modulun secenekleri: id -> ad
Future<Map<Object?, String>> loadRelation(ApiClient api, String key) async {
  final target = moduleOf(key);
  final page = await api.get('/$key', {'pageSize': 100, 'sort': target.titleField, 'desc': false});
  return {for (final r in page['items']) r['id']: '${r[target.titleField]}'};
}

class ModuleListScreen extends StatefulWidget {
  const ModuleListScreen({super.key, required this.module, this.drawer});
  final ModuleSpec module;
  final Widget? drawer;
  @override
  State<ModuleListScreen> createState() => _ModuleListScreenState();
}

class _ModuleListScreenState extends State<ModuleListScreen> {
  final _scroll = ScrollController();
  final _search = TextEditingController();
  final List<Map<String, dynamic>> _items = [];
  Map<Object?, String> _relations = {};
  Object? _filterValue;
  String? _error;
  bool _loading = false, _hasMore = true;
  int _page = 0, _run = 0;
  Timer? _debounce;

  ModuleSpec get _module => widget.module;
  FieldSpec? get _filter => _module.fields.where((f) => f.filter).firstOrNull;
  ApiClient get _api => context.read<Session>().api;

  @override
  void initState() {
    super.initState();
    _scroll.addListener(() {
      if (_scroll.position.extentAfter < 400) _loadMore();
    });
    _reload();
    final relation = _module.fields.where((f) => f.type == FieldType.relation).firstOrNull;
    if (relation != null) loadRelation(_api, relation.to!).then((r) { if (mounted) setState(() => _relations = r); }, onError: (_) {});
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _scroll.dispose();
    _search.dispose();
    super.dispose();
  }

  Future<void> _reload() {
    _run++;
    _page = 0;
    _hasMore = true;
    _loading = false;
    return _loadMore(replace: true);
  }

  Future<void> _loadMore({bool replace = false}) async {
    if (_loading || !_hasMore) return;
    final run = _run;
    setState(() { _loading = true; _error = null; });
    try {
      final page = await _api.get('/${_module.key}', {
        'page': _page + 1,
        if (_search.text.trim().isNotEmpty) 'search': _search.text.trim(),
        if (_module.sort != null) ...{'sort': _module.sort, 'desc': false},
        if (_filterValue != null) ...{'filter': _filter!.name, 'value': _filterValue},
      });
      if (!mounted || run != _run) return; // Yeni bir arama basladi; bu yanit eski
      setState(() {
        if (replace) _items.clear();
        _items.addAll(List<Map<String, dynamic>>.from(page['items']));
        _page++;
        _hasMore = page['hasNextPage'] == true;
      });
    } on ApiException catch (e) {
      if (mounted && run == _run) setState(() => _error = e.message);
    } finally {
      if (mounted && run == _run) setState(() => _loading = false);
    }
  }

  Future<void> _open(Widget page) async {
    final changed = await Navigator.push<bool>(context, MaterialPageRoute(builder: (_) => page));
    if (changed == true && mounted) _reload();
  }

  @override
  Widget build(BuildContext context) {
    final filter = _filter;
    final options = filter == null ? const <Object?, String>{} : filter.type == FieldType.relation ? _relations : filter.options;
    Widget tile(int i) => RecordTile(module: _module, record: _items[i], relations: _relations, style: _module.style, onTap: () => _open(ModuleDetailScreen(module: _module, id: _items[i]['id'] as int)));

    Widget content;
    if (_items.isEmpty && _error != null) {
      content = SliverFillRemaining(child: StateView(icon: Icons.cloud_off_outlined, text: _error!, action: t('Tekrar dene'), onAction: _reload));
    } else if (_items.isEmpty && _loading) {
      content = const SliverFillRemaining(child: Center(child: CircularProgressIndicator()));
    } else if (_items.isEmpty) {
      final searching = _search.text.isNotEmpty || _filterValue != null;
      content = SliverFillRemaining(child: StateView(icon: _module.icon, text: searching ? t('Aramanızla eşleşen kayıt yok.') : t('Henüz kayıt yok.')));
    } else if (_module.style == ListStyle.grid) {
      content = SliverPadding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
        sliver: SliverGrid.builder(
          gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(maxCrossAxisExtent: 240, mainAxisSpacing: 12, crossAxisSpacing: 12, mainAxisExtent: 268),
          itemCount: _items.length, itemBuilder: (_, i) => tile(i),
        ),
      );
    } else {
      content = SliverPadding(
        padding: EdgeInsets.fromLTRB(_module.style == ListStyle.feed ? 16 : 0, 8, _module.style == ListStyle.feed ? 16 : 0, 96),
        sliver: SliverList.separated(itemCount: _items.length, itemBuilder: (_, i) => tile(i), separatorBuilder: (_, _) => SizedBox(height: _module.style == ListStyle.feed ? 14 : 0)),
      );
    }

    return Scaffold(
      drawer: widget.drawer,
      appBar: AppBar(title: Text(t(_module.title))),
      floatingActionButton: _module.canWrite ? FloatingActionButton.extended(heroTag: _module.key, icon: const Icon(Icons.add), label: Text('${t(_module.singular)} ${t('ekle')}'), onPressed: () => _open(ModuleFormScreen(module: _module))) : null,
      body: RefreshIndicator(
        onRefresh: _reload,
        child: CustomScrollView(controller: _scroll, physics: const AlwaysScrollableScrollPhysics(), slivers: [
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
              child: TextField(
                controller: _search,
                textInputAction: TextInputAction.search,
                decoration: InputDecoration(hintText: t('Ara'), prefixIcon: const Icon(Icons.search), isDense: true),
                onChanged: (_) { _debounce?.cancel(); _debounce = Timer(const Duration(milliseconds: 350), _reload); },
              ),
            ),
          ),
          if (options.isNotEmpty)
            SliverToBoxAdapter(
              child: SizedBox(
                height: 48,
                child: ListView(scrollDirection: Axis.horizontal, padding: const EdgeInsets.symmetric(horizontal: 16), children: [
                  for (final o in options.entries)
                    Padding(padding: const EdgeInsets.only(right: 8), child: FilterChip(label: Text(t(o.value)), selected: _filterValue == o.key, onSelected: (on) { _filterValue = on ? o.key : null; _reload(); })),
                ]),
              ),
            ),
          content,
          if (_items.isNotEmpty && _loading) const SliverToBoxAdapter(child: Padding(padding: EdgeInsets.all(24), child: Center(child: CircularProgressIndicator()))),
        ]),
      ),
    );
  }
}

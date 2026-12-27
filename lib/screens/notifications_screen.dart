import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/l10n.dart';
import '../core/session.dart';
import '../widgets/common.dart';
import 'modules/record_tile.dart';

class NotificationsScreen extends StatelessWidget {
  const NotificationsScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final session = context.read<Session>();
    return Scaffold(
      appBar: AppBar(title: Text(t('Bildirimler'))),
      body: Loader(
        load: () async {
          final page = await session.api.get('/notifications', {'pageSize': 100});
          await session.api.post('/notifications/read');
          session.refreshUnread();
          return List<Map<String, dynamic>>.from(page['items']);
        },
        builder: (context, items, reload) => items.isEmpty
            ? StateView(icon: Icons.notifications_none, text: t('Henüz bildiriminiz yok.'))
            : ListView.separated(
                itemCount: items.length,
                separatorBuilder: (_, _) => const Divider(height: 1),
                itemBuilder: (_, i) => ListTile(
                  title: Text('${items[i]['title']}', style: TextStyle(fontWeight: items[i]['read'] == true ? FontWeight.w400 : FontWeight.w700)),
                  subtitle: Text('${items[i]['body']}\n${formatDateTime(items[i]['createdAt'])}'),
                  isThreeLine: true,
                ),
              ),
      ),
    );
  }
}

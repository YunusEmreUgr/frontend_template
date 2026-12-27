import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:provider/provider.dart';
import '../../core/api_client.dart';
import '../../core/l10n.dart';
import '../../core/session.dart';
import '../../widgets/common.dart';
import '../modules/record_tile.dart';

/// Satin alma magazada yapilir, hak yalnizca sunucu dogrulayinca verilir.
class SubscriptionScreen extends StatefulWidget {
  const SubscriptionScreen({super.key});
  @override
  State<SubscriptionScreen> createState() => _SubscriptionScreenState();
}

class _SubscriptionScreenState extends State<SubscriptionScreen> {
  static bool get _hasStore => !kIsWeb && {TargetPlatform.iOS, TargetPlatform.android, TargetPlatform.macOS}.contains(defaultTargetPlatform);
  StreamSubscription<List<PurchaseDetails>>? _purchases;
  List<ProductDetails> _products = [];
  Map<String, dynamic>? _status;
  String? _error;
  bool _loading = true, _verifying = false;
  Session get _session => context.read<Session>();

  @override
  void initState() {
    super.initState();
    if (_hasStore) _purchases = InAppPurchase.instance.purchaseStream.listen(_onPurchases);
    _load();
  }

  @override
  void dispose() {
    _purchases?.cancel();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final status = Map<String, dynamic>.from(await _session.api.get('/subscriptions/me'));
      var products = <ProductDetails>[];
      if (_hasStore && _session.config!.ready('subscriptions') && await InAppPurchase.instance.isAvailable()) {
        products = (await InAppPurchase.instance.queryProductDetails(_session.config!.products.toSet())).productDetails;
      }
      if (mounted) setState(() { _status = status; _products = products; _loading = false; });
    } on ApiException catch (e) {
      if (mounted) setState(() { _error = e.message; _loading = false; });
    }
  }

  Future<void> _onPurchases(List<PurchaseDetails> purchases) async {
    for (final p in purchases) {
      if (p.status == PurchaseStatus.error && mounted) showMessage(context, t('Satın alma tamamlanamadı.'));
      if (p.status != PurchaseStatus.purchased && p.status != PurchaseStatus.restored) {
        if (p.pendingCompletePurchase) await InAppPurchase.instance.completePurchase(p);
        continue;
      }
      if (!mounted) return;
      setState(() => _verifying = true);
      try {
        final store = defaultTargetPlatform == TargetPlatform.android ? 'google' : 'apple';
        final status = await _session.api.post('/subscriptions/verify', {'store': store, 'token': p.verificationData.serverVerificationData});
        // Sunucu onaylamadan tamamlanmaz; magaza islemi sonraki acilista yeniden gonderir
        if (p.pendingCompletePurchase) await InAppPurchase.instance.completePurchase(p);
        if (!mounted) return;
        setState(() => _status = Map<String, dynamic>.from(status));
        await _session.reloadUser();
      } on ApiException catch (e) {
        if (mounted) showMessage(context, e.message);
      }
      if (mounted) setState(() => _verifying = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final active = _status?['isActive'] == true;
    final theme = Theme.of(context);
    return FormPage(title: t('Premium üyelik'), children: [
      if (_loading) const Center(child: CircularProgressIndicator())
      else if (_error != null) StateView(icon: Icons.cloud_off_outlined, text: _error!)
      else ...[
        Icon(Icons.workspace_premium, size: 72, color: theme.colorScheme.primary),
        Text(active ? t('Premium üyeliğiniz etkin.') : t('Premium ile tüm içeriğe erişin.'), textAlign: TextAlign.center, style: theme.textTheme.titleLarge),
        if (active && _status?['expiresAt'] != null) Text('${t('Bitiş')}: ${formatDateTime(_status!['expiresAt'])}', textAlign: TextAlign.center),
        if (!active) ...[
          for (final p in _products)
            Card(child: ListTile(title: Text(p.title), subtitle: Text(p.description), trailing: Text(p.price, style: theme.textTheme.titleMedium),
                onTap: _verifying ? null : () => InAppPurchase.instance.buyNonConsumable(purchaseParam: PurchaseParam(productDetails: p)))),
          if (_products.isEmpty) Text(_hasStore ? t('Şu an satın alınabilecek paket yok.') : t('Satın alma yalnızca mobil uygulamada yapılabilir.'), textAlign: TextAlign.center),
        ],
        if (_hasStore) ActionButton(t('Satın alımı geri yükle'), outlined: true, onPressed: InAppPurchase.instance.restorePurchases),
        if (_products.isNotEmpty) Text(t('Abonelik, dönem bitmeden en az 24 saat önce iptal edilmezse kendiliğinden yenilenir. Mağaza ayarlarından yönetebilirsiniz.'), style: theme.textTheme.bodySmall),
      ],
    ]);
  }
}

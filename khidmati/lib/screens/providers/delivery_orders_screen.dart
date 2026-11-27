import 'dart:async';

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/theme/app_theme.dart';

class _DeliveryOrderEntry {
  final Map<String, dynamic> offer;
  final Map<String, dynamic> order;

  const _DeliveryOrderEntry({required this.offer, required this.order});
}

class DeliveryOrdersScreen extends StatefulWidget {
  const DeliveryOrdersScreen({super.key});

  @override
  State<DeliveryOrdersScreen> createState() => _DeliveryOrdersScreenState();
}

class _DeliveryOrdersScreenState extends State<DeliveryOrdersScreen> {
  final _client = Supabase.instance.client;
  final List<_DeliveryOrderEntry> _entries = [];

  Timer? _refreshTimer;
  Timer? _clockTimer;

  bool _loading = true;
  bool _fetching = false;
  String? _error;
  String? _actingId;

  @override
  void initState() {
    super.initState();
    unawaited(_load());

    _refreshTimer = Timer.periodic(const Duration(seconds: 10), (_) {
      if (mounted && _actingId == null) {
        unawaited(_load(silent: true));
      }
    });

    _clockTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted &&
          _entries.any((entry) => entry.offer['status'] == 'pending')) {
        setState(() {});
      }
    });
  }

  @override
  void dispose() {
    _refreshTimer?.cancel();
    _clockTimer?.cancel();
    super.dispose();
  }

  Future<void> _load({bool silent = false}) async {
    if (_fetching) return;
    _fetching = true;

    if (!silent && mounted) {
      setState(() => _loading = true);
    }

    try {
      final user = _client.auth.currentUser;
      if (user == null) {
        throw Exception('يرجى تسجيل الدخول من جديد');
      }

      final offerResponse = await _client
          .from('delivery_offers')
          .select('id, order_id, status, expires_at, created_at')
          .eq('delivery_user_id', user.id)
          .inFilter('status', const ['pending', 'accepted'])
          .order('created_at', ascending: false)
          .limit(80);

      final offers = (offerResponse as List)
          .map((row) => Map<String, dynamic>.from(row as Map))
          .toList();

      if (offers.isEmpty) {
        if (!mounted) return;
        setState(() {
          _entries.clear();
          _error = null;
        });
        return;
      }

      final orderIds = offers
          .map((offer) => offer['order_id']?.toString())
          .whereType<String>()
          .where((id) => id.isNotEmpty)
          .toSet()
          .toList();

      if (orderIds.isEmpty) {
        if (!mounted) return;
        setState(() {
          _entries.clear();
          _error = null;
        });
        return;
      }

      final orderResponse = await _client
          .from('orders')
          .select(
            'id, order_type, customer_phone, customer_latitude, '
            'customer_longitude, delivery_fee, subtotal, total, status, '
            'note, created_at, order_items(product_name, unit_price, '
            'quantity, subtotal)',
          )
          .inFilter('id', orderIds)
          .order('created_at', ascending: false);

      final orders = (orderResponse as List)
          .map((row) => Map<String, dynamic>.from(row as Map))
          .toList();

      final ordersById = <String, Map<String, dynamic>>{
        for (final order in orders) order['id'].toString(): order,
      };

      final entries = <_DeliveryOrderEntry>[];
      for (final offer in offers) {
        final order = ordersById[offer['order_id']?.toString()];
        if (order != null) {
          entries.add(_DeliveryOrderEntry(offer: offer, order: order));
        }
      }

      if (!mounted) return;
      setState(() {
        _entries
          ..clear()
          ..addAll(entries);
        _error = entries.length < offers.length
            ? 'بعض تفاصيل الطلبات غير متاحة؛ تحقق من صلاحيات القراءة.'
            : null;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'تعذر تحميل العروض والطلبات. تحقق من الاتصال وحاول مجدداً.';
      });
    } finally {
      _fetching = false;
      if (mounted) setState(() => _loading = false);
    }
  }

  int _remainingSeconds(Map<String, dynamic> offer) {
    final expiry = DateTime.tryParse(offer['expires_at']?.toString() ?? '')
        ?.toLocal();

    if (expiry == null) return 0;
    return expiry.difference(DateTime.now()).inSeconds;
  }

  String _formatDate(dynamic value) {
    final date = DateTime.tryParse(value?.toString() ?? '')?.toLocal();
    if (date == null) return 'الوقت غير متوفر';

    return '${date.year}/${date.month.toString().padLeft(2, '0')}/'
        '${date.day.toString().padLeft(2, '0')} '
        '${date.hour.toString().padLeft(2, '0')}:'
        '${date.minute.toString().padLeft(2, '0')}';
  }

  String _statusLabel(String status) {
    return switch (status) {
      'pending' => 'بانتظار المندوب',
      'accepted' => 'بانتظار النشاط',
      'preparing' => 'النشاط يجهز الطلب',
      'ready' => 'جاهز للاستلام',
      'out_for_delivery' => 'بالطريق للزبون',
      'delivered' => 'مكتمل',
      'cancelled' => 'ملغي',
      'rejected' => 'مرفوض',
      _ => status,
    };
  }

  Color _statusColor(String status) {
    return switch (status) {
      'accepted' => Colors.orange.shade800,
      'preparing' || 'out_for_delivery' => Colors.blue,
      'ready' || 'delivered' => Colors.green.shade700,
      'rejected' || 'cancelled' => Colors.red,
      _ => Colors.grey.shade700,
    };
  }

  Future<void> _respondToOffer(_DeliveryOrderEntry entry, bool accept) async {
    if (_actingId != null) return;

    final offerId = entry.offer['id'].toString();
    setState(() => _actingId = offerId);

    try {
      final response = await _client.rpc(
        'respond_delivery_offer',
        params: {'p_offer_id': offerId, 'p_accept': accept},
      );

      final result = response.toString();
      final message = switch (result) {
        'accepted' => 'تم قبول العرض',
        'rejected' => 'تم رفض العرض؛ سيحاول النظام إرسال عرض لغيرك',
        'expired' => 'انتهت مهلة العرض',
        _ => 'تم تسجيل ردك',
      };

      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));
      await _load(silent: true);
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('تعذر تسجيل ردك. حدّث العروض وحاول مجدداً.'),
        ),
      );
    } finally {
      if (mounted) setState(() => _actingId = null);
    }
  }

  Future<void> _confirmReject(_DeliveryOrderEntry entry) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('رفض عرض التوصيل؟'),
        content: const Text('قد يُرسل العرض إلى مندوب آخر.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('رجوع'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('رفض العرض'),
          ),
        ],
      ),
    );

    if (!mounted || confirmed != true) return;
    await _respondToOffer(entry, false);
  }

  Future<void> _startDelivery(_DeliveryOrderEntry entry) async {
    if (_actingId != null) return;

    final orderId = entry.order['id'].toString();
    setState(() => _actingId = orderId);

    try {
      await _client.rpc(
        'delivery_update_order',
        params: {'p_order_id': orderId, 'p_action': 'start_delivery'},
      );

      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('تم بدء التوصيل')));
      await _load(silent: true);
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('تعذر بدء التوصيل. حدّث الطلب وحاول مجدداً.'),
        ),
      );
    } finally {
      if (mounted) setState(() => _actingId = null);
    }
  }

  Widget _buildOrderCard(_DeliveryOrderEntry entry) {
    final offer = entry.offer;
    final order = entry.order;
    final offerId = offer['id']?.toString() ?? '';
    final orderId = order['id']?.toString() ?? '';
    final shortId = orderId.length > 8 ? orderId.substring(0, 8) : orderId;
    final offerPending = offer['status'] == 'pending';
    final remaining = _remainingSeconds(offer);
    final offerExpired = offerPending && remaining <= 0;
    final status = order['status']?.toString() ?? '';
    final statusColor = offerPending
        ? offerExpired
              ? Colors.red
              : AppTheme.green
        : _statusColor(status);
    final rawItems = order['order_items'];
    final items = rawItems is List ? rawItems : const <dynamic>[];
    final latitude = order['customer_latitude'];
    final longitude = order['customer_longitude'];

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    offerPending ? 'عرض توصيل جديد' : 'طلب #$shortId',
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                Chip(
                  label: Text(
                    offerPending
                        ? offerExpired
                              ? 'انتهت المهلة'
                              : 'عرض جديد'
                        : _statusLabel(status),
                  ),
                  backgroundColor: statusColor.withValues(alpha: 0.12),
                  labelStyle: TextStyle(
                    color: statusColor,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            if (offerPending) Text('رقم الطلب: #$shortId'),
            Text(
              _formatDate(order['created_at'] ?? offer['created_at']),
              style: const TextStyle(color: Colors.grey),
            ),
            if (order['customer_phone'] != null) ...[
              const SizedBox(height: 8),
              SelectableText('هاتف الزبون: ${order['customer_phone']}'),
            ],
            if (latitude is num && longitude is num) ...[
              const SizedBox(height: 6),
              Text(
                'موقع التسليم: ${latitude.toStringAsFixed(5)}, '
                '${longitude.toStringAsFixed(5)}',
              ),
            ],
            if (order['note'] != null &&
                order['note'].toString().trim().isNotEmpty) ...[
              const SizedBox(height: 6),
              Text('ملاحظة الزبون: ${order['note']}'),
            ],
            const Divider(height: 22),
            for (final item in items)
              if (item is Map)
                Padding(
                  padding: const EdgeInsets.only(bottom: 5),
                  child: Text(
                    '${item['product_name'] ?? 'منتج'}'
                    ' × ${item['quantity'] ?? 0}'
                    ' — ${item['subtotal'] ?? 0} د.ع',
                  ),
                ),
            const SizedBox(height: 8),
            Text(
              'المنتجات: ${order['subtotal'] ?? 0} د.ع'
              '  |  التوصيل: ${order['delivery_fee'] ?? 0} د.ع',
            ),
            Text(
              'المجموع: ${order['total'] ?? 0} د.ع',
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                color: AppTheme.darkGreen,
                fontSize: 17,
              ),
            ),
            if (offerPending && !offerExpired) ...[
              const SizedBox(height: 8),
              Text('باقي لقبول العرض: $remaining ثانية'),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: FilledButton(
                      onPressed: _actingId == null
                          ? () => _respondToOffer(entry, true)
                          : null,
                      child: const Text('قبول العرض'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  TextButton(
                    onPressed: _actingId == null
                        ? () => _confirmReject(entry)
                        : null,
                    child: const Text(
                      'رفض',
                      style: TextStyle(color: Colors.red),
                    ),
                  ),
                ],
              ),
            ] else if (offerPending && offerExpired) ...[
              const SizedBox(height: 8),
              const Text('انتهت المهلة؛ بانتظار تحديث حالة العرض.'),
            ] else if (status == 'accepted') ...[
              const SizedBox(height: 8),
              const Text('قبلت العرض. انتظر قرار النشاط وتجهيز الطلب.'),
            ] else if (status == 'preparing') ...[
              const SizedBox(height: 8),
              const Text('النشاط يجهز الطلب؛ سيظهر خيار التوصيل عند جاهزيته.'),
            ] else if (status == 'ready') ...[
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: _actingId == null
                      ? () => _startDelivery(entry)
                      : null,
                  icon: const Icon(Icons.delivery_dining),
                  label: const Text('استلمت الطلب وابدأ التوصيل'),
                ),
              ),
            ] else if (status == 'out_for_delivery') ...[
              const SizedBox(height: 8),
              const Text('الطلب بالطريق إلى الزبون.'),
            ],
            if (_actingId == offerId || _actingId == orderId) ...[
              const SizedBox(height: 8),
              const LinearProgressIndicator(),
            ],
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('عروض وطلبات التوصيل'),
          actions: [
            IconButton(
              onPressed: _loading ? null : () => _load(),
              tooltip: 'تحديث',
              icon: const Icon(Icons.refresh),
            ),
          ],
        ),
        body: _loading && _entries.isEmpty
            ? const Center(child: CircularProgressIndicator())
            : RefreshIndicator(
                onRefresh: () => _load(),
                child: _entries.isEmpty
                    ? ListView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: const EdgeInsets.all(24),
                        children: [
                          const SizedBox(height: 100),
                          const Icon(
                            Icons.delivery_dining,
                            size: 70,
                            color: AppTheme.green,
                          ),
                          const SizedBox(height: 14),
                          Center(
                            child: Text(
                              _error ?? 'ما عندك عروض توصيل حالياً',
                              textAlign: TextAlign.center,
                            ),
                          ),
                          if (_error != null) ...[
                            const SizedBox(height: 12),
                            Center(
                              child: FilledButton(
                                onPressed: () => _load(),
                                child: const Text('إعادة المحاولة'),
                              ),
                            ),
                          ],
                        ],
                      )
                    : ListView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: const EdgeInsets.all(12),
                        children: [
                          if (_error != null)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 8),
                              child: Text(
                                _error!,
                                style: const TextStyle(color: Colors.red),
                              ),
                            ),
                          for (final entry in _entries) _buildOrderCard(entry),
                        ],
                      ),
              ),
      ),
    );
  }
}

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/theme/app_theme.dart';

class BusinessOrdersScreen extends StatefulWidget {
  const BusinessOrdersScreen({super.key});

  @override
  State<BusinessOrdersScreen> createState() => _BusinessOrdersScreenState();
}

class _BusinessOrdersScreenState extends State<BusinessOrdersScreen> {
  final _client = Supabase.instance.client;
  final List<Map<String, dynamic>> _orders = [];
  Timer? _timer;
  String? _businessId;
  String? _error;
  String? _actingOrderId;
  bool _loading = true;
  bool _fetching = false;

  @override
  void initState() {
    super.initState();
    _load();
    _timer = Timer.periodic(const Duration(seconds: 20), (_) {
      if (mounted && _actingOrderId == null) {
        _load(silent: true);
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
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

      if (_businessId == null) {
        final businesses = await _client
            .from('businesses')
            .select('id')
            .eq('owner_id', user.id)
            .limit(1);

        if (businesses.isEmpty) {
          throw Exception('ما لكينا نشاطاً مرتبطاً بحسابك');
        }
        _businessId = businesses.first['id'].toString();
      }

      final rows = await _client
          .from('orders')
          .select(
            'id, order_type, customer_phone, customer_latitude, '
            'customer_longitude, delivery_fee, subtotal, total, status, '
            'note, created_at, order_items(product_name, unit_price, '
            'quantity, subtotal)',
          )
          .eq('business_id', _businessId!)
          .order('created_at', ascending: false)
          .limit(100);

      if (!mounted) return;
      setState(() {
        _orders
          ..clear()
          ..addAll(rows.map((row) => Map<String, dynamic>.from(row)));
        _error = null;
      });
    } catch (_) {
      if (!mounted) return;
      setState(
        () => _error = 'تعذر تحميل الطلبات. تحقق من الاتصال وحاول مجدداً.',
      );
    } finally {
      _fetching = false;
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _performAction(Map<String, dynamic> order, String action) async {
    if (_actingOrderId != null) return;
    final orderId = order['id'].toString();

    setState(() => _actingOrderId = orderId);
    try {
      await _client.rpc(
        'business_update_order',
        params: {'p_order_id': orderId, 'p_action': action},
      );

      if (!mounted) return;
      final message = switch (action) {
        'start_preparing' => 'تم قبول الطلب وبدء التحضير',
        'mark_ready' => 'تم تحديث الطلب إلى جاهز للاستلام',
        'reject' => 'تم رفض الطلب',
        _ => 'تم تحديث الطلب',
      };
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));
      await _load(silent: true);
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('تعذر تحديث الطلب. حدّث القائمة وحاول مجدداً.'),
        ),
      );
    } finally {
      if (mounted) setState(() => _actingOrderId = null);
    }
  }

  Future<void> _confirmReject(Map<String, dynamic> order) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('رفض الطلب؟'),
        content: const Text('راح ينتهي هذا الطلب وما راح تبدأ بتحضيره.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('رجوع'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('رفض الطلب'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await _performAction(order, 'reject');
    }
  }

  String _statusLabel(String status) {
    return switch (status) {
      'pending' => 'بانتظار الدلفري',
      'accepted' => 'بانتظار قرار النشاط',
      'preparing' => 'قيد التحضير',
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

  String _formatDate(dynamic value) {
    final date = DateTime.tryParse(value?.toString() ?? '')?.toLocal();
    if (date == null) return 'الوقت غير متوفر';
    return '${date.year}/${date.month.toString().padLeft(2, '0')}/'
        '${date.day.toString().padLeft(2, '0')} '
        '${date.hour.toString().padLeft(2, '0')}:'
        '${date.minute.toString().padLeft(2, '0')}';
  }

  Widget _orderCard(Map<String, dynamic> order) {
    final status = order['status']?.toString() ?? '';
    final id = order['id']?.toString() ?? '';
    final shortId = id.length > 8 ? id.substring(0, 8) : id;
    final color = _statusColor(status);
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
                    'طلب #$shortId',
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                Chip(
                  label: Text(_statusLabel(status)),
                  backgroundColor: color.withValues(alpha: 0.12),
                  labelStyle: TextStyle(
                    color: color,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            Text(
              _formatDate(order['created_at']),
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
              Text('ملاحظة: ${order['note']}'),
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
            if (status == 'accepted') ...[
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: FilledButton(
                      onPressed: _actingOrderId == null
                          ? () => _performAction(order, 'start_preparing')
                          : null,
                      child: const Text('قبول وبدء التحضير'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  TextButton(
                    onPressed: _actingOrderId == null
                        ? () => _confirmReject(order)
                        : null,
                    child: const Text(
                      'رفض',
                      style: TextStyle(color: Colors.red),
                    ),
                  ),
                ],
              ),
            ],
            if (status == 'preparing') ...[
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: _actingOrderId == null
                      ? () => _performAction(order, 'mark_ready')
                      : null,
                  icon: const Icon(Icons.check_circle_outline),
                  label: const Text('الطلب جاهز للاستلام'),
                ),
              ),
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
          title: const Text('طلبات النشاط'),
          actions: [
            IconButton(
              onPressed: _loading ? null : () => _load(),
              tooltip: 'تحديث الطلبات',
              icon: const Icon(Icons.refresh),
            ),
          ],
        ),
        body: _loading && _orders.isEmpty
            ? const Center(child: CircularProgressIndicator())
            : _error != null && _orders.isEmpty
            ? Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(_error!, textAlign: TextAlign.center),
                      const SizedBox(height: 12),
                      FilledButton(
                        onPressed: () => _load(),
                        child: const Text('إعادة المحاولة'),
                      ),
                    ],
                  ),
                ),
              )
            : RefreshIndicator(
                onRefresh: () => _load(),
                child: _orders.isEmpty
                    ? ListView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        children: const [
                          SizedBox(height: 150),
                          Icon(
                            Icons.receipt_long_outlined,
                            size: 62,
                            color: AppTheme.green,
                          ),
                          SizedBox(height: 12),
                          Center(child: Text('ماكو طلبات مستلمة حالياً')),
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
                          for (final order in _orders) _orderCard(order),
                        ],
                      ),
              ),
      ),
    );
  }
}

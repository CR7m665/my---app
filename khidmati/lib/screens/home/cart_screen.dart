import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/cart/cart_controller.dart';
import '../../core/theme/app_theme.dart';
import '../auth/map_picker_screen.dart';

import 'package:latlong2/latlong.dart';

class CartScreen extends StatefulWidget {
  const CartScreen({super.key});

  @override
  State<CartScreen> createState() => _CartScreenState();
}

class _CartScreenState extends State<CartScreen> {
  bool calculating = false;
  bool submitting = false;

  Future<void> calculateDelivery() async {
    final cart = CartController.instance;

    if (calculating ||
        cart.businessId == null ||
        cart.deliveryLatitude == null ||
        cart.deliveryLongitude == null) {
      return;
    }

    setState(() => calculating = true);

    try {
      final response = await Supabase.instance.client.functions.invoke(
        'delivery-quote',
        body: {
          'business_id': cart.businessId,
          'delivery_latitude': cart.deliveryLatitude,
          'delivery_longitude': cart.deliveryLongitude,
        },
      );

      if (response.status != 200 || response.data is! Map) {
        throw Exception('تعذر حساب أجرة التوصيل');
      }

      final data = Map<String, dynamic>.from(response.data as Map);

      final fee = (data['delivery_fee'] as num).toInt();
      final distance = (data['distance_km'] as num).toDouble();
      final duration = (data['duration_minutes'] as num).toInt();

      cart.setDeliveryQuote(
        quoteId: data['quote_id'] as String,
        fee: fee,
        distanceKm: distance,
        durationMinutes: duration,
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('تعذر حساب أجرة التوصيل، حاول مرة ثانية')),
      );
    } finally {
      if (mounted) setState(() => calculating = false);
    }
  }

  Future<void> selectDeliveryLocation(BuildContext context) async {
    final cart = CartController.instance;

    final selected = await Navigator.of(context).push<LatLng>(
      MaterialPageRoute(
        builder: (_) => MapPickerScreen(
          initialLatitude: cart.deliveryLatitude,
          initialLongitude: cart.deliveryLongitude,
        ),
      ),
    );

    if (selected == null) return;

    cart.setDeliveryLocation(selected.latitude, selected.longitude);
  }

  Future<void> submitOrder() async {
    final cart = CartController.instance;

    if (submitting ||
        cart.isEmpty ||
        cart.businessId == null ||
        cart.deliveryLatitude == null ||
        cart.deliveryLongitude == null ||
        cart.deliveryFee == null ||
        cart.deliveryQuoteId == null) {
      return;
    }

    setState(() => submitting = true);

    try {
      final response = await Supabase.instance.client.rpc(
        'create_order',
        params: {
          'p_business_id': cart.businessId,
          'p_delivery_latitude': cart.deliveryLatitude,
          'p_delivery_longitude': cart.deliveryLongitude,
          'p_delivery_fee': cart.deliveryFee,
          'p_distance_km': cart.deliveryDistanceKm,
          'p_duration_minutes': cart.deliveryDurationMinutes,
          'p_quote_id': cart.deliveryQuoteId,
          'p_items': cart.orderItems,
        },
      );

      if (response == null) {
        throw Exception('فشل إنشاء الطلب');
      }

      cart.clear();

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('تم إرسال طلبك بنجاح، بانتظار موافقة النشاط'),
          backgroundColor: Colors.green,
        ),
      );

      Navigator.of(context).pop();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('تعذر إرسال الطلب: ${e.toString()}'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) setState(() => submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cart = CartController.instance;

    return Directionality(
      textDirection: TextDirection.rtl,
      child: AnimatedBuilder(
        animation: cart,
        builder: (context, _) {
          return Scaffold(
            appBar: AppBar(title: const Text('السلة')),
            body: cart.isEmpty
                ? const Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.shopping_basket_outlined,
                          size: 75,
                          color: AppTheme.green,
                        ),
                        SizedBox(height: 15),
                        Text('ما عندك منتجات بالسلة حالياً'),
                      ],
                    ),
                  )
                : ListView(
                    padding: const EdgeInsets.all(14),
                    children: [
                      Card(
                        child: ListTile(
                          leading: const Icon(
                            Icons.storefront,
                            color: AppTheme.green,
                          ),
                          title: Text(cart.businessName ?? 'النشاط'),
                          subtitle: const Text('منتجات طلبك'),
                        ),
                      ),
                      const SizedBox(height: 12),
                      for (final item in cart.items)
                        Card(
                          child: ListTile(
                            title: Text(item.name),
                            subtitle: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('${item.unitPrice} د.ع للقطعة'),
                                Text('المجموع: ${item.subtotal} د.ع'),
                              ],
                            ),
                            trailing: SizedBox(
                              width: 135,
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  IconButton(
                                    onPressed: () =>
                                        cart.increase(item.productId),
                                    icon: const Icon(Icons.add_circle_outline),
                                  ),
                                  Text('${item.quantity}'),
                                  IconButton(
                                    onPressed: () =>
                                        cart.decrease(item.productId),
                                    icon: const Icon(
                                      Icons.remove_circle_outline,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      const Divider(height: 30),
                      ListTile(
                        title: const Text(
                          'مجموع المنتجات التقديري',
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                        trailing: Text(
                          '${cart.subtotal} د.ع',
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: AppTheme.darkGreen,
                          ),
                        ),
                      ),
                      Card(
                        child: ListTile(
                          leading: const Icon(
                            Icons.location_on,
                            color: AppTheme.green,
                          ),
                          title: const Text('موقع تسليم الطلب'),
                          subtitle: Text(
                            cart.deliveryLatitude == null
                                ? 'لم تحدد موقع التسليم بعد'
                                : 'تم تحديد الموقع على الخريطة',
                          ),
                          trailing: const Icon(Icons.edit_location_alt),
                          onTap: () => selectDeliveryLocation(context),
                        ),
                      ),
                      const SizedBox(height: 10),
                      FilledButton.icon(
                        onPressed: calculating || cart.deliveryLatitude == null
                            ? null
                            : calculateDelivery,
                        icon: const Icon(Icons.route),
                        label: Text(
                          calculating
                              ? 'جاري حساب المسافة...'
                              : 'احسب أجرة التوصيل',
                        ),
                      ),
                      if (cart.deliveryFee != null) ...[
                        ListTile(
                          title: const Text('مسافة الطريق'),
                          trailing: Text('${cart.deliveryDistanceKm} كم'),
                        ),
                        ListTile(
                          title: const Text('أجرة الدلفري'),
                          trailing: Text('${cart.deliveryFee} د.ع'),
                        ),
                        ListTile(
                          title: const Text(
                            'المجموع التقديري مع التوصيل',
                            style: TextStyle(fontWeight: FontWeight.bold),
                          ),
                          trailing: Text(
                            '${cart.estimatedTotal} د.ع',
                            style: const TextStyle(
                              color: AppTheme.darkGreen,
                              fontWeight: FontWeight.bold,
                              fontSize: 18,
                            ),
                          ),
                        ),
                        const Text(
                          'السعر تقديري ويُعاد التحقق منه عند تأكيد الطلب.',
                          textAlign: TextAlign.center,
                        ),
                      ] else
                        const ListTile(
                          leading: Icon(Icons.info_outline),
                          title: Text('أجرة التوصيل غير محسوبة بعد'),
                        ),
                      const SizedBox(height: 15),
                      FilledButton.icon(
                        onPressed: (submitting ||
                                cart.deliveryFee == null ||
                                cart.deliveryQuoteId == null)
                            ? null
                            : submitOrder,
                        icon: submitting
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : const Icon(Icons.check_circle_outline),
                        label: Text(
                          submitting ? 'جاري إرسال الطلب...' : 'تأكيد الطلب',
                        ),
                      ),
                      TextButton(
                        onPressed: cart.clear,
                        child: const Text(
                          'تفريغ السلة',
                          style: TextStyle(color: Colors.red),
                        ),
                      ),
                    ],
                  ),
          );
        },
      ),
    );
  }
}
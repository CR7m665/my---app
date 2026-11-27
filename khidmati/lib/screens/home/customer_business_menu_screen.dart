import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/theme/app_theme.dart';
import '../../core/cart/cart_controller.dart';

class CustomerBusinessMenuScreen extends StatefulWidget {
  final String businessId;

  const CustomerBusinessMenuScreen({super.key, required this.businessId});

  @override
  State<CustomerBusinessMenuScreen> createState() =>
      _CustomerBusinessMenuScreenState();
}

class _CustomerBusinessMenuScreenState
    extends State<CustomerBusinessMenuScreen> {
  final supabase = Supabase.instance.client;

  bool loading = true;
  String? errorMessage;
  Map<String, dynamic>? business;
  List<Map<String, dynamic>> categories = [];
  List<Map<String, dynamic>> products = [];

  @override
  void initState() {
    super.initState();
    loadMenu();
  }

  Future<void> loadMenu() async {
    setState(() {
      loading = true;
      errorMessage = null;
    });

    try {
      final businessRow = await supabase
          .from('businesses')
          .select('id, business_name, business_type, is_open, cover_image_url')
          .eq('id', widget.businessId)
          .single();

      final categoryRows = await supabase
          .from('product_categories')
          .select('id, name, sort_order')
          .eq('business_id', widget.businessId)
          .order('sort_order')
          .order('created_at');

      final productRows = await supabase
          .from('products')
          .select(
            'id, category_id, name, description, image_url, '
            'price, sale_price, is_available',
          )
          .eq('business_id', widget.businessId)
          .eq('is_available', true)
          .order('created_at');

      if (!mounted) return;

      setState(() {
        business = businessRow;
        categories = List<Map<String, dynamic>>.from(categoryRows);
        products = List<Map<String, dynamic>>.from(productRows);
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => errorMessage = 'تعذر تحميل المنيو، حاول مرة ثانية');
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  void addToCart(Map<String, dynamic> product) {
    if (business?['is_open'] != true) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('هذا النشاط مغلق حالياً')));
      return;
    }

    final price = num.tryParse(
      (product['sale_price'] ?? product['price']).toString(),
    );

    if (price == null || price <= 0) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('سعر المنتج غير صالح')));
      return;
    }

    final added = CartController.instance.addProduct(
      newBusinessId: widget.businessId,
      newBusinessName: business?['business_name'] as String? ?? '',
      productId: product['id'] as String,
      name: product['name'] as String,
      unitPrice: price,
      imageUrl: product['image_url'] as String?,
    );

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          added
              ? 'تمت إضافة المنتج للسلة'
              : 'السلة تحتوي منتجات نشاط آخر أو وصلت للكمية القصوى',
        ),
      ),
    );
  }

  Widget productCard(Map<String, dynamic> product) {
    final imageUrl = product['image_url'] as String?;
    final hasSale = product['sale_price'] != null;
    final originalPrice = product['price'].toString();
    final finalPrice = (product['sale_price'] ?? product['price']).toString();

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: Padding(
        padding: const EdgeInsets.all(10),
        child: Row(
          children: [
            if (imageUrl != null && imageUrl.isNotEmpty)
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: Image.network(
                  imageUrl,
                  width: 90,
                  height: 90,
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) =>
                      const Icon(Icons.fastfood, size: 65),
                ),
              )
            else
              const SizedBox(
                width: 90,
                height: 90,
                child: Icon(Icons.fastfood, color: AppTheme.green, size: 55),
              ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    product['name'] as String,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                  if ((product['description'] ?? '').toString().isNotEmpty)
                    Text(
                      product['description'].toString(),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  const SizedBox(height: 8),
                  if (hasSale)
                    Text(
                      '$originalPrice د.ع',
                      style: const TextStyle(
                        color: Colors.grey,
                        decoration: TextDecoration.lineThrough,
                      ),
                    ),
                  Text(
                    '$finalPrice د.ع',
                    style: const TextStyle(
                      color: AppTheme.darkGreen,
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                  const SizedBox(height: 8),
                  FilledButton.icon(
                    onPressed: business?['is_open'] == true
                        ? () => addToCart(product)
                        : null,
                    icon: const Icon(Icons.add_shopping_cart, size: 18),
                    label: const Text('إضافة للسلة'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isOpen = business?['is_open'] == true;

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(
          title: Text(business?['business_name'] as String? ?? 'المنيو'),
        ),
        body: loading
            ? const Center(child: CircularProgressIndicator())
            : errorMessage != null
            ? Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(errorMessage!),
                    TextButton(
                      onPressed: loadMenu,
                      child: const Text('إعادة المحاولة'),
                    ),
                  ],
                ),
              )
            : RefreshIndicator(
                onRefresh: loadMenu,
                child: ListView(
                  padding: const EdgeInsets.all(14),
                  children: [
                    Card(
                      color: isOpen
                          ? Colors.blue.withValues(alpha: 0.08)
                          : Colors.red.withValues(alpha: 0.08),
                      child: ListTile(
                        leading: CircleAvatar(
                          radius: 20,
                          backgroundColor: isOpen ? Colors.blue : Colors.red,
                        ),
                        title: Text(
                          isOpen ? 'مفتوح الآن' : 'مغلق حالياً',
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        subtitle: Text(
                          isOpen
                              ? 'تصفح المنتجات واختر طلبك'
                              : 'يمكنك تصفح المنيو، لكن الطلبات متوقفة',
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    for (final category in categories) ...[
                      Text(
                        category['name'] as String,
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      const SizedBox(height: 8),
                      for (final product in products.where(
                        (item) => item['category_id'] == category['id'],
                      ))
                        productCard(product),
                      const SizedBox(height: 14),
                    ],
                    if (products.any(
                      (item) => item['category_id'] == null,
                    )) ...[
                      Text(
                        'منتجات أخرى',
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      const SizedBox(height: 8),
                      for (final product in products.where(
                        (item) => item['category_id'] == null,
                      ))
                        productCard(product),
                    ],
                    if (products.isEmpty)
                      const Padding(
                        padding: EdgeInsets.all(30),
                        child: Center(
                          child: Text('لا توجد منتجات متوفرة حالياً'),
                        ),
                      ),
                  ],
                ),
              ),
      ),
    );
  }
}

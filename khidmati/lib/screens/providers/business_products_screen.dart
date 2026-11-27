import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/theme/app_theme.dart';

class BusinessProductsScreen extends StatefulWidget {
  final String businessId;
  final String categoryId;
  final String categoryName;

  const BusinessProductsScreen({
    super.key,
    required this.businessId,
    required this.categoryId,
    required this.categoryName,
  });

  @override
  State<BusinessProductsScreen> createState() => _BusinessProductsScreenState();
}

class _BusinessProductsScreenState extends State<BusinessProductsScreen> {
  final supabase = Supabase.instance.client;
  bool loading = true;
  List<Map<String, dynamic>> products = [];

  @override
  void initState() {
    super.initState();
    loadProducts();
  }

  Future<void> loadProducts() async {
    setState(() => loading = true);

    try {
      final rows = await supabase
          .from('products')
          .select(
            'id, name, description, price, sale_price, is_available, image_url',
          )
          .eq('business_id', widget.businessId)
          .eq('category_id', widget.categoryId)
          .order('created_at');

      if (!mounted) return;
      setState(() => products = List<Map<String, dynamic>>.from(rows));
    } catch (_) {
      showMessage('تعذر تحميل المنتجات');
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  void showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> editProduct([Map<String, dynamic>? product]) async {
    final name = TextEditingController(text: product?['name'] as String? ?? '');
    final description = TextEditingController(
      text: product?['description'] as String? ?? '',
    );
    final price = TextEditingController(
      text: product?['price']?.toString() ?? '',
    );
    final salePrice = TextEditingController(
      text: product?['sale_price']?.toString() ?? '',
    );

    bool available = product?['is_available'] as bool? ?? true;

    final data = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(product == null ? 'إضافة منتج' : 'تعديل المنتج'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: name,
                  maxLength: 100,
                  decoration: const InputDecoration(labelText: 'اسم المنتج'),
                ),
                TextField(
                  controller: description,
                  maxLines: 2,
                  decoration: const InputDecoration(labelText: 'الوصف'),
                ),
                TextField(
                  controller: price,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'السعر بالدينار العراقي',
                  ),
                ),
                TextField(
                  controller: salePrice,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'سعر العرض (اختياري)',
                  ),
                ),
                SwitchListTile(
                  title: const Text('المنتج متوفر'),
                  value: available,
                  onChanged: (value) => setDialogState(() => available = value),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('إلغاء'),
            ),
            FilledButton(
              onPressed: () {
                final regularPrice = num.tryParse(price.text.trim());
                final discount = salePrice.text.trim().isEmpty
                    ? null
                    : num.tryParse(salePrice.text.trim());

                if (name.text.trim().isEmpty ||
                    regularPrice == null ||
                    regularPrice <= 0 ||
                    (salePrice.text.trim().isNotEmpty && discount == null) ||
                    (discount != null &&
                        (discount < 0 || discount >= regularPrice))) {
                  ScaffoldMessenger.of(dialogContext).showSnackBar(
                    const SnackBar(
                      content: Text('تحقق من الاسم والسعر وسعر العرض'),
                    ),
                  );
                  return;
                }

                Navigator.pop(dialogContext, {
                  'name': name.text.trim(),
                  'description': description.text.trim(),
                  'price': regularPrice,
                  'sale_price': discount,
                  'is_available': available,
                });
              },
              child: const Text('حفظ'),
            ),
          ],
        ),
      ),
    );

    name.dispose();
    description.dispose();
    price.dispose();
    salePrice.dispose();

    if (data == null || !mounted) return;

    try {
      if (product == null) {
        await supabase.from('products').insert({
          ...data,
          'business_id': widget.businessId,
          'category_id': widget.categoryId,
        });
      } else {
        await supabase
            .from('products')
            .update(data)
            .eq('id', product['id'])
            .eq('business_id', widget.businessId);
      }

      await loadProducts();
      showMessage('تم حفظ المنتج بنجاح');
    } catch (_) {
      showMessage('تعذر حفظ المنتج');
    }
  }

  Future<void> toggleProduct(Map<String, dynamic> product) async {
    try {
      await supabase
          .from('products')
          .update({'is_available': product['is_available'] != true})
          .eq('id', product['id'])
          .eq('business_id', widget.businessId);

      await loadProducts();
    } catch (_) {
      showMessage('تعذر تغيير توفر المنتج');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(title: Text(widget.categoryName)),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: () => editProduct(),
          backgroundColor: AppTheme.green,
          foregroundColor: Colors.white,
          icon: const Icon(Icons.add),
          label: const Text('إضافة منتج'),
        ),
        body: loading
            ? const Center(child: CircularProgressIndicator())
            : products.isEmpty
            ? const Center(child: Text('لا توجد منتجات بهذا القسم حالياً'))
            : RefreshIndicator(
                onRefresh: loadProducts,
                child: ListView.builder(
                  padding: const EdgeInsets.fromLTRB(12, 12, 12, 90),
                  itemCount: products.length,
                  itemBuilder: (context, index) {
                    final product = products[index];
                    final discounted = product['sale_price'] != null;

                    return Card(
                      child: ListTile(
                        leading: const Icon(
                          Icons.inventory_2_outlined,
                          color: AppTheme.green,
                        ),
                        title: Text(product['name'] as String),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if ((product['description'] ?? '')
                                .toString()
                                .isNotEmpty)
                              Text(product['description'].toString()),
                            Text(
                              discounted
                                  ? '${product['price']} ← ${product['sale_price']} د.ع'
                                  : '${product['price']} د.ع',
                            ),
                            Text(
                              product['is_available'] == true
                                  ? 'متوفر'
                                  : 'غير متوفر',
                              style: TextStyle(
                                color: product['is_available'] == true
                                    ? Colors.green
                                    : Colors.red,
                              ),
                            ),
                          ],
                        ),
                        trailing: PopupMenuButton<String>(
                          onSelected: (action) {
                            if (action == 'edit') {
                              editProduct(product);
                            } else if (action == 'toggle') {
                              toggleProduct(product);
                            }
                          },
                          itemBuilder: (_) => [
                            const PopupMenuItem(
                              value: 'edit',
                              child: Text('تعديل'),
                            ),
                            PopupMenuItem(
                              value: 'toggle',
                              child: Text(
                                product['is_available'] == true
                                    ? 'إخفاء المنتج'
                                    : 'إظهار المنتج',
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
      ),
    );
  }
}

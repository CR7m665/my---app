import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/theme/app_theme.dart';

class BusinessMenuScreen extends StatefulWidget {
  const BusinessMenuScreen({super.key});

  @override
  State<BusinessMenuScreen> createState() => _BusinessMenuScreenState();
}

class _BusinessMenuScreenState extends State<BusinessMenuScreen> {
  final supabase = Supabase.instance.client;

  bool loading = true;
  String? businessId;
  String? businessName;
  String? errorMessage;
  List<Map<String, dynamic>> categories = [];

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
      final user = supabase.auth.currentUser;
      if (user == null) throw Exception('يرجى تسجيل الدخول');

      final business = await supabase
          .from('businesses')
          .select('id, business_name')
          .eq('owner_id', user.id)
          .maybeSingle();

      if (business == null) {
        throw Exception('لم يتم العثور على نشاطك التجاري');
      }

      final id = business['id'] as String;

      final rows = await supabase
          .from('product_categories')
          .select('id, name, sort_order')
          .eq('business_id', id)
          .order('sort_order')
          .order('created_at');

      if (!mounted) return;

      setState(() {
        businessId = id;
        businessName = business['business_name'] as String?;
        categories = List<Map<String, dynamic>>.from(rows);
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => errorMessage = 'تعذر تحميل أقسام المنيو');
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> editCategory([Map<String, dynamic>? category]) async {
    if (businessId == null) return;

    final controller = TextEditingController(
      text: category?['name'] as String? ?? '',
    );

    final name = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(category == null ? 'إضافة قسم' : 'تعديل القسم'),
        content: TextField(
          controller: controller,
          autofocus: true,
          maxLength: 80,
          decoration: const InputDecoration(
            labelText: 'اسم القسم',
            hintText: 'مثلاً: برغر أو مشروبات',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('إلغاء'),
          ),
          FilledButton(
            onPressed: () =>
                Navigator.pop(dialogContext, controller.text.trim()),
            child: const Text('حفظ'),
          ),
        ],
      ),
    );

    controller.dispose();

    if (name == null || name.isEmpty || !mounted) return;

    try {
      if (category == null) {
        await supabase.from('product_categories').insert({
          'business_id': businessId,
          'name': name,
          'sort_order': categories.length,
        });
      } else {
        await supabase
            .from('product_categories')
            .update({'name': name})
            .eq('id', category['id'])
            .eq('business_id', businessId!);
      }

      await loadMenu();
    } catch (_) {
      showError('تعذر حفظ القسم');
    }
  }

  Future<void> deleteCategory(Map<String, dynamic> category) async {
    if (businessId == null) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('حذف القسم'),
        content: Text(
          'هل تريد حذف قسم "${category['name']}"؟ '
          'المنتجات المرتبطة به تبقى محفوظة بدون قسم.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('إلغاء'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('حذف'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    try {
      await supabase
          .from('product_categories')
          .delete()
          .eq('id', category['id'])
          .eq('business_id', businessId!);

      await loadMenu();
    } catch (_) {
      showError('تعذر حذف القسم');
    }
  }

  void showError(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(title: Text(businessName ?? 'إدارة المنيو')),
        floatingActionButton: businessId == null
            ? null
            : FloatingActionButton.extended(
                onPressed: () => editCategory(),
                backgroundColor: AppTheme.green,
                foregroundColor: Colors.white,
                icon: const Icon(Icons.add),
                label: const Text('إضافة قسم'),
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
            : categories.isEmpty
            ? const Center(
                child: Text(
                  'ما عندك أقسام حالياً.\n'
                  'اضغط إضافة قسم حتى تبدأ بتنظيم منتجاتك.',
                  textAlign: TextAlign.center,
                ),
              )
            : RefreshIndicator(
                onRefresh: loadMenu,
                child: ListView.builder(
                  padding: const EdgeInsets.fromLTRB(12, 12, 12, 90),
                  itemCount: categories.length,
                  itemBuilder: (context, index) {
                    final category = categories[index];

                    return Card(
                      child: ListTile(
                        leading: const Icon(
                          Icons.folder_outlined,
                          color: AppTheme.green,
                        ),
                        title: Text(category['name'] as String),
                        subtitle: const Text('قسم منتجات'),
                        trailing: PopupMenuButton<String>(
                          onSelected: (action) {
                            if (action == 'edit') {
                              editCategory(category);
                            } else if (action == 'delete') {
                              deleteCategory(category);
                            }
                          },
                          itemBuilder: (_) => const [
                            PopupMenuItem(
                              value: 'edit',
                              child: Text('تعديل الاسم'),
                            ),
                            PopupMenuItem(
                              value: 'delete',
                              child: Text('حذف القسم'),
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

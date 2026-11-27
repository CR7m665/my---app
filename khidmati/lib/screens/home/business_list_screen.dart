import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/theme/app_theme.dart';

class BusinessListScreen extends StatefulWidget {
  final bool restaurants;

  const BusinessListScreen({super.key, required this.restaurants});

  @override
  State<BusinessListScreen> createState() => _BusinessListScreenState();
}

class _BusinessListScreenState extends State<BusinessListScreen> {
  final supabase = Supabase.instance.client;
  bool loading = true;
  String? errorMessage;
  List<Map<String, dynamic>> businesses = [];

  @override
  void initState() {
    super.initState();
    loadBusinesses();
  }

  Future<void> loadBusinesses() async {
    setState(() {
      loading = true;
      errorMessage = null;
    });

    try {
      final user = supabase.auth.currentUser;
      if (user == null) throw Exception('يرجى تسجيل الدخول');

      final profile = await supabase
          .from('profiles')
          .select('governorate, district')
          .eq('id', user.id)
          .single();

      final governorate = profile['governorate'] as String?;
      final district = profile['district'] as String?;

      if (governorate == null ||
          district == null ||
          governorate.isEmpty ||
          district.isEmpty) {
        throw Exception('يرجى تحديد محافظتك ومنطقتك في حسابك');
      }

      var query = supabase
          .from('businesses')
          .select('id, business_name, business_type, cover_image_url, is_open')
          .eq('governorate', governorate)
          .eq('district', district)
          .eq('is_verified', true);

      if (widget.restaurants) {
        query = query.eq('business_type', 'restaurant');
      } else {
        query = query.neq('business_type', 'restaurant');
      }

      final rows = await query.order('business_name');

      if (!mounted) return;
      setState(() {
        businesses = List<Map<String, dynamic>>.from(rows);
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        errorMessage = e is PostgrestException
            ? 'تعذر تحميل الأنشطة، تحقق من الاتصال'
            : e.toString().replaceFirst('Exception: ', '');
      });
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final title = widget.restaurants ? 'مطاعم منطقتك' : 'محلات منطقتك';

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(title: Text(title)),
        body: loading
            ? const Center(child: CircularProgressIndicator())
            : errorMessage != null
            ? Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(errorMessage!, textAlign: TextAlign.center),
                    TextButton(
                      onPressed: loadBusinesses,
                      child: const Text('إعادة المحاولة'),
                    ),
                  ],
                ),
              )
            : businesses.isEmpty
            ? Center(
                child: Text(
                  widget.restaurants
                      ? 'لا توجد مطاعم مسجلة بمنطقتك حالياً'
                      : 'لا توجد محلات مسجلة بمنطقتك حالياً',
                ),
              )
            : RefreshIndicator(
                onRefresh: loadBusinesses,
                child: ListView.builder(
                  padding: const EdgeInsets.all(12),
                  itemCount: businesses.length,
                  itemBuilder: (context, index) {
                    final business = businesses[index];
                    final isOpen = business['is_open'] == true;
                    final imageUrl = business['cover_image_url'] as String?;

                    return Card(
                      margin: const EdgeInsets.only(bottom: 12),
                      child: ListTile(
                        contentPadding: const EdgeInsets.all(12),
                        leading: imageUrl != null && imageUrl.isNotEmpty
                            ? ClipRRect(
                                borderRadius: BorderRadius.circular(10),
                                child: Image.network(
                                  imageUrl,
                                  width: 65,
                                  height: 65,
                                  fit: BoxFit.cover,
                                  errorBuilder: (_, _, _) =>
                                      const Icon(Icons.store, size: 45),
                                ),
                              )
                            : const Icon(
                                Icons.storefront_rounded,
                                size: 45,
                                color: AppTheme.green,
                              ),
                        title: Text(
                          business['business_name'] as String,
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        subtitle: Row(
                          children: [
                            Container(
                              width: 15,
                              height: 15,
                              decoration: BoxDecoration(
                                color: isOpen ? Colors.blue : Colors.red,
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(isOpen ? 'مفتوح' : 'مغلق'),
                          ],
                        ),
                        trailing: const Icon(Icons.chevron_left),
                        onTap: () {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('جاري تجهيز عرض منيو هذا النشاط'),
                            ),
                          );
                        },
                      ),
                    );
                  },
                ),
              ),
      ),
    );
  }
}

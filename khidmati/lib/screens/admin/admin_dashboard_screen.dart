import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/theme/app_theme.dart';
import 'manage_ads_screen.dart';

class AdminDashboardScreen extends StatefulWidget {
  const AdminDashboardScreen({super.key});

  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen> {
  bool isLoading = true;
  String? errorMessage;
  List<Map<String, dynamic>> registrations = [];

  @override
  void initState() {
    super.initState();
    loadRegistrations();
  }

  Future<void> loadRegistrations() async {
    setState(() {
      isLoading = true;
      errorMessage = null;
    });

    try {
      final result = await Supabase.instance.client
          .from('provider_registrations')
          .select(
            'id, user_id, account_type, profession, business_name, '
            'full_name, phone, vehicle_type, '
            'vehicle_registration_number, latitude, longitude, '
            'status, created_at',
          )
          .order('created_at', ascending: false);

      if (!mounted) return;

      setState(() {
        registrations = List<Map<String, dynamic>>.from(result);
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        errorMessage = 'تعذر تحميل طلبات التسجيل';
      });
    } finally {
      if (mounted) setState(() => isLoading = false);
    }
  }

  String accountName(String type) {
    switch (type) {
      case 'worker':
        return 'عمال الخدمات';
      case 'delivery':
        return 'الدلفري';
      case 'taxi':
        return 'التكسي';
      case 'business':
        return 'المطاعم والمحلات';
      default:
        return 'أخرى';
    }
  }

  String vehicleName(String? type) {
    switch (type) {
      case 'car':
        return 'سيارة';
      case 'tuktuk':
        return 'تكتك';
      case 'motorcycle':
        return 'دراجة نارية';
      default:
        return 'غير محدد';
    }
  }

  String statusName(String status) {
    switch (status) {
      case 'pending':
        return 'قيد المراجعة';
      case 'approved':
        return 'مقبول';
      case 'rejected':
        return 'مرفوض';
      default:
        return status;
    }
  }

  Future<void> reviewRegistration(
    Map<String, dynamic> registration,
    String decision,
  ) async {
    try {
      await Supabase.instance.client.rpc(
        'review_provider_registration',
        params: {
          'p_registration_id': registration['id'],
          'p_decision': decision,
        },
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            decision == 'approved'
                ? 'تم قبول طلب التسجيل'
                : 'تم رفض طلب التسجيل',
          ),
        ),
      );

      await loadRegistrations();
    } on PostgrestException catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('تعذر تنفيذ القرار: ${e.message}')),
      );
    }
  }

  void showRegistrationDetails(Map<String, dynamic> registration) {
    final status = registration['status'] as String? ?? '';

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (sheetContext) {
        Widget detail(String title, dynamic value) {
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Text('$title: ${value ?? 'غير متوفر'}'),
          );
        }

        return Directionality(
          textDirection: TextDirection.rtl,
          child: SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    registration['full_name'] as String? ?? 'مقدم خدمة',
                    style: const TextStyle(
                      fontSize: 23,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 18),
                  detail(
                    'نوع الحساب',
                    accountName(registration['account_type'] ?? ''),
                  ),
                  detail('المهنة', registration['profession']),
                  detail('اسم النشاط', registration['business_name']),
                  detail('الهاتف', registration['phone']),
                  FutureBuilder<dynamic>(
                    future: Supabase.instance.client.rpc(
                      'admin_provider_identity_last4',
                      params: {'p_user_id': registration['user_id']},
                    ),
                    builder: (context, snapshot) {
                      if (snapshot.connectionState == ConnectionState.waiting) {
                        return const Text('جارٍ تحميل بيانات الهوية...');
                      }

                      if (snapshot.hasError) {
                        return const Text('تعذر تحميل بيانات الهوية');
                      }

                      final last4 = snapshot.data?.toString();

                      return detail(
                        'البطاقة الوطنية',
                        last4 == null || last4.isEmpty
                            ? 'غير متوفرة'
                            : '**** $last4',
                      );
                    },
                  ),
                  detail(
                    'نوع المركبة',
                    vehicleName(registration['vehicle_type'] as String?),
                  ),
                  detail(
                    'رقم السنوية',
                    registration['vehicle_registration_number'],
                  ),
                  detail('خط العرض', registration['latitude']),
                  detail('خط الطول', registration['longitude']),
                  detail('الحالة', statusName(status)),
                  const SizedBox(height: 20),
                  if (status == 'pending') ...[
                    FilledButton.icon(
                      onPressed: () async {
                        Navigator.pop(sheetContext);
                        await reviewRegistration(registration, 'approved');
                      },
                      icon: const Icon(Icons.check_circle_outline),
                      label: const Text('قبول الطلب'),
                    ),
                    const SizedBox(height: 10),
                    OutlinedButton.icon(
                      onPressed: () async {
                        Navigator.pop(sheetContext);
                        await reviewRegistration(registration, 'rejected');
                      },
                      icon: const Icon(Icons.cancel_outlined),
                      label: const Text('رفض الطلب'),
                    ),
                  ],
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final grouped = <String, List<Map<String, dynamic>>>{};

    for (final registration in registrations) {
      final type = registration['account_type'] as String? ?? '';
      final profession = registration['profession'] as String? ?? '';
      final businessName = registration['business_name'] as String? ?? '';

      final group = type == 'worker'
          ? '${accountName(type)} / $profession'
          : type == 'business'
          ? '${accountName(type)} / $businessName'
          : accountName(type);

      grouped.putIfAbsent(group, () => []).add(registration);
    }

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('إدارة خدماتي'),
          actions: [
            IconButton(
              tooltip: 'إدارة الإعلانات',
              icon: const Icon(Icons.campaign_outlined),
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const ManageAdsScreen()),
                );
              },
            ),
            IconButton(
              onPressed: loadRegistrations,
              icon: const Icon(Icons.refresh),
            ),
            IconButton(
              onPressed: () => Supabase.instance.client.auth.signOut(),
              icon: const Icon(Icons.logout),
            ),
          ],
        ),
        body: isLoading
            ? const Center(child: CircularProgressIndicator())
            : errorMessage != null
            ? Center(child: Text(errorMessage!))
            : registrations.isEmpty
            ? const Center(child: Text('لا توجد طلبات تسجيل حالياً'))
            : ListView(
                padding: const EdgeInsets.all(16),
                children: grouped.entries.map((entry) {
                  return Card(
                    child: ExpansionTile(
                      leading: const Icon(
                        Icons.folder_outlined,
                        color: AppTheme.green,
                      ),
                      title: Text(entry.key),
                      subtitle: Text('${entry.value.length} ملف'),
                      children: entry.value.map((registration) {
                        final status = registration['status'] as String? ?? '';

                        return ListTile(
                          leading: const Icon(Icons.person_outline),
                          title: Text(
                            registration['full_name'] as String? ?? 'بدون اسم',
                          ),
                          subtitle: Text(statusName(status)),
                          trailing: const Icon(Icons.chevron_left),
                          onTap: () => showRegistrationDetails(registration),
                        );
                      }).toList(),
                    ),
                  );
                }).toList(),
              ),
      ),
    );
  }
}

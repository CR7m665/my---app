import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/account_types.dart';
import '../auth/auth_gate.dart';

import 'delivery_orders_screen.dart';
import 'business_menu_screen.dart'; 
import 'business_orders_screen.dart'; 

class ProviderHomeScreen extends StatefulWidget {
  final String accountType;

  const ProviderHomeScreen({super.key, required this.accountType});

  @override
  State<ProviderHomeScreen> createState() => _ProviderHomeScreenState();
}

class _ProviderHomeScreenState extends State<ProviderHomeScreen> {
  bool isLoading = true;
  bool isSaving = false;
  bool isOpen = false;
  String? errorMessage;

  @override
  void initState() {
    super.initState();
    loadAvailability();
  }

  Future<void> loadAvailability() async {
    try {
      final user = Supabase.instance.client.auth.currentUser;

      if (user == null) {
        throw Exception('يرجى تسجيل الدخول');
      }

      final isBusiness =
          AccountTypes.normalize(widget.accountType) == AccountTypes.business;

      final result = isBusiness
          ? await Supabase.instance.client
                .from('businesses')
                .select('is_open')
                .eq('owner_id', user.id)
                .maybeSingle()
          : await Supabase.instance.client
                .from('provider_availability')
                .select('is_open')
                .eq('user_id', user.id)
                .maybeSingle();

      if (!mounted) return;

      setState(() {
        isOpen = result?['is_open'] as bool? ?? false;
        errorMessage = null;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => errorMessage = 'تعذر تحميل حالة العمل');
    } finally {
      if (mounted) setState(() => isLoading = false);
    }
  }

  Future<void> toggleAvailability() async {
    if (isSaving) return;

    setState(() => isSaving = true);

    try {
      final isBusiness =
          AccountTypes.normalize(widget.accountType) == AccountTypes.business;

      bool newState;

      if (isBusiness) {
        final user = Supabase.instance.client.auth.currentUser;
        if (user == null) throw Exception('يرجى تسجيل الدخول');

        final result = await Supabase.instance.client
            .from('businesses')
            .update({'is_open': !isOpen})
            .eq('owner_id', user.id)
            .select('is_open')
            .single();

        newState = result['is_open'] == true;
      } else {
        final result = await Supabase.instance.client.rpc(
          'set_provider_availability',
          params: {'p_is_open': !isOpen},
        );
        newState = result == true;
      }

      if (!mounted) return;

      setState(() {
        isOpen = newState;
        errorMessage = null;
      });
    } on PostgrestException catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('تعذر تغيير حالة العمل: ${e.message}')),
      );
    } finally {
      if (mounted) setState(() => isSaving = false);
    }
  }

  Future<void> signOut() async {
    await Supabase.instance.client.auth.signOut();

    if (!mounted) return;

    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const AuthGate()),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final accountName = AccountTypes.displayName(widget.accountType);
    final normalizedType = AccountTypes.normalize(widget.accountType);

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(
          title: Text(accountName),
          actions: [
            IconButton(
              onPressed: signOut,
              icon: const Icon(Icons.logout),
              tooltip: 'تسجيل الخروج',
            ),
          ],
        ),
        body: isLoading
            ? const Center(child: CircularProgressIndicator())
            : Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(
                        Icons.work_outline_rounded,
                        size: 75,
                        color: AppTheme.green,
                      ),
                      const SizedBox(height: 20),
                      Text(
                        'مرحباً بك في خدماتي',
                        style: Theme.of(context).textTheme.headlineSmall,
                      ),
                      const SizedBox(height: 12),
                      Text(accountName, style: const TextStyle(fontSize: 18)),
                      const SizedBox(height: 35),
                      GestureDetector(
                        onTap: isSaving ? null : toggleAvailability,
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 250),
                          width: 145,
                          height: 145,
                          decoration: BoxDecoration(
                            color: isOpen ? Colors.blue : Colors.red,
                            shape: BoxShape.circle,
                            boxShadow: [
                              BoxShadow(
                                color: (isOpen ? Colors.blue : Colors.red)
                                    .withValues(alpha: 0.25),
                                blurRadius: 18,
                                spreadRadius: 5,
                              ),
                            ],
                          ),
                          alignment: Alignment.center,
                          child: isSaving
                              ? const CircularProgressIndicator(
                                  color: Colors.white,
                                )
                              : Text(
                                  isOpen ? 'مفتوح' : 'مغلق',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 25,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                        ),
                      ),
                      const SizedBox(height: 25),
                      Text(
                        isOpen
                            ? 'حسابك متاح لاستقبال الطلبات'
                            : 'حسابك مغلق حالياً',
                        textAlign: TextAlign.center,
                      ),
                      if (errorMessage != null) ...[
                        const SizedBox(height: 15),
                        Text(
                          errorMessage!,
                          style: const TextStyle(color: Colors.red),
                        ),
                      ],
                      if (normalizedType == AccountTypes.business) ...[
                        const SizedBox(height: 30),
                        FilledButton.icon(
                          onPressed: () {
                            Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => const BusinessMenuScreen(),
                              ),
                            );
                          },
                          icon: const Icon(Icons.restaurant_menu),
                          label: const Text('إدارة المنيو والمنتجات'),
                        ),
                        const SizedBox(height: 12),
                        SizedBox(
                          width: double.infinity,
                          child: FilledButton.icon(
                            onPressed: () {
                              Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) => const BusinessOrdersScreen(),
                                ),
                              );
                            },
                            icon: const Icon(Icons.receipt_long_outlined),
                            label: const Text('طلبات النشاط'),
                          ),
                        ),
                      ],
                      if (normalizedType == AccountTypes.delivery) ...[
                        const SizedBox(height: 30),
                        SizedBox(
                          width: double.infinity,
                          child: FilledButton.icon(
                            onPressed: () {
                              Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) => const DeliveryOrdersScreen(),
                                ),
                              );
                            },
                            icon: const Icon(Icons.delivery_dining, size: 28),
                            label: const Text(
                              'عروض وطلبات التوصيل',
                              style: TextStyle(fontSize: 16),
                            ),
                            style: FilledButton.styleFrom(
                              padding: const EdgeInsets.symmetric(vertical: 16),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
      ),
    );
  }
}
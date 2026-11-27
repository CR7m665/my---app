import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/pending_registration.dart';
import 'auth_gate.dart';
import '../providers/provider_home_screen.dart';

class ProviderStatusScreen extends StatefulWidget {
  const ProviderStatusScreen({super.key});

  @override
  State<ProviderStatusScreen> createState() => _ProviderStatusScreenState();
}

class _ProviderStatusScreenState extends State<ProviderStatusScreen> {
  bool isLoading = true;
  String status = 'pending';
  String? errorMessage;

  @override
  void initState() {
    super.initState();
    loadStatus();
  }

  Future<void> loadStatus() async {
    setState(() {
      isLoading = true;
      errorMessage = null;
    });

    try {
      final user = Supabase.instance.client.auth.currentUser;

      if (user == null) {
        throw Exception('يرجى تسجيل الدخول أولاً');
      }

      final result = await Supabase.instance.client
          .from('provider_registrations')
          .select('status, account_type')
          .eq('user_id', user.id)
          .maybeSingle();

      if (!mounted) return;

      final newStatus = result?['status'] as String? ?? 'not_submitted';

      if (newStatus == 'approved') {
        final accountType = result?['account_type'] as String? ?? 'worker';

        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(
            builder: (_) => ProviderHomeScreen(accountType: accountType),
          ),
          (route) => false,
        );
        return;
      }

      setState(() {
        status = newStatus;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        errorMessage = 'تعذر تحميل حالة الطلب. حاول مجدداً.';
      });
    } finally {
      if (mounted) {
        setState(() => isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    final isPending = status == 'pending';
    final isApproved = status == 'approved';
    final isRejected = status == 'rejected';

    final IconData icon = isPending
        ? Icons.hourglass_top_rounded
        : isApproved
        ? Icons.verified_rounded
        : isRejected
        ? Icons.cancel_outlined
        : Icons.assignment_outlined;

    final String title = isPending
        ? 'طلبك قيد المراجعة'
        : isApproved
        ? 'تمت الموافقة على حسابك'
        : isRejected
        ? 'طلب التسجيل يحتاج مراجعة'
        : 'لم يتم تقديم طلب التسجيل';

    final String description = isPending
        ? 'استلم فريق خدماتي طلبك، وسيتم مراجعته قبل تفعيل حسابك.'
        : isApproved
        ? 'تم قبول طلبك. سيتم تجهيز لوحة خدماتك.'
        : isRejected
        ? 'يرجى التواصل مع إدارة خدماتي لمعرفة التفاصيل.'
        : 'أكمل معلومات التسجيل حتى تتمكن من تقديم طلبك.';

    return Scaffold(
      appBar: AppBar(title: const Text('حالة التسجيل')),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 90, color: AppTheme.green),
              const SizedBox(height: 24),
              Text(
                errorMessage ?? title,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 23,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 14),
              if (errorMessage == null)
                Text(
                  description,
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 16),
                ),
              const SizedBox(height: 28),
              FilledButton.icon(
                onPressed: loadStatus,
                icon: const Icon(Icons.refresh_rounded),
                label: const Text('تحديث الحالة'),
              ),
              const SizedBox(height: 12),
              TextButton(
                onPressed: () async {
                  await Supabase.instance.client.auth.signOut();
                  await PendingRegistration.clear();

                  if (!mounted) return;

                  Navigator.of(this.context).pushAndRemoveUntil(
                    MaterialPageRoute(builder: (_) => const AuthGate()),
                    (route) => false,
                  );
                },
                child: const Text('تسجيل الخروج'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

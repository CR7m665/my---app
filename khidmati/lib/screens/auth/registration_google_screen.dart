import 'dart:async';

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/google_auth.dart';
import '../../core/utils/pending_registration.dart';
import '../home/home_screen.dart';
import 'location_screen.dart';

class RegistrationGoogleScreen extends StatefulWidget {
  final String accountType;
  final String? category;

  const RegistrationGoogleScreen({
    super.key,
    required this.accountType,
    this.category,
  });

  @override
  State<RegistrationGoogleScreen> createState() =>
      _RegistrationGoogleScreenState();
}

class _RegistrationGoogleScreenState extends State<RegistrationGoogleScreen> {
  final businessNameController = TextEditingController();
  bool isSigningIn = false;
  late final StreamSubscription<AuthState> authSubscription;

  @override
  void initState() {
    super.initState();
    authSubscription = Supabase.instance.client.auth.onAuthStateChange.listen((
      state,
    ) {
      if (state.event == AuthChangeEvent.signedIn && state.session != null) {
        _continueAfterSignIn(state.session!);
      }
    });
  }

  @override
  void dispose() {
    authSubscription.cancel();
    businessNameController.dispose();
    super.dispose();
  }

  bool get isBusiness =>
      widget.category == null &&
      widget.accountType != 'عامل توصيل طلبات' &&
      widget.accountType != 'سائق تكسي';

  void _continueAfterSignIn(Session session) {
    if (!mounted) return;
    final user = session.user;
    final metadata = user.userMetadata ?? {};
    final name = metadata['full_name'] as String?;
    final governorate = metadata['governorate'] as String?;
    final district = metadata['district'] as String?;

    final Widget destination;
    if (name != null && governorate != null && district != null) {
      destination = HomeScreen(
        name: name,
        accountType: metadata['account_type'] as String? ?? 'زبون',
        accountDetail:
            metadata['category'] as String? ??
            metadata['business_name'] as String?,
        location: '$governorate - $district',
      );
    } else {
      destination = LocationScreen(
        phone: user.phone ?? '',
        accountType: widget.accountType,
        category: widget.category,
        businessName: isBusiness ? businessNameController.text.trim() : null,
      );
    }
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute<void>(builder: (_) => destination),
      (route) => false,
    );
  }

  Future<void> continueWithGoogle() async {
    final businessName = businessNameController.text.trim();
    if (isBusiness && businessName.isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('اكتب اسم المحل أو المطعم')));
      return;
    }
    setState(() => isSigningIn = true);
    try {
      await PendingRegistration.save(
        accountType: widget.accountType,
        category: widget.category,
        businessName: isBusiness ? businessName : null,
      );

      await Supabase.instance.client.auth.signInWithOAuth(
        OAuthProvider.google,
        redirectTo: googleRedirectUrl(),
      );
    } on AuthException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('تعذر تسجيل الدخول بحساب Google: ${error.message}'),
        ),
      );
    } on Exception {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('تعذر بدء تسجيل Google. تحقق من الاتصال والإعدادات.'),
        ),
      );
    } finally {
      if (mounted) setState(() => isSigningIn = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('التسجيل في خدماتي')),
      body: ListView(
        padding: const EdgeInsets.all(22),
        children: [
          const SizedBox(height: 24),
          const Icon(
            Icons.person_add_alt_1_rounded,
            size: 64,
            color: AppTheme.green,
          ),
          const SizedBox(height: 18),
          Text(
            widget.category ?? widget.accountType,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          const Text(
            'اربط حساب Google لإنشاء حسابك في خدماتي',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.grey),
          ),
          const SizedBox(height: 28),
          if (isBusiness) ...[
            TextField(
              controller: businessNameController,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(
                labelText: 'اسم المحل أو المطعم',
                prefixIcon: Icon(Icons.storefront_rounded),
              ),
            ),
            const SizedBox(height: 18),
          ],
          SizedBox(
            height: 54,
            child: OutlinedButton.icon(
              onPressed: isSigningIn ? null : continueWithGoogle,
              icon: isSigningIn
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.account_circle_outlined),
              label: const Text('متابعة باستخدام Google'),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppTheme.green,
                side: const BorderSide(color: AppTheme.green),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

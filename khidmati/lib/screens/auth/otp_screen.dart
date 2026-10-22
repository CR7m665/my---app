import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/theme/app_theme.dart';
import '../home/home_screen.dart';
import 'location_screen.dart';

class OtpScreen extends StatefulWidget {
  final String phone;
  final String? accountType;
  final String? category;
  final String? businessName;

  const OtpScreen({
    super.key,
    required this.phone,
    this.accountType,
    this.category,
    this.businessName,
  });

  @override
  State<OtpScreen> createState() => _OtpScreenState();
}

class _OtpScreenState extends State<OtpScreen> {
  final codeController = TextEditingController();
  bool isVerifying = false;

  @override
  void dispose() {
    codeController.dispose();
    super.dispose();
  }

  Future<void> verify() async {
    final code = codeController.text.trim();
    if (code.length != 6) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('أدخل رمز التحقق المكوّن من 6 أرقام')),
      );
      return;
    }

    setState(() => isVerifying = true);
    try {
      final response = await Supabase.instance.client.auth.verifyOTP(
        phone: widget.phone,
        token: code,
        type: OtpType.sms,
      );
      if (!mounted) return;
      final metadata = response.user?.userMetadata ?? {};
      final fullName = metadata['full_name'] as String?;
      final governorate = metadata['governorate'] as String?;
      final district = metadata['district'] as String?;
      if (fullName != null && governorate != null && district != null) {
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(
            builder: (_) => HomeScreen(
              name: fullName,
              accountType: metadata['account_type'] as String? ?? 'زبون',
              accountDetail:
                  metadata['category'] as String? ??
                  metadata['business_name'] as String?,
              location: '$governorate - $district',
            ),
          ),
          (route) => false,
        );
        return;
      }
      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => LocationScreen(
            phone: widget.phone,
            accountType: widget.accountType,
            category: widget.category,
            businessName: widget.businessName,
          ),
        ),
      );
    } on AuthException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('رمز التحقق غير صالح: ${error.message}')),
      );
    } on Exception {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('تعذر التحقق من الرمز. تحقق من الاتصال وحاول مجدداً.'),
        ),
      );
    } finally {
      if (mounted) setState(() => isVerifying = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(title: const Text('تأكيد رقم الهاتف')),
        body: Padding(
          padding: const EdgeInsets.all(22),
          child: Column(
            children: [
              const SizedBox(height: 35),

              const Icon(Icons.sms_rounded, size: 70, color: AppTheme.green),

              const SizedBox(height: 22),

              const Text(
                'أدخل رمز التحقق',
                style: TextStyle(fontSize: 25, fontWeight: FontWeight.bold),
              ),

              const SizedBox(height: 10),

              Text(
                'تم إرسال رمز إلى ${widget.phone}',
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.grey),
              ),

              const SizedBox(height: 35),

              TextField(
                controller: codeController,
                keyboardType: TextInputType.number,
                textAlign: TextAlign.center,
                maxLength: 6,
                decoration: const InputDecoration(labelText: 'رمز التحقق'),
              ),

              const SizedBox(height: 15),

              SizedBox(
                width: double.infinity,
                height: 54,
                child: ElevatedButton(
                  onPressed: isVerifying ? null : verify,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.green,
                    foregroundColor: Colors.white,
                  ),
                  child: isVerifying
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Text('تسجيل', style: TextStyle(fontSize: 17)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

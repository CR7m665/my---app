import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../auth/provider_status_screen.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/account_types.dart';
import '../../core/utils/phone_number.dart';
import '../../core/utils/pending_registration.dart';

class ProviderRegistrationScreen extends StatefulWidget {
  final String accountType;
  final String? category;
  final String? businessName;
  final String? initialName;
  final double? latitude;
  final double? longitude;

  const ProviderRegistrationScreen({
    super.key,
    required this.accountType,
    this.category,
    this.businessName,
    this.initialName,
    this.latitude,
    this.longitude,
  });

  @override
  State<ProviderRegistrationScreen> createState() =>
      _ProviderRegistrationScreenState();
}

class _ProviderRegistrationScreenState
    extends State<ProviderRegistrationScreen> {
  final formKey = GlobalKey<FormState>();
  final nameController = TextEditingController();
  final phoneController = TextEditingController();
  final vehicleNumberController = TextEditingController();
  final nationalIdController = TextEditingController();
  bool isSaving = false;

  String? vehicleType;

  @override
  void initState() {
    super.initState();
    nameController.text = widget.initialName ?? '';
  }

  String get type => AccountTypes.normalize(widget.accountType);

  bool get needsVehicle =>
      type == AccountTypes.delivery || type == AccountTypes.taxi;

  @override
  void dispose() {
    nameController.dispose();
    phoneController.dispose();
    vehicleNumberController.dispose();
    nationalIdController.dispose();
    super.dispose();
  }

  Future<void> continueRegistration() async {
    if (isSaving || !formKey.currentState!.validate()) return;

    if (widget.latitude == null || widget.longitude == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('يرجى تحديد موقعك قبل إرسال الطلب')),
      );
      return;
    }

    setState(() => isSaving = true);

    try {
      if (type == AccountTypes.business) {
        await Supabase.instance.client.rpc(
          'submit_business_registration',
          params: {
            'p_business_name': widget.businessName,
            'p_business_category': widget.category,
            'p_full_name': nameController.text.trim(),
            'p_phone': normalizeIraqiPhoneNumber(phoneController.text.trim()),
            'p_national_id': nationalIdController.text.trim(),
            'p_latitude': widget.latitude,
            'p_longitude': widget.longitude,
          },
        );
      } else {
        await Supabase.instance.client.rpc(
          'submit_provider_registration',
          params: {
            'p_account_type': type,
            'p_profession': type == AccountTypes.worker
                ? widget.category
                : null,
            'p_business_name': widget.businessName,
            'p_full_name': nameController.text.trim(),
            'p_phone': normalizeIraqiPhoneNumber(phoneController.text.trim()),
            'p_national_id': nationalIdController.text.trim(),
            'p_vehicle_type': vehicleType,
            'p_vehicle_registration_number': type == AccountTypes.taxi
                ? vehicleNumberController.text.trim()
                : null,
            'p_latitude': widget.latitude,
            'p_longitude': widget.longitude,
          },
        );
      }

      await PendingRegistration.clear();

      if (!mounted) return;

      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const ProviderStatusScreen()),
        (route) => false,
      );
    } on PostgrestException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('تعذر حفظ الطلب: ${e.message}')));
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('حدث خطأ أثناء إرسال الطلب')),
      );
    } finally {
      if (mounted) setState(() => isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('متطلبات التسجيل في عمال خدماتي')),
      body: SafeArea(
        child: Form(
          key: formKey,
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              const Icon(
                Icons.assignment_ind_rounded,
                color: AppTheme.green,
                size: 70,
              ),
              const SizedBox(height: 15),
              Text(
                AccountTypes.displayName(type),
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 25),
              TextFormField(
                controller: nameController,
                decoration: const InputDecoration(
                  labelText: 'الاسم الثلاثي',
                  prefixIcon: Icon(Icons.person_outline),
                ),
                validator: (value) {
                  final parts = (value ?? '').trim().split(RegExp(r'\s+'));
                  if (parts.length < 3) {
                    return 'يرجى كتابة الاسم الثلاثي';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 15),
              TextFormField(
                controller: phoneController,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(
                  labelText: 'رقم الهاتف',
                  prefixIcon: Icon(Icons.phone_outlined),
                ),
                validator: (value) {
                  if (normalizeIraqiPhoneNumber(value ?? '') == null) {
                    return 'أدخل رقم هاتف عراقي صحيح';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 15),
              TextFormField(
                controller: nationalIdController,
                keyboardType: TextInputType.number,
                obscureText: true,
                decoration: const InputDecoration(
                  labelText: 'رقم البطاقة الوطنية (إلزامي)',
                  prefixIcon: Icon(Icons.badge_outlined),
                ),
                validator: (value) {
                  final id = (value ?? '').trim();
                  if (!RegExp(r'^\d{8,20}$').hasMatch(id)) {
                    return 'أدخل رقم البطاقة الوطنية بصورة صحيحة';
                  }
                  return null;
                },
              ),
              if (widget.category != null) ...[
                const SizedBox(height: 15),
                ListTile(
                  title: const Text('الاختصاص'),
                  subtitle: Text(widget.category!),
                  leading: const Icon(Icons.work_outline),
                ),
              ],
              if (widget.businessName != null) ...[
                const SizedBox(height: 15),
                ListTile(
                  title: const Text('اسم المحل'),
                  subtitle: Text(widget.businessName!),
                  leading: const Icon(Icons.store_outlined),
                ),
              ],
              if (needsVehicle) ...[
                const SizedBox(height: 15),
                DropdownButtonFormField<String>(
                  decoration: const InputDecoration(
                    labelText: 'نوع المركبة',
                    prefixIcon: Icon(Icons.directions_car_outlined),
                  ),
                  items: [
                    const DropdownMenuItem(value: 'car', child: Text('سيارة')),
                    const DropdownMenuItem(
                      value: 'tuktuk',
                      child: Text('تكتك'),
                    ),
                    if (type == AccountTypes.delivery)
                      const DropdownMenuItem(
                        value: 'motorcycle',
                        child: Text('دراجة نارية'),
                      ),
                  ],
                  onChanged: (value) => vehicleType = value,
                  validator: (value) =>
                      value == null ? 'اختر نوع المركبة' : null,
                ),
              ],
              if (type == AccountTypes.taxi) ...[
                const SizedBox(height: 15),
                TextFormField(
                  controller: vehicleNumberController,
                  decoration: const InputDecoration(
                    labelText: 'رقم السنوية',
                    prefixIcon: Icon(Icons.badge_outlined),
                  ),
                  validator: (value) {
                    if ((value ?? '').trim().isEmpty) {
                      return 'يرجى إدخال رقم السنوية';
                    }
                    return null;
                  },
                ),
              ],
              const SizedBox(height: 30),
              FilledButton(
                onPressed: isSaving ? null : continueRegistration,
                style: FilledButton.styleFrom(
                  backgroundColor: AppTheme.green,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                ),
                child: isSaving
                    ? const CircularProgressIndicator(color: Colors.white)
                    : const Text('إرسال طلب التسجيل'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/account_types.dart';
import '../../core/utils/phone_number.dart';

class ProviderRegistrationScreen extends StatefulWidget {
  final String accountType;
  final String? category;
  final String? businessName;

  const ProviderRegistrationScreen({
    super.key,
    required this.accountType,
    this.category,
    this.businessName,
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

  String? vehicleType;

  String get type => AccountTypes.normalize(widget.accountType);

  bool get needsVehicle =>
      type == AccountTypes.delivery || type == AccountTypes.taxi;

  @override
  void dispose() {
    nameController.dispose();
    phoneController.dispose();
    vehicleNumberController.dispose();
    super.dispose();
  }

  void continueRegistration() {
    if (!formKey.currentState!.validate()) return;

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('تم التحقق من المعلومات. ربط الحفظ قيد التطوير.'),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('متطلبات التسجيل في عمال خدماتي'),
      ),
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
                  items: const [
                    DropdownMenuItem(
                      value: 'car',
                      child: Text('سيارة'),
                    ),
                    DropdownMenuItem(
                      value: 'tuktuk',
                      child: Text('تكتك'),
                    ),
                    DropdownMenuItem(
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
                onPressed: continueRegistration,
                style: FilledButton.styleFrom(
                  backgroundColor: AppTheme.green,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                ),
                child: const Text('متابعة التسجيل'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

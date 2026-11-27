import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/account_types.dart';
import '../providers/provider_registration_screen.dart';
import '../home/home_screen.dart';

class ProfileSetupScreen extends StatefulWidget {
  final String phone;
  final String governorate;
  final String district;
  final String? accountType;
  final String? category;
  final String? businessName;
  final double? latitude;
  final double? longitude;

  const ProfileSetupScreen({
    super.key,
    required this.phone,
    required this.governorate,
    required this.district,
    this.accountType,
    this.category,
    this.businessName,
    this.latitude,
    this.longitude,
  });

  @override
  State<ProfileSetupScreen> createState() => _ProfileSetupScreenState();
}

class _ProfileSetupScreenState extends State<ProfileSetupScreen> {
  final nameController = TextEditingController();
  final imagePicker = ImagePicker();

  File? profileImage;
  bool isSaving = false;

  @override
  void initState() {
    super.initState();
    final metadata =
        Supabase.instance.client.auth.currentUser?.userMetadata ?? {};

    nameController.text =
        (metadata['full_name'] as String?) ??
        (metadata['name'] as String?) ??
        '';
  }

  @override
  void dispose() {
    nameController.dispose();
    super.dispose();
  }

  String get databaseAccountType {
    final type = widget.accountType ?? '';

    if (type.contains('عامل خدمات')) return 'worker';
    if (type.contains('توصيل')) return 'delivery';
    if (type.contains('تكسي') || type.contains('تاكسي')) return 'taxi';

    const businessTypes = [
      'مطعم',
      'سوق',
      'متجر',
      'صيدلية',
      'عيادة',
      'تجميل',
      'محل',
      'تاجر',
    ];

    if (businessTypes.any((item) => type.contains(item))) {
      return 'business';
    }

    if (type == 'worker' ||
        type == 'business' ||
        type == 'delivery' ||
        type == 'taxi') {
      return type;
    }

    return 'customer';
  }

  String? get workerProfession {
    const professions = <String, String>{
      'كهربائي': 'electrician',
      'عامل أنابيب مياه': 'plumber',
      'مصلح أجهزة التبريد والسبالت': 'ac',
      'صباغ وديكورات منزلية': 'painter',
      'حداد أو لحيم حديد': 'welder',
      'تنظيف وحمل ونقل الأنقاض المنزلية': 'cleaning',
      'نقل أثاث وأجهزة منزلية': 'moving',
      'عامل بناء عام': 'construction',
      'تنظيم إشارة الأقمار الصناعية': 'satellite',
      'تنصيب إنترنت منزلي': 'internet',
    };

    return professions[widget.category];
  }

  Future<void> chooseProfileImage() async {
    try {
      final image = await imagePicker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 80,
        maxWidth: 1200,
      );

      if (image != null && mounted) {
        setState(() => profileImage = File(image.path));
      }
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('تعذر اختيار الصورة')));
    }
  }

  Future<void> finish() async {
    if (isSaving) return;

    final name = nameController.text.trim();
    if (name.isEmpty) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('يرجى كتابة الاسم')));
      return;
    }

    final supabase = Supabase.instance.client;
    final user = supabase.auth.currentUser;

    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('سجّل الدخول بحساب Google أولاً')),
      );
      return;
    }

    final type = databaseAccountType;
    final profession = workerProfession;

    if (type == 'worker' && profession == null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('يرجى اختيار مهنة صحيحة')));
      return;
    }

    setState(() => isSaving = true);

    try {
      final profile = <String, dynamic>{
        'id': user.id,
        'phone': widget.phone.isEmpty ? null : widget.phone,
        'full_name': name,
        'account_type': type,
        'governorate': widget.governorate,
        'district': widget.district,
        'latitude': widget.latitude,
        'longitude': widget.longitude,
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      };

      final savedProfile = await supabase
          .from('profiles')
          .upsert(profile)
          .select('id, full_name, account_type, governorate, district')
          .single();

      if (savedProfile['id'] != user.id ||
          savedProfile['full_name'] != name ||
          savedProfile['account_type'] != type) {
        throw StateError(
          'لم يتم تأكيد حفظ بيانات الحساب. يرجى المحاولة مرة أخرى.',
        );
      }

      debugPrint('KHIDMATI_PROFILE_SAVED: $savedProfile');

      if (type == 'worker' && profession != null) {
        await supabase.from('worker_profiles').upsert({
          'user_id': user.id,
          'profession': profession,
          'is_open': false,
          'is_verified': false,
          'latitude': widget.latitude,
          'longitude': widget.longitude,
          'updated_at': DateTime.now().toUtc().toIso8601String(),
        }, onConflict: 'user_id');
      }

      await supabase.auth.updateUser(
        UserAttributes(
          data: {
            'full_name': name,
            'account_type': type,
            if (widget.category != null) 'category': widget.category,
            if (widget.businessName != null)
              'business_name': widget.businessName,
          },
        ),
      );

      if (!mounted) return;

      if (AccountTypes.isProvider(type)) {
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(
            builder: (_) => ProviderRegistrationScreen(
              accountType: type,
              category: widget.category,
              businessName: widget.businessName,
              initialName: name,
              latitude: widget.latitude,
              longitude: widget.longitude,
            ),
          ),
          (route) => false,
        );
        return;
      }

      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(
          builder: (_) => HomeScreen(
            name: name,
            accountType: widget.accountType ?? 'مستخدم',
            location: '${widget.governorate} - ${widget.district}',
            accountDetail: widget.businessName ?? widget.category,
          ),
        ),
        (route) => false,
      );
    } on PostgrestException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('خطأ قاعدة البيانات: ${e.message}')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('حدث خطأ أثناء الحفظ: $e')));
    } finally {
      if (mounted) setState(() => isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final green = AppTheme.green;

    return Scaffold(
      appBar: AppBar(
        title: const Text('إكمال الملف الشخصي'),
        centerTitle: true,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 12),
              Center(
                child: GestureDetector(
                  onTap: chooseProfileImage,
                  child: CircleAvatar(
                    radius: 54,
                    backgroundColor: green.withValues(alpha: 0.12),
                    backgroundImage: profileImage != null
                        ? FileImage(profileImage!)
                        : null,
                    child: profileImage == null
                        ? Icon(
                            Icons.add_a_photo_outlined,
                            size: 36,
                            color: green,
                          )
                        : null,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              TextButton(
                onPressed: chooseProfileImage,
                child: const Text('اختيار صورة شخصية (اختياري)'),
              ),
              const SizedBox(height: 24),
              TextField(
                controller: nameController,
                textInputAction: TextInputAction.done,
                decoration: const InputDecoration(
                  labelText: 'الاسم الكامل',
                  prefixIcon: Icon(Icons.person_outline),
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 16),
              _infoRow(
                Icons.location_on_outlined,
                'المحافظة',
                widget.governorate,
              ),
              const SizedBox(height: 12),
              _infoRow(Icons.place_outlined, 'المنطقة', widget.district),
              if (widget.category != null) ...[
                const SizedBox(height: 12),
                _infoRow(Icons.work_outline, 'الاختصاص', widget.category!),
              ],
              if (widget.businessName != null) ...[
                const SizedBox(height: 12),
                _infoRow(
                  Icons.store_outlined,
                  'اسم المحل',
                  widget.businessName!,
                ),
              ],
              const SizedBox(height: 28),
              FilledButton(
                onPressed: isSaving ? null : finish,
                style: FilledButton.styleFrom(
                  backgroundColor: green,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                ),
                child: isSaving
                    ? const SizedBox(
                        height: 22,
                        width: 22,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Text('حفظ ومتابعة', style: TextStyle(fontSize: 17)),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _infoRow(IconData icon, String title, String value) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        border: Border.all(color: Colors.grey.shade300),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Icon(icon, color: AppTheme.green),
          const SizedBox(width: 12),
          Text('$title: '),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }
}

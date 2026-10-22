import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import 'registration_google_screen.dart';

class RegistrationTypeScreen extends StatefulWidget {
  const RegistrationTypeScreen({super.key});

  @override
  State<RegistrationTypeScreen> createState() => _RegistrationTypeScreenState();
}

class _RegistrationTypeScreenState extends State<RegistrationTypeScreen> {
  static const workerProfessions = [
    'كهربائي',
    'عامل أنابيب مياه',
    'مصلح أجهزة التبريد والسبالت',
    'صباغ وديكورات منزلية',
    'حداد أو لحيم حديد',
    'تنظيف وحمل ونقل الأنقاض المنزلية',
    'نقل أثاث وأجهزة منزلية',
    'عامل بناء عام',
    'تنظيم إشارة الأقمار الصناعية',
    'تنصيب إنترنت منزلي',
  ];

  static const businessTypes = [
    'مطعم',
    'أسواق',
    'بقالة',
    'محل أجهزة منزلية',
    'محل إنشائية وكهربائيات',
    'محل لحوم',
    'محل احتياجات منزلية عامة',
  ];

  String? selectedProfession;
  String? selectedBusinessType;

  void openRegistration({required String accountType, String? category}) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => RegistrationGoogleScreen(
          accountType: accountType,
          category: category,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(title: const Text('التسجيل في خدماتي')),
        body: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            const Text(
              'اختر نوع الحساب الذي تريد إنشاءه',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            _RegistrationCard(
              icon: Icons.handyman_rounded,
              title: 'عامل خدمات منزلية',
              subtitle: 'اختر المهنة التي تقدمها',
              child: DropdownButtonFormField<String>(
                initialValue: selectedProfession,
                decoration: const InputDecoration(labelText: 'المهنة'),
                items: workerProfessions
                    .map(
                      (item) =>
                          DropdownMenuItem(value: item, child: Text(item)),
                    )
                    .toList(),
                onChanged: (value) => setState(() {
                  selectedProfession = value;
                }),
              ),
              onContinue: () {
                if (selectedProfession == null) {
                  _showSelectionMessage('اختر المهنة أولاً');
                  return;
                }
                openRegistration(
                  accountType: 'عامل خدمات منزلية',
                  category: selectedProfession,
                );
              },
            ),
            _RegistrationCard(
              icon: Icons.store_rounded,
              title: 'مطعم أو محل',
              subtitle: 'اختر نوع النشاط واكتب اسم محلك لاحقاً',
              child: DropdownButtonFormField<String>(
                initialValue: selectedBusinessType,
                decoration: const InputDecoration(labelText: 'نوع النشاط'),
                items: businessTypes
                    .map(
                      (item) =>
                          DropdownMenuItem(value: item, child: Text(item)),
                    )
                    .toList(),
                onChanged: (value) => setState(() {
                  selectedBusinessType = value;
                }),
              ),
              onContinue: () {
                if (selectedBusinessType == null) {
                  _showSelectionMessage('اختر نوع النشاط أولاً');
                  return;
                }
                openRegistration(accountType: selectedBusinessType!);
              },
            ),
            _RegistrationCard(
              icon: Icons.delivery_dining_rounded,
              title: 'عامل توصيل طلبات حر',
              subtitle: 'استقبل طلبات التوصيل القريبة منك',
              onContinue: () =>
                  openRegistration(accountType: 'عامل توصيل طلبات'),
            ),
            _RegistrationCard(
              icon: Icons.local_taxi_rounded,
              title: 'سائق تكسي أو تكتك',
              subtitle: 'حدد عدد الركاب واستقبل طلبات النقل',
              onContinue: () => openRegistration(accountType: 'سائق تكسي'),
            ),
          ],
        ),
      ),
    );
  }

  void _showSelectionMessage(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }
}

class _RegistrationCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final Widget? child;
  final VoidCallback onContinue;

  const _RegistrationCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onContinue,
    this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 14),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                CircleAvatar(
                  backgroundColor: AppTheme.green.withValues(alpha: 0.12),
                  child: Icon(icon, color: AppTheme.green),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        subtitle,
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            if (child != null) ...[const SizedBox(height: 14), child!],
            const SizedBox(height: 12),
            FilledButton(
              onPressed: onContinue,
              child: const Text('متابعة التسجيل'),
            ),
          ],
        ),
      ),
    );
  }
}

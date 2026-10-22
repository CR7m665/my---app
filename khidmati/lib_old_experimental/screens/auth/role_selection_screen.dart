import 'package:flutter/material.dart';

class RoleSelectionScreen extends StatelessWidget {
  const RoleSelectionScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                const SizedBox(height: 35),

                const Icon(
                  Icons.home_repair_service_rounded,
                  size: 75,
                  color: Color(0xFF0A8F55),
                ),

                const SizedBox(height: 18),

                const Text(
                  'خدماتي',
                  style: TextStyle(
                    fontSize: 34,
                    fontWeight: FontWeight.bold,
                  ),
                ),

                const SizedBox(height: 8),

                const Text(
                  'كل الخدمات اللي تحتاجها بمكان واحد',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 16,
                    color: Colors.grey,
                  ),
                ),

                const SizedBox(height: 35),

                Expanded(
                  child: ListView(
                    children: [
                      _RoleCard(
                        icon: Icons.person_rounded,
                        title: 'مستخدم',
                        subtitle: 'أريد طلب خدمة أو شراء منتج',
                        color: Colors.blue,
                        onTap: () {},
                      ),

                      _RoleCard(
                        icon: Icons.handyman_rounded,
                        title: 'عامل خدمات',
                        subtitle: 'أريد تقديم خدماتي للزبائن',
                        color: Colors.orange,
                        onTap: () {},
                      ),

                      _RoleCard(
                        icon: Icons.store_rounded,
                        title: 'مطعم أو سوق',
                        subtitle: 'أريد عرض منتجاتي وطلباتي',
                        color: Colors.red,
                        onTap: () {},
                      ),

                      _RoleCard(
                        icon: Icons.delivery_dining_rounded,
                        title: 'عامل طلبات',
                        subtitle: 'أريد العمل في توصيل الطلبات',
                        color: Colors.purple,
                        onTap: () {},
                      ),

                      _RoleCard(
                        icon: Icons.local_hospital_rounded,
                        title: 'عيادة / صيدلية / كوزمتك',
                        subtitle: 'أريد تسجيل نشاطي الصحي أو التجاري',
                        color: Colors.teal,
                        onTap: () {},
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _RoleCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final Color color;
  final VoidCallback onTap;

  const _RoleCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 14),
      elevation: 1,
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              CircleAvatar(
                radius: 28,
                backgroundColor: color.withValues(alpha: 0.12),
                child: Icon(
                  icon,
                  color: color,
                  size: 30,
                ),
              ),

              const SizedBox(width: 15),

              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        color: Colors.grey,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),

              const Icon(Icons.arrow_back_ios_new_rounded),
            ],
          ),
        ),
      ),
    );
  }
}

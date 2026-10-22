import 'package:flutter/material.dart';

void main() {
  runApp(const SuperApp());
}

class SuperApp extends StatelessWidget {
  const SuperApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'تطبيق خدمتي الشامل',
      theme: ThemeData(
        primarySwatch: Colors.teal,
      ),
      home: const RoleSelectionScreen(),
    );
  }
}

class RoleSelectionScreen extends StatelessWidget {
  const RoleSelectionScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 40),
              const Icon(
                Icons.grid_view_rounded,
                size: 80,
                color: Colors.teal,
              ),
              const SizedBox(height: 20),
              const Text(
                'أهلاً بك في تطبيق خدمتي',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.bold,
                  color: Colors.black87,
                ),
              ),
              const SizedBox(height: 10),
              const Text(
                'اختر نوع الحساب للمتابعة',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 16,
                  color: Colors.grey,
                ),
              ),
              const SizedBox(height: 40),
              Expanded(
                child: ListView(
                  children: [
                    _buildRoleCard(
                      context,
                      title: 'زبون / مستخدم',
                      subtitle: 'طلب طعام، تسوق، تكسي، وخدمات منزلية',
                      icon: Icons.person_outline,
                      color: Colors.teal,
                    ),
                    _buildRoleCard(
                      context,
                      title: 'سائق توصيل / تكسي',
                      subtitle: 'توصيل الطلبات ونقل الركاب',
                      icon: Icons.directions_car_outlined,
                      color: Colors.orange,
                    ),
                    _buildRoleCard(
                      context,
                      title: 'صاحب مطعم / متجر',
                      subtitle: 'إدارة المنتجات والطلبات الواردة',
                      icon: Icons.storefront_outlined,
                      color: Colors.blue,
                    ),
                    _buildRoleCard(
                      context,
                      title: 'مقدم خدمات منزلية',
                      subtitle: 'صيانة، تنظيف، وخدمات منزلية متفرقة',
                      icon: Icons.home_repair_service_outlined,
                      color: Colors.purple,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildRoleCard(
    BuildContext context, {
    required String title,
    required String subtitle,
    required IconData icon,
    required Color color,
  }) {
    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        leading: CircleAvatar(
          backgroundColor: color.withOpacity(0.1),
          radius: 25,
          child: Icon(icon, color: color, size: 28),
        ),
        title: Text(
          title,
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
        ),
        subtitle: Text(
          subtitle,
          style: const TextStyle(fontSize: 13, color: Colors.grey),
        ),
        trailing: const Icon(Icons.arrow_forward_ios, size: 18, color: Colors.grey),
        onTap: () {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('تم اختيار: $title')),
          );
        },
      ),
    );
  }
}
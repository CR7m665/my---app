import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/theme/app_theme.dart';

class HomeScreen extends StatefulWidget {
  final String name;
  final String accountType;
  final String? accountDetail;
  final String location;

  const HomeScreen({
    super.key,
    required this.name,
    required this.accountType,
    required this.location,
    this.accountDetail,
  });

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int selectedTab = 0;

  static const services = [
    _Service(Icons.handyman_rounded, 'طلب عامل خدمات منزلية'),
    _Service(Icons.shopping_cart_rounded, 'تسوق'),
    _Service(Icons.restaurant_rounded, 'طلب طعام'),
    _Service(Icons.local_taxi_rounded, 'طلب تكسي'),
    _Service(Icons.delivery_dining_rounded, 'طلب دلفري حر'),
  ];

  void openService(_Service service) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) =>
            ServicePage(serviceTitle: service.title, location: widget.location),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      _homeContent(),
      const SimplePage(
        title: 'السلة',
        message: 'ما عندك عناصر بالسلة حالياً.',
        icon: Icons.shopping_basket_outlined,
      ),
      AccountPage(
        name: widget.name,
        accountType: widget.accountType,
        location: widget.location,
      ),
    ];

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        body: SafeArea(child: pages[selectedTab]),
        bottomNavigationBar: NavigationBar(
          selectedIndex: selectedTab,
          onDestinationSelected: (index) {
            setState(() => selectedTab = index);
          },
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.home_outlined),
              selectedIcon: Icon(Icons.home_rounded),
              label: 'الرئيسية',
            ),
            NavigationDestination(
              icon: Icon(Icons.shopping_basket_outlined),
              selectedIcon: Icon(Icons.shopping_basket_rounded),
              label: 'السلة',
            ),
            NavigationDestination(
              icon: Icon(Icons.person_outline),
              selectedIcon: Icon(Icons.person_rounded),
              label: 'الحساب',
            ),
          ],
        ),
      ),
    );
  }

  Widget _homeContent() {
    return Column(
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          color: AppTheme.green,
          child: Row(
            children: [
              const CircleAvatar(
                backgroundColor: Colors.white,
                child: Icon(Icons.person, color: AppTheme.green),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'أهلاً ${widget.name}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      widget.accountDetail == null
                          ? widget.accountType
                          : '${widget.accountType} • ${widget.accountDetail}',
                      style: const TextStyle(color: Colors.white70),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.location_on, color: Colors.white),
              const SizedBox(width: 4),
              Flexible(
                child: Text(
                  widget.location,
                  style: const TextStyle(color: Colors.white),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ),
        const Padding(
          padding: EdgeInsets.fromLTRB(16, 20, 16, 8),
          child: Align(
            alignment: Alignment.centerRight,
            child: Text(
              'شنو تحتاج اليوم؟',
              style: TextStyle(fontSize: 21, fontWeight: FontWeight.bold),
            ),
          ),
        ),
        Expanded(
          child: ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: services.length,
            separatorBuilder: (_, __) => const SizedBox(height: 8),
            itemBuilder: (context, index) {
              final service = services[index];
              return Card(
                clipBehavior: Clip.antiAlias,
                child: ListTile(
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                  leading: Icon(service.icon, size: 30, color: AppTheme.green),
                  title: Text(
                    service.title,
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  subtitle: const Text('اضغط لفتح الخدمة'),
                  trailing: const Icon(Icons.chevron_left),
                  onTap: () => openService(service),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _Service {
  final IconData icon;
  final String title;

  const _Service(this.icon, this.title);
}

class ServicePage extends StatefulWidget {
  final String serviceTitle;
  final String location;

  const ServicePage({
    super.key,
    required this.serviceTitle,
    required this.location,
  });

  @override
  State<ServicePage> createState() => _ServicePageState();
}

class _ServicePageState extends State<ServicePage> {
  final detailsController = TextEditingController();

  @override
  void dispose() {
    detailsController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.serviceTitle)),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const Icon(
            Icons.assignment_outlined,
            size: 64,
            color: AppTheme.green,
          ),
          const SizedBox(height: 16),
          Text(
            widget.serviceTitle,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 24),
          ListTile(
            leading: const Icon(Icons.location_on, color: AppTheme.green),
            title: const Text('موقعك'),
            subtitle: Text(widget.location),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: detailsController,
            maxLines: 4,
            decoration: const InputDecoration(
              labelText: 'تفاصيل احتياجك',
              hintText: 'اكتب التفاصيل هنا...',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 20),
          FilledButton.icon(
            onPressed: () {
              if (detailsController.text.trim().isEmpty) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('اكتب تفاصيل الطلب أولاً')),
                );
                return;
              }

              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text(
                    'النموذج جاهز. إرسال الطلب الفعلي يحتاج ربط قاعدة البيانات.',
                  ),
                ),
              );
            },
            icon: const Icon(Icons.send),
            label: const Text('متابعة الطلب'),
          ),
        ],
      ),
    );
  }
}

class SimplePage extends StatelessWidget {
  final String title;
  final String message;
  final IconData icon;

  const SimplePage({
    super.key,
    required this.title,
    required this.message,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 70, color: AppTheme.green),
            const SizedBox(height: 16),
            Text(
              title,
              style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(message, textAlign: TextAlign.center),
          ],
        ),
      ),
    );
  }
}

class AccountPage extends StatelessWidget {
  final String name;
  final String accountType;
  final String location;

  const AccountPage({
    super.key,
    required this.name,
    required this.accountType,
    required this.location,
  });

  Future<void> _signOut(BuildContext context) async {
    try {
      await Supabase.instance.client.auth.signOut();
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('تعذر تسجيل الخروج. حاول مرة ثانية.')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        const SizedBox(height: 24),
        const CircleAvatar(
          radius: 42,
          backgroundColor: Color(0xFFE4F3E9),
          child: Icon(Icons.person, size: 46, color: AppTheme.green),
        ),
        const SizedBox(height: 16),
        Text(
          name,
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 6),
        Text(accountType, textAlign: TextAlign.center),
        const Divider(height: 32),
        ListTile(
          leading: const Icon(Icons.location_on_outlined),
          title: const Text('الموقع'),
          subtitle: Text(location),
        ),
        ListTile(
          leading: const Icon(Icons.logout, color: Colors.red),
          title: const Text('تسجيل الخروج'),
          onTap: () => _signOut(context),
        ),
      ],
    );
  }
}

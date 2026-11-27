import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/theme/app_theme.dart';
import 'business_list_screen.dart';
import 'cart_screen.dart';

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
    _Service(Icons.restaurant_rounded, 'طلب طعام'),
    _Service(Icons.shopping_bag_rounded, 'تسوق'),
    _Service(Icons.handyman_rounded, 'عمال خدماتي'),
    _Service(Icons.local_taxi_rounded, 'تكسي'),
    _Service(Icons.delivery_dining_rounded, 'دلفري حر'),
    _Service(Icons.local_hospital_rounded, 'العيادات الصحية'),
  ];

  void openService(_Service service) {
    if (service.title == 'طلب طعام' || service.title == 'تسوق') {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) =>
              BusinessListScreen(restaurants: service.title == 'طلب طعام'),
        ),
      );
      return;
    }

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
      const CartScreen(),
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
    return SingleChildScrollView(
      child: Column(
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
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            padding: const EdgeInsets.all(16),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 3,
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
              childAspectRatio: 0.95,
            ),
            itemCount: services.length,
            itemBuilder: (context, index) {
              final service = services[index];

              return InkWell(
                onTap: () => openService(service),
                borderRadius: BorderRadius.circular(18),
                child: Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: AppTheme.green.withValues(alpha: 0.25),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.06),
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  padding: const EdgeInsets.all(8),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(service.icon, color: AppTheme.green, size: 36),
                      const SizedBox(height: 10),
                      Text(
                        service.title,
                        textAlign: TextAlign.center,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ],
      ),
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

import 'package:flutter/material.dart';

void main() {
  runApp(const KhadamatiApp());
}

// -----------------------------------------------------------------------------
// ENUMS & MODELS
// -----------------------------------------------------------------------------

enum UserRole {
  customer,      // زبون
  homeWorker,    // عامل خدمات منزلية
  shopOwner,     // صاحب محل / مطعم
  freelanceDriver,// عامل توصيل حر
  taxiDriver,    // سائق تكسي / توكتوك
}

class UserProfile {
  String name;
  String phone;
  UserRole role;
  String? subCategory; // نوع المهنة أو نوع المحل
  String governorate; // المحافظة
  String district;    // القضاء / الناحية
  bool isOpen;        // حالة التفاعل: مفتوح / مغلق
  int? taxiCapacity;  // عدد الركاب للتكسي

  UserProfile({
    required this.name,
    required this.phone,
    required this.role,
    this.subCategory,
    this.governorate = 'البصرة',
    this.district = 'أم قصر',
    this.isOpen = true,
    this.taxiCapacity,
  });
}

class Product {
  final String id;
  final String name;
  final double price;
  final String imageUrl;

  Product({required this.id, required this.name, required this.price, required this.imageUrl});
}

class ServiceOrder {
  final String id;
  final String customerName;
  final String customerPhone;
  final String location;
  final String serviceType;
  final String details;
  final double totalPrice;
  String status; // 'معلق', 'مقبول', 'مرفوض'

  ServiceOrder({
    required this.id,
    required this.customerName,
    required this.customerPhone,
    required this.location,
    required this.serviceType,
    required this.details,
    this.totalPrice = 0.0,
    this.status = 'معلق',
  });
}

// -----------------------------------------------------------------------------
// MAIN APP & THEME
// -----------------------------------------------------------------------------

class KhadamatiApp extends StatefulWidget {
  const KhadamatiApp({super.key});

  static _KhadamatiAppState of(BuildContext context) =>
      context.findAncestorStateOfType<_KhadamatiAppState>()!;

  @override
  State<KhadamatiApp> createState() => _KhadamatiAppState();
}

class _KhadamatiAppState extends State<KhadamatiApp> {
  ThemeMode _themeMode = ThemeMode.light;

  void toggleTheme(bool isDark) {
    setState(() {
      _themeMode = isDark ? ThemeMode.dark : ThemeMode.light;
    });
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'خدماتي',
      debugShowCheckedModeBanner: false,
      themeMode: _themeMode,
      theme: ThemeData(
        primarySwatch: Colors.green,
        primaryColor: const Color(0xFF2E7D32),
        brightness: Brightness.light,
        scaffoldBackgroundColor: const Color(0xFFF5F5F5),
        appBarTheme: const AppBarTheme(
          backgroundColor: Color(0xFF2E7D32),
          foregroundColor: Colors.white,
        ),
      ),
      darkTheme: ThemeData(
        brightness: Brightness.dark,
        primarySwatch: Colors.green,
        primaryColor: const Color(0xFF1B5E20),
        scaffoldBackgroundColor: const Color(0xFF121212),
      ),
      home: const AuthScreen(),
    );
  }
}

// -----------------------------------------------------------------------------
// 1. AUTHENTICATION & REGISTRATION FLOW
// -----------------------------------------------------------------------------

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  int _step = 1; // 1: Phone, 2: OTP, 3: Role/Details, 4: Location & Name
  final _phoneController = TextEditingController();
  final _otpController = TextEditingController();
  final _nameController = TextEditingController();
  final _shopNameController = TextEditingController();

  UserRole _selectedRole = UserRole.customer;
  String? _selectedSubCategory;
  String _selectedGovernorate = 'البصرة';
  String _selectedDistrict = 'أم قصر';

  final List<String> _homeProfessions = [
    'عامل كهربائي',
    'عامل أنابيب مياه (سباك)',
    'مصلح سبالت وتبريد',
    'صباغ + ديكورات منزلية',
    'حداد أو لحيم حديد',
    'تنظيف + حمل ونقل أنقاض',
    'نقل أثاث منزلي وأجهزة',
    'عامل بناء عام',
    'تنظيم إشارة الستلايت',
    'تنصيب إنترنيت منزلي',
  ];

  final List<String> _shopCategories = [
    'مطعم',
    'أسواق',
    'بقالة',
    'محل أجهزة منزلية',
    'محل إنشائية وكهربائيات',
    'محل لحوم',
    'محل احتياجات منزلية عامة',
  ];

  void _nextStep() {
    setState(() {
      _step++;
    });
  }

  void _completeRegistration() {
    final user = UserProfile(
      name: _nameController.text.isEmpty ? 'مستخدم خدماتي' : _nameController.text,
      phone: _phoneController.text,
      role: _selectedRole,
      subCategory: _selectedRole == UserRole.homeWorker
          ? _selectedSubCategory
          : (_selectedRole == UserRole.shopOwner ? _shopNameController.text : null),
      governorate: _selectedGovernorate,
      district: _selectedDistrict,
    );

    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (context) => MainNavigationScreen(currentUser: user)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // الشعار (حقيبة بيضاء داخل دائر خضراء)
                Container(
                  width: 100,
                  height: 100,
                  decoration: const BoxDecoration(
                    color: Color(0xFF2E7D32),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.shopping_bag, size: 50, color: Colors.white),
                ),
                const SizedBox(height: 16),
                const Text(
                  'خدماتي',
                  style: TextStyle(fontSize: 32, fontWeight: FontWeight.bold, color: Color(0xFF2E7D32)),
                ),
                const SizedBox(height: 32),

                if (_step == 1) ...[
                  const Text('تسجيل الدخول', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Colors.green)),
                  const SizedBox(height: 8),
                  const Text('أدخل رقم هاتفك لتلقي كود التحقق'),
                  const SizedBox(height: 16),
                  TextField(
                    controller: _phoneController,
                    keyboardType: TextInputType.phone,
                    decoration: const InputDecoration(
                      labelText: 'رقم الهاتف',
                      prefixIcon: Icon(Icons.phone),
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.green,
                      minimumSize: const Size.fromHeight(50),
                    ),
                    onPressed: _nextStep,
                    child: const Text('إرسال كود SMS', style: TextStyle(color: Colors.white, fontSize: 18)),
                  ),
                ] else if (_step == 2) ...[
                  const Text('أدخل كود التحقق', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 16),
                  TextField(
                    controller: _otpController,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'رمز التحقق (SMS)',
                      prefixIcon: Icon(Icons.lock_clock),
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(backgroundColor: Colors.green, minimumSize: const Size.fromHeight(50)),
                    onPressed: _nextStep,
                    child: const Text('تأكيد التسجيل', style: TextStyle(color: Colors.white, fontSize: 18)),
                  ),
                ] else if (_step == 3) ...[
                  const Text('اختر نوع الحساب', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 16),
                  ListTile(
                    title: const Text('تسجيل كـ زبون عادي'),
                    leading: Radio<UserRole>(
                      value: UserRole.customer,
                      groupValue: _selectedRole,
                      onChanged: (val) => setState(() => _selectedRole = val!),
                    ),
                  ),
                  const Divider(),
                  const Text('أو التسجيل كـ عميل في تطبيق خدماتي:', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.green)),
                  ListTile(
                    title: const Text('عامل خدمات منزلية'),
                    leading: Radio<UserRole>(
                      value: UserRole.homeWorker,
                      groupValue: _selectedRole,
                      onChanged: (val) => setState(() => _selectedRole = val!),
                    ),
                  ),
                  if (_selectedRole == UserRole.homeWorker) ...[
                    DropdownButtonFormField<String>(
                      value: _selectedSubCategory,
                      hint: const Text('اختر المهن المنزلية'),
                      items: _homeProfessions.map((p) => DropdownMenuItem(value: p, child: Text(p))).toList(),
                      onChanged: (val) => setState(() => _selectedSubCategory = val),
                      decoration: const InputDecoration(border: OutlineInputBorder()),
                    ),
                    const SizedBox(height: 10),
                  ],
                  ListTile(
                    title: const Text('مطعم / أسواق / محل تجاري'),
                    leading: Radio<UserRole>(
                      value: UserRole.shopOwner,
                      groupValue: _selectedRole,
                      onChanged: (val) => setState(() => _selectedRole = val!),
                    ),
                  ),
                  if (_selectedRole == UserRole.shopOwner) ...[
                    TextField(
                      controller: _shopNameController,
                      decoration: const InputDecoration(labelText: 'اسم المحل / المطعم', border: OutlineInputBorder()),
                    ),
                    const SizedBox(height: 10),
                  ],
                  ListTile(
                    title: const Text('عامل طلبات حر (دلفري)'),
                    leading: Radio<UserRole>(
                      value: UserRole.freelanceDriver,
                      groupValue: _selectedRole,
                      onChanged: (val) => setState(() => _selectedRole = val!),
                    ),
                  ),
                  ListTile(
                    title: const Text('سائق تكسي / توكتوك'),
                    leading: Radio<UserRole>(
                      value: UserRole.taxiDriver,
                      groupValue: _selectedRole,
                      onChanged: (val) => setState(() => _selectedRole = val!),
                    ),
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(backgroundColor: Colors.green, minimumSize: const Size.fromHeight(50)),
                    onPressed: _nextStep,
                    child: const Text('المتابعة لتحديد الموقع', style: TextStyle(color: Colors.white, fontSize: 18)),
                  ),
                ] else if (_step == 4) ...[
                  const Text('إكمال البيانات الشخصية والموقع', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 16),
                  TextField(
                    controller: _nameController,
                    decoration: const InputDecoration(labelText: 'الاسم الكامل', prefixIcon: Icon(Icons.person), border: OutlineInputBorder()),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          value: _selectedGovernorate,
                          items: ['البصرة', 'بغداد', 'أربيل', 'النجف'].map((g) => DropdownMenuItem(value: g, child: Text(g))).toList(),
                          onChanged: (val) => setState(() => _selectedGovernorate = val!),
                          decoration: const InputDecoration(labelText: 'المحافظة', border: OutlineInputBorder()),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          value: _selectedDistrict,
                          items: ['أم قصر', 'الزبير', 'المركب', 'الهارثة'].map((d) => DropdownMenuItem(value: d, child: Text(d))).toList(),
                          onChanged: (val) => setState(() => _selectedDistrict = val!),
                          decoration: const InputDecoration(labelText: 'القضاء / الناحية', border: OutlineInputBorder()),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(backgroundColor: Colors.green, minimumSize: const Size.fromHeight(50)),
                    onPressed: _completeRegistration,
                    child: const Text('دخول التطبيق', style: TextStyle(color: Colors.white, fontSize: 18)),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// 2. MAIN NAVIGATION & HEADER BAR
// -----------------------------------------------------------------------------

class MainNavigationScreen extends StatefulWidget {
  final UserProfile currentUser;
  const MainNavigationScreen({super.key, required this.currentUser});

  @override
  State<MainNavigationScreen> createState() => _MainNavigationScreenState();
}

class _MainNavigationScreenState extends State<MainNavigationScreen> {
  int _currentIndex = 0;
  final List<ServiceOrder> _ordersList = [];
  final List<Product> _shopProducts = [
    Product(id: '1', name: 'وجبة همبرغر عائلي', price: 7500, imageUrl: ''),
    Product(id: '2', name: 'بيتزا كبار', price: 10000, imageUrl: ''),
  ];

  String _getRoleTitle() {
    switch (widget.currentUser.role) {
      case UserRole.customer:
        return 'زبون';
      case UserRole.homeWorker:
        return 'عامل (${widget.currentUser.subCategory ?? ''})';
      case UserRole.shopOwner:
        return 'صاحب محل (${widget.currentUser.subCategory ?? ''})';
      case UserRole.freelanceDriver:
        return 'عامل توصيل طلبات';
      case UserRole.taxiDriver:
        return 'سائق تكسي';
    }
  }

  @override
  Widget build(BuildContext context) {
    final List<Widget> pages = [
      HomeScreen(currentUser: widget.currentUser, ordersList: _ordersList),
      OrdersCartScreen(currentUser: widget.currentUser, ordersList: _ordersList, productsList: _shopProducts),
      AccountSettingsScreen(currentUser: widget.currentUser),
    ];

    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: Row(
          children: [
            const CircleAvatar(
              backgroundColor: Colors.white,
              child: Icon(Icons.person, color: Colors.green),
            ),
            const SizedBox(width: 8),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(widget.currentUser.name, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                Text(_getRoleTitle(), style: const TextStyle(fontSize: 12, color: Colors.white70)),
              ],
            ),
            const Spacer(),
            Row(
              children: [
                const Icon(Icons.location_on, size: 16, color: Colors.white),
                Text(
                  '${widget.currentUser.governorate} - ${widget.currentUser.district}',
                  style: const TextStyle(fontSize: 12, color: Colors.white),
                ),
              ],
            ),
          ],
        ),
      ),
      body: pages[_currentIndex],
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        selectedItemColor: Colors.green,
        onTap: (index) => setState(() => _currentIndex = index),
        items: [
          const BottomNavigationBarItem(icon: Icon(Icons.home), label: 'الرئيسية'),
          BottomNavigationBarItem(
            icon: const Icon(Icons.shopping_cart),
            label: widget.currentUser.role == UserRole.customer ? 'السلة' : 'الطلبات',
          ),
          const BottomNavigationBarItem(icon: Icon(Icons.person), label: 'الحساب'),
        ],
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// 3. HOME SCREEN (5 CORE SERVICES)
// -----------------------------------------------------------------------------

class HomeScreen extends StatelessWidget {
  final UserProfile currentUser;
  final List<ServiceOrder> ordersList;

  const HomeScreen({super.key, required this.currentUser, required this.ordersList});

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // مفتاح التفاعل للعملاء
          if (currentUser.role != UserRole.customer)
            StatefulBuilder(
              builder: (context, setState) => Card(
                color: currentUser.isOpen ? Colors.green.shade50 : Colors.red.shade50,
                child: SwitchListTile(
                  title: Text(
                    currentUser.isOpen ? 'التفاعل: مفتوح (استقبال طلبات)' : 'التفاعل: مغلق (مغلق حالياً)',
                    style: TextStyle(fontWeight: FontWeight.bold, color: currentUser.isOpen ? Colors.green : Colors.red),
                  ),
                  value: currentUser.isOpen,
                  onChanged: (val) => setState(() => currentUser.isOpen = val),
                ),
              ),
            ),
          const SizedBox(height: 12),
          const Text('الخدمات المتاحة في التطبيق', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
          const SizedBox(height: 16),

          _buildServiceTile(
            context,
            title: 'طلب عامل خدمات منزلية',
            icon: Icons.construction,
            color: Colors.orange,
            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (c) => HomeWorkersCategoryScreen(ordersList: ordersList, currentUser: currentUser))),
          ),
          _buildServiceTile(
            context,
            title: 'تسوق (محلات وأسواق)',
            icon: Icons.store,
            color: Colors.blue,
            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (c) => ShoppingScreen(ordersList: ordersList, currentUser: currentUser))),
          ),
          _buildServiceTile(
            context,
            title: 'طلب طعام (مطاعم)',
            icon: Icons.fastfood,
            color: Colors.red,
            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (c) => FoodOrderingScreen(ordersList: ordersList, currentUser: currentUser))),
          ),
          _buildServiceTile(
            context,
            title: 'طلب تكسي أو توكتوك',
            icon: Icons.local_taxi,
            color: Colors.amber,
            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (c) => TaxiRequestScreen(ordersList: ordersList, currentUser: currentUser))),
          ),
          _buildServiceTile(
            context,
            title: 'طلب دلفري حر',
            icon: Icons.delivery_dining,
            color: Colors.green,
            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (c) => FreelanceDeliveryScreen(ordersList: ordersList, currentUser: currentUser))),
          ),
        ],
      ),
    );
  }

  Widget _buildServiceTile(BuildContext context, {required String title, required IconData icon, required Color color, required VoidCallback onTap}) {
    return Card(
      elevation: 3,
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        leading: CircleAvatar(backgroundColor: color, child: Icon(icon, color: Colors.white)),
        title: Text(title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        trailing: const Icon(Icons.arrow_forward_ios, size: 18),
        onTap: onTap,
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// 4. SERVICE SUB-SCREENS
// -----------------------------------------------------------------------------

// (A) طلب عامل خدمات منزلية
class HomeWorkersCategoryScreen extends StatelessWidget {
  final List<ServiceOrder> ordersList;
  final UserProfile currentUser;
  const HomeWorkersCategoryScreen({super.key, required this.ordersList, required this.currentUser});

  @override
  Widget build(BuildContext context) {
    final professions = [
      'عامل كهربائي', 'عامل أنابيب مياه', 'مصلح سبالت التبريد', 'عامل صباغ + ديكورات',
      'عامل حداد', 'عامل تنظيف + نقل أنقاض', 'عامل نقل أثاث', 'عامل بناء عام',
      'تنظيم ستلايت', 'تنصيب إنترنيت'
    ];

    return Scaffold(
      appBar: AppBar(title: const Text('اختر مهنة العامل')),
      body: ListView.builder(
        itemCount: professions.length,
        itemBuilder: (context, i) => ListTile(
          leading: const Icon(Icons.handyman, color: Colors.green),
          title: Text(professions[i]),
          trailing: const Icon(Icons.chevron_right),
          onTap: () {
            // عرض العمال المتاحين لهذه المهنة
            showDialog(
              context: context,
              builder: (c) => AlertDialog(
                title: Text('عمال: ${professions[i]} المتاحين'),
                content: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    ListTile(
                      title: const Text('أحمد جاسم (متاح)'),
                      subtitle: const Text('البصرة - أم قصر'),
                      trailing: ElevatedButton(
                        style: ElevatedButton.styleFrom(backgroundColor: Colors.green),
                        onPressed: () {
                          ordersList.add(ServiceOrder(
                            id: DateTime.now().millisecondsSinceEpoch.toString(),
                            customerName: currentUser.name,
                            customerPhone: currentUser.phone,
                            location: '${currentUser.governorate} - ${currentUser.district}',
                            serviceType: professions[i],
                            details: 'طلب صيانة منزلية',
                          ));
                          Navigator.pop(c);
                          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تم إرسال الطلب للعامل بنجاح!')));
                        },
                        child: const Text('طلب', style: TextStyle(color: Colors.white)),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

// (B) قائمة تسوق وقائمة طعام
class ShoppingScreen extends StatelessWidget {
  final List<ServiceOrder> ordersList;
  final UserProfile currentUser;
  const ShoppingScreen({super.key, required this.ordersList, required this.currentUser});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('المحلات والتسوق')),
      body: ListView(
        padding: const EdgeInsets.all(12),
        children: [
          Card(
            child: ListTile(
              leading: const Icon(Icons.store, color: Colors.blue, size: 40),
              title: const Text('أسواق الخير المركزية'),
              subtitle: const Text('التوصيل: متوفر لدى المحل'),
              onTap: () {
                _showShopCatalog(context, 'أسواق الخير');
              },
            ),
          ),
        ],
      ),
    );
  }

  void _showShopCatalog(BuildContext context, String shopName) {
    showModalBottomSheet(
      context: context,
      builder: (c) => Container(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Text('منتجات $shopName', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
            const Divider(),
            Expanded(
              child: ListView(
                children: [
                  ListTile(
                    title: const Text('زيت طعام 1 ليتر'),
                    subtitle: const Text('2,500 د.ع'),
                    trailing: ElevatedButton(
                      onPressed: () {
                        ordersList.add(ServiceOrder(
                          id: DateTime.now().millisecondsSinceEpoch.toString(),
                          customerName: currentUser.name,
                          customerPhone: currentUser.phone,
                          location: '${currentUser.governorate} - ${currentUser.district}',
                          serviceType: 'تسوق من $shopName',
                          details: 'زيت طعام 1 ليتر',
                          totalPrice: 2500,
                        ));
                        Navigator.pop(c);
                        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تمت إضافة السلعة وحجز الطلب!')));
                      },
                      child: const Text('احجز الان'),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class FoodOrderingScreen extends StatelessWidget {
  final List<ServiceOrder> ordersList;
  final UserProfile currentUser;
  const FoodOrderingScreen({super.key, required this.ordersList, required this.currentUser});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('طلب طعام - المطاعم')),
      body: ListView(
        padding: const EdgeInsets.all(12),
        children: [
          Card(
            child: ListTile(
              leading: const Icon(Icons.restaurant, color: Colors.red, size: 40),
              title: const Text('مطعم الرافدين السريع'),
              subtitle: const Text('ساعات العمل: 24 ساعة (مفتوح)'),
              onTap: () {
                ordersList.add(ServiceOrder(
                  id: DateTime.now().millisecondsSinceEpoch.toString(),
                  customerName: currentUser.name,
                  customerPhone: currentUser.phone,
                  location: '${currentUser.governorate} - ${currentUser.district}',
                  serviceType: 'طلب طعام',
                  details: 'وجبة همبرغر + عصير',
                  totalPrice: 8000,
                ));
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تم إرسال طلب الطعام إلى المطعم!')));
              },
            ),
          ),
        ],
      ),
    );
  }
}

// (C) طلب تكسي
class TaxiRequestScreen extends StatefulWidget {
  final List<ServiceOrder> ordersList;
  final UserProfile currentUser;
  const TaxiRequestScreen({super.key, required this.ordersList, required this.currentUser});

  @override
  State<TaxiRequestScreen> createState() => _TaxiRequestScreenState();
}

class _TaxiRequestScreenState extends State<TaxiRequestScreen> {
  int passengers = 1;
  bool isSearching = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('طلب تكسي / توكتوك (GPS)')),
      body: Column(
        children: [
          // محاكاة خريطة GPS
          Expanded(
            child: Container(
              color: Colors.grey.shade300,
              child: Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: const [
                    Icon(Icons.map, size: 80, color: Colors.green),
                    SizedBox(height: 8),
                    Text('خريطة GPS التفاعلية لتحديد موقعك والمغادرة', style: TextStyle(fontWeight: FontWeight.bold)),
                  ],
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('عدد الركاب:'),
                    DropdownButton<int>(
                      value: passengers,
                      items: [1, 2, 3, 4].map((n) => DropdownMenuItem(value: n, child: Text('$n ركاب'))).toList(),
                      onChanged: (val) => setState(() => passengers = val!),
                    ),
                  ],
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(backgroundColor: Colors.amber, minimumSize: const Size.fromHeight(50)),
                  onPressed: () {
                    setState(() => isSearching = true);
                    widget.ordersList.add(ServiceOrder(
                      id: DateTime.now().millisecondsSinceEpoch.toString(),
                      customerName: widget.currentUser.name,
                      customerPhone: widget.currentUser.phone,
                      location: '${widget.currentUser.governorate} - ${widget.currentUser.district}',
                      serviceType: 'تكسي',
                      details: 'طلب رحلة تكسي ($passengers ركاب)',
                    ));
                  },
                  child: const Text('البحث عن أقرب تكسي على GPS', style: TextStyle(color: Colors.black, fontSize: 18)),
                ),
                if (isSearching) ...[
                  const SizedBox(height: 12),
                  const CircularProgressIndicator(),
                  const Text('تم قبول الطلب! السائق قادم إليك في الطريق (تتبع مباشر)'),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// (D) طلب دلفري حر
class FreelanceDeliveryScreen extends StatelessWidget {
  final List<ServiceOrder> ordersList;
  final UserProfile currentUser;
  const FreelanceDeliveryScreen({super.key, required this.ordersList, required this.currentUser});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('سائقي الدلفري الأقرب (ضمن 5 كم)')),
      body: ListView(
        padding: const EdgeInsets.all(12),
        children: [
          Card(
            child: ListTile(
              leading: const CircleAvatar(child: Icon(Icons.two_wheeler)),
              title: const Text('كابتن محمد (دلفري حر)'),
              subtitle: const Text('على بعد 1.2 كم من موقعك الحالي'),
              trailing: ElevatedButton(
                onPressed: () {
                  _showChatDialog(context);
                },
                child: const Text('مراسلة وطلب'),
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showChatDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('مراسلة سائق الدلفري'),
        content: const TextField(
          decoration: InputDecoration(hintText: 'اكتب تفاصيل حاجتك وموقع الاستلام...'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c), child: const Text('إلغاء')),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(c);
              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تم إرسال طلب التوصيل للسائق!')));
            },
            child: const Text('إرسال'),
          ),
        ],
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// 5. ORDERS & CART TAB
// -----------------------------------------------------------------------------

class OrdersCartScreen extends StatelessWidget {
  final UserProfile currentUser;
  final List<ServiceOrder> ordersList;
  final List<Product> productsList;

  const OrdersCartScreen({
    super.key,
    required this.currentUser,
    required this.ordersList,
    required this.productsList,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        children: [
          // إذا كان المستخدم صاحب محل: يمكنه إضافة المنتجات لمتحجره
          if (currentUser.role == UserRole.shopOwner) ...[
            Padding(
              padding: const EdgeInsets.all(12.0),
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(backgroundColor: Colors.green, minimumSize: const Size.fromHeight(45)),
                icon: const Icon(Icons.add, color: Colors.white),
                label: const Text('إضافة سلعة جديدة للمحل', style: TextStyle(color: Colors.white)),
                onPressed: () {
                  _showAddProductDialog(context);
                },
              ),
            ),
          ],

          Expanded(
            child: ordersList.isEmpty
                ? const Center(child: Text('لا توجد طلبات حالمة في السلة'))
                : ListView.builder(
                    itemCount: ordersList.length,
                    itemBuilder: (context, i) {
                      final item = ordersList[i];
                      return Card(
                        margin: const EdgeInsets.all(8),
                        child: ListTile(
                          title: Text(item.serviceType, style: const TextStyle(fontWeight: FontWeight.bold)),
                          subtitle: Text('الزبون: ${item.customerName}\nالهاتف: ${item.customerPhone}\nالموقع: ${item.location}\nالتفاصيل: ${item.details}'),
                          trailing: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(item.status, style: const TextStyle(color: Colors.orange, fontWeight: FontWeight.bold)),
                              if (currentUser.role != UserRole.customer)
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    IconButton(
                                      icon: const Icon(Icons.check_circle, color: Colors.green),
                                      onPressed: () {},
                                    ),
                                    IconButton(
                                      icon: const Icon(Icons.cancel, color: Colors.red),
                                      onPressed: () {},
                                    ),
                                  ],
                                ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }

  void _showAddProductDialog(BuildContext context) {
    final nameController = TextEditingController();
    final priceController = TextEditingController();

    showDialog(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('عرض سلعة جديدة'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: nameController, decoration: const InputDecoration(labelText: 'اسم السلعة')),
            TextField(controller: priceController, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'السعر')),
          ],
        ),
        actions: [
          ElevatedButton(
            onPressed: () {
              if (nameController.text.isNotEmpty) {
                productsList.add(Product(
                  id: DateTime.now().millisecondsSinceEpoch.toString(),
                  name: nameController.text,
                  price: double.tryParse(priceController.text) ?? 0,
                  imageUrl: '',
                ));
              }
              Navigator.pop(c);
            },
            child: const Text('حفظ السلعة'),
          ),
        ],
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// 6. ACCOUNT & SETTINGS TAB
// -----------------------------------------------------------------------------

class AccountSettingsScreen extends StatefulWidget {
  final UserProfile currentUser;
  const AccountSettingsScreen({super.key, required this.currentUser});

  @override
  State<AccountSettingsScreen> createState() => _AccountSettingsScreenState();
}

class _AccountSettingsScreenState extends State<AccountSettingsScreen> {
  bool isDark = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Center(
            child: Column(
              children: [
                const CircleAvatar(radius: 40, backgroundColor: Colors.green, child: Icon(Icons.person, size: 50, color: Colors.white)),
                const SizedBox(height: 8),
                Text(widget.currentUser.name, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
                Text(widget.currentUser.phone, style: const TextStyle(color: Colors.grey)),
              ],
            ),
          ),
          const SizedBox(height: 20),
          const Divider(),
          const Text('الإعدادات والمظهر', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.green)),
          SwitchListTile(
            title: const Text('المظهر الداكن (Dark Mode)'),
            value: isDark,
            onChanged: (val) {
              setState(() => isDark = val);
              KhadamatiApp.of(context).toggleTheme(val);
            },
          ),
          ListTile(
            leading: const Icon(Icons.edit),
            title: const Text('تعديل بيانات الحساب'),
            onTap: () {},
          ),
          const Divider(),
          const Text('الشكاوى وفريق الدعم', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.green)),
          ListTile(
            leading: const Icon(Icons.facebook, color: Colors.blue),
            title: const Text('صفحة فيسبوك للتطبيق'),
            onTap: () {},
          ),
          ListTile(
            leading: const Icon(Icons.camera_alt, color: Colors.purple),
            title: const Text('حساب انستغرام للتطبيق'),
            onTap: () {},
          ),
        ],
      ),
    );
  }
}
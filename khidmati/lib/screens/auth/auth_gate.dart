import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../home/home_screen.dart';
import '../admin/admin_dashboard_screen.dart';
import '../providers/provider_registration_screen.dart';
import '../providers/provider_home_screen.dart';
import '../../core/utils/account_types.dart';
import '../../core/utils/pending_registration.dart';
import 'provider_status_screen.dart';
import 'location_screen.dart';
import 'login_screen.dart';

class AuthGate extends StatefulWidget {
  const AuthGate({super.key});

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  late final Stream<AuthState> authChanges;

  @override
  void initState() {
    super.initState();
    authChanges = Supabase.instance.client.auth.onAuthStateChange;
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<AuthState>(
      stream: authChanges,
      initialData: AuthState(
        AuthChangeEvent.initialSession,
        Supabase.instance.client.auth.currentSession,
      ),
      builder: (context, snapshot) {
        final session =
            snapshot.data?.session ??
            Supabase.instance.client.auth.currentSession;

        if (session == null) {
          return const LoginScreen();
        }

        return _ProfileLoader(
          key: ValueKey(session.user.id),
          user: session.user,
        );
      },
    );
  }
}

class _ProfileLoader extends StatefulWidget {
  final User user;

  const _ProfileLoader({super.key, required this.user});

  @override
  State<_ProfileLoader> createState() => _ProfileLoaderState();
}

class _ProfileLoaderState extends State<_ProfileLoader> {
  late final Future<Map<String, dynamic>> _data;

  @override
  void initState() {
    super.initState();
    _data = _loadData();
  }

  Future<Map<String, dynamic>> _loadData() async {
    final supabase = Supabase.instance.client;

    final profile = await supabase
        .from('profiles')
        .select(
          'full_name, account_type, governorate, district, latitude, longitude',
        )
        .eq('id', widget.user.id)
        .maybeSingle();

    final registration = await supabase
        .from('provider_registrations')
        .select('status, account_type, profession, business_name')
        .eq('user_id', widget.user.id)
        .maybeSingle();

    final adminRole = await supabase
        .from('admin_roles')
        .select('role')
        .eq('user_id', widget.user.id)
        .maybeSingle();

    final pending = await PendingRegistration.load();

    return {
      'profile': profile,
      'registration': registration,
      'pending': pending,
      'adminRole': adminRole?['role'],
    };
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Map<String, dynamic>>(
      future: _data,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Scaffold(
            body: Center(
              child: Text(
                'تعذر تحميل معلومات الحساب. تحقق من الإنترنت وأعد فتح التطبيق.',
                textAlign: TextAlign.center,
              ),
            ),
          );
        }

        if (!snapshot.hasData) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        final data = snapshot.data!;

        if (data['adminRole'] == 'super_admin') {
          return const AdminDashboardScreen();
        }

        final profile = data['profile'] as Map<String, dynamic>?;
        final registration = data['registration'] as Map<String, dynamic>?;
        final pending = data['pending'] as Map<String, String?>;

        final metadata = widget.user.userMetadata ?? {};

        final savedType = AccountTypes.normalize(
          profile?['account_type'] as String?,
        );
        final pendingType = AccountTypes.normalize(pending['accountType']);

        final registrationType = AccountTypes.normalize(
          registration?['account_type'] as String?,
        );

        final hasCompletedCustomerProfile =
            savedType == AccountTypes.customer &&
            ((profile?['full_name'] as String?)?.trim().isNotEmpty ?? false) &&
            ((profile?['governorate'] as String?)?.trim().isNotEmpty ??
                false) &&
            ((profile?['district'] as String?)?.trim().isNotEmpty ?? false);

        final type = registration != null
            ? registrationType
            : AccountTypes.isProvider(savedType)
            ? savedType
            : hasCompletedCustomerProfile
            ? AccountTypes.customer
            : pendingType;

        final category =
            pending['category'] ??
            metadata['category'] as String? ??
            registration?['profession'] as String?;

        final businessName =
            pending['businessName'] ??
            metadata['business_name'] as String? ??
            registration?['business_name'] as String?;

        final businessCategory =
            registration?['business_category'] as String? ??
            (AccountTypes.normalize(pending['accountType']) ==
                    AccountTypes.business
                ? pending['accountType']
                : null);

        final name = (profile?['full_name'] as String?)?.trim() ?? '';
        final governorate = (profile?['governorate'] as String?)?.trim() ?? '';
        final district = (profile?['district'] as String?)?.trim() ?? '';

        if (AccountTypes.isProvider(type)) {
          if (name.isEmpty || governorate.isEmpty || district.isEmpty) {
            return LocationScreen(
              phone: widget.user.phone ?? '',
              accountType: type,
              category: category,
              businessName: businessName,
            );
          }

          if (registration != null) {
            if (registration['status'] == 'approved') {
              return ProviderHomeScreen(accountType: type);
            }

            return const ProviderStatusScreen();
          }

          return ProviderRegistrationScreen(
            accountType: type,
            category: type == AccountTypes.business
                ? businessCategory
                : category,
            businessName: businessName,
            initialName: name,
            latitude: (profile?['latitude'] as num?)?.toDouble(),
            longitude: (profile?['longitude'] as num?)?.toDouble(),
          );
        }

        if (name.isNotEmpty && governorate.isNotEmpty && district.isNotEmpty) {
          return HomeScreen(
            name: name,
            accountType: AccountTypes.displayName(type),
            accountDetail:
                metadata['category'] as String? ??
                metadata['business_name'] as String?,
            location: '$governorate - $district',
          );
        }

        return LocationScreen(
          phone: widget.user.phone ?? '',
          accountType: AccountTypes.customer,
        );
      },
    );
  }
}

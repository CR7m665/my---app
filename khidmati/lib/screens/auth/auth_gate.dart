import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../home/home_screen.dart';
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

class _ProfileLoader extends StatelessWidget {
  final User user;

  const _ProfileLoader({super.key, required this.user});

  String _displayAccountType(String? type) {
    switch (type) {
      case 'customer':
        return 'زبون';
      case 'worker':
        return 'عامل خدمات منزلية';
      case 'business':
        return 'مطعم أو محل';
      case 'delivery':
        return 'عامل توصيل طلبات';
      case 'taxi':
        return 'سائق تكسي';
      default:
        return type ?? 'زبون';
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Map<String, dynamic>?>(
      future: _loadProfile(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        final profile = snapshot.data;
        if (profile != null) {
          final name = (profile['full_name'] as String?)?.trim() ?? '';
          final governorate = (profile['governorate'] as String?)?.trim() ?? '';
          final district = (profile['district'] as String?)?.trim() ?? '';

          if (name.isNotEmpty &&
              governorate.isNotEmpty &&
              district.isNotEmpty) {
            return HomeScreen(
              name: name,
              accountType: _displayAccountType(
                profile['account_type'] as String?,
              ),
              accountDetail:
                  user.userMetadata?['category'] as String? ??
                  user.userMetadata?['business_name'] as String?,
              location: '$governorate - $district',
            );
          }
        }

        final metadata = user.userMetadata ?? {};
        return LocationScreen(
          phone: user.phone ?? '',
          accountType: metadata['account_type'] as String?,
          category: metadata['category'] as String?,
          businessName: metadata['business_name'] as String?,
        );
      },
    );
  }

  Future<Map<String, dynamic>?> _loadProfile() async {
    try {
      final result = await Supabase.instance.client
          .from('profiles')
          .select('full_name, account_type, governorate, district')
          .eq('id', user.id)
          .maybeSingle();

      return result;
    } on PostgrestException {
      return null;
    }
  }
}

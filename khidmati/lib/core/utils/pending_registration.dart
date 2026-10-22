import 'package:shared_preferences/shared_preferences.dart';

class PendingRegistration {
  static const _accountTypeKey = 'pending_account_type';
  static const _categoryKey = 'pending_category';
  static const _businessNameKey = 'pending_business_name';
  static const _createdAtKey = 'pending_created_at';

  static Future<void> save({
    required String accountType,
    String? category,
    String? businessName,
  }) async {
    final prefs = await SharedPreferences.getInstance();

    await prefs.setString(_accountTypeKey, accountType);
    await prefs.setInt(
      _createdAtKey,
      DateTime.now().millisecondsSinceEpoch,
    );

    if (category != null) {
      await prefs.setString(_categoryKey, category);
    } else {
      await prefs.remove(_categoryKey);
    }

    if (businessName != null) {
      await prefs.setString(_businessNameKey, businessName);
    } else {
      await prefs.remove(_businessNameKey);
    }
  }

  static Future<Map<String, String?>> load() async {
    final prefs = await SharedPreferences.getInstance();

    final createdAt = prefs.getInt(_createdAtKey);
    if (createdAt == null ||
        DateTime.now().millisecondsSinceEpoch - createdAt >
            const Duration(hours: 1).inMilliseconds) {
      await clear();
      return {
        'accountType': null,
        'category': null,
        'businessName': null,
      };
    }

    return {
      'accountType': prefs.getString(_accountTypeKey),
      'category': prefs.getString(_categoryKey),
      'businessName': prefs.getString(_businessNameKey),
    };
  }

  static Future<void> clear() async {
    final prefs = await SharedPreferences.getInstance();

    await prefs.remove(_accountTypeKey);
    await prefs.remove(_categoryKey);
    await prefs.remove(_businessNameKey);
    await prefs.remove(_createdAtKey);
  }
}

import 'package:shared_preferences/shared_preferences.dart';

class PendingRegistration {
  static const _accountTypeKey = 'pending_account_type';
  static const _categoryKey = 'pending_category';
  static const _businessNameKey = 'pending_business_name';

  static Future<void> save({
    required String accountType,
    String? category,
    String? businessName,
  }) async {
    final prefs = await SharedPreferences.getInstance();

    await prefs.setString(_accountTypeKey, accountType);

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
  }
}

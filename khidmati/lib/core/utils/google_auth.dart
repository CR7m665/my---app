import 'package:flutter/foundation.dart';

String googleRedirectUrl({
String? accountType,
String? category,
String? businessName,
}) {
// إذا كان التطبيق يعمل على الويب
if (kIsWeb) {
return 'http://localhost:3000';
}

// إذا كان التطبيق يعمل على الموبايل (Android / iOS)
final Map<String, String> queryParams = {};
if (accountType != null) queryParams['account_type'] = accountType;
if (category != null) queryParams['category'] = category;
if (businessName != null) queryParams['business_name'] = businessName;

final Uri uri = Uri(
scheme: 'io.supabase.khidmati',
host: 'login-callback',
queryParameters: queryParams.isNotEmpty ? queryParams : null,
);

return uri.toString();
}
class AccountTypes {
  static const customer = 'customer';
  static const worker = 'worker';
  static const business = 'business';
  static const delivery = 'delivery';
  static const taxi = 'taxi';

  static const providerTypes = {
    worker,
    business,
    delivery,
    taxi,
  };

  static bool isProvider(String? type) {
    return providerTypes.contains(normalize(type));
  }

  static String normalize(String? type) {
    if (type == null || type.trim().isEmpty) {
      return customer;
    }

    final value = type.trim();

    if (providerTypes.contains(value)) {
      return value;
    }

    if (value.contains('عامل خدمات')) {
      return worker;
    }

    if (value.contains('توصيل') || value.contains('دلفري')) {
      return delivery;
    }

    if (value.contains('تكسي') || value.contains('تاكسي')) {
      return taxi;
    }

    const businessKeywords = [
      'مطعم',
      'سوق',
      'أسواق',
      'بقالة',
      'محل',
      'متجر',
      'صيدلية',
      'عيادة',
      'تجميل',
    ];

    if (businessKeywords.any(value.contains)) {
      return business;
    }

    return customer;
  }

  static String displayName(String? type) {
    switch (normalize(type)) {
      case worker:
        return 'عامل خدمات منزلية';
      case business:
        return 'مطعم أو محل';
      case delivery:
        return 'عامل توصيل طلبات';
      case taxi:
        return 'سائق تكسي';
      default:
        return 'زبون';
    }
  }
}

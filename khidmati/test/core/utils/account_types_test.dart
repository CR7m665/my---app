import 'package:flutter_test/flutter_test.dart';
import 'package:khidmati/core/utils/account_types.dart';

void main() {
  test('normalizes provider account types', () {
    expect(AccountTypes.normalize('عامل خدمات منزلية'), 'worker');
    expect(AccountTypes.normalize('عامل توصيل طلبات'), 'delivery');
    expect(AccountTypes.normalize('سائق تكسي'), 'taxi');
    expect(AccountTypes.normalize('مطعم'), 'business');
    expect(AccountTypes.normalize('أسواق'), 'business');
    expect(AccountTypes.normalize('محل أجهزة منزلية'), 'business');
  });

  test('recognizes provider accounts', () {
    expect(AccountTypes.isProvider('worker'), true);
    expect(AccountTypes.isProvider('delivery'), true);
    expect(AccountTypes.isProvider('taxi'), true);
    expect(AccountTypes.isProvider('business'), true);
    expect(AccountTypes.isProvider('customer'), false);
  });

  test('shows correct Arabic account names', () {
    expect(AccountTypes.displayName('worker'), 'عامل خدمات منزلية');
    expect(AccountTypes.displayName('delivery'), 'عامل توصيل طلبات');
    expect(AccountTypes.displayName('taxi'), 'سائق تكسي');
    expect(AccountTypes.displayName('business'), 'مطعم أو محل');
    expect(AccountTypes.displayName('customer'), 'زبون');
  });
}

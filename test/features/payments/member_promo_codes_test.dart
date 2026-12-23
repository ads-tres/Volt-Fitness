import 'package:flutter_test/flutter_test.dart';
import 'package:gym_mobile/core/time/local_date.dart';
import 'package:gym_mobile/features/classes/data/classes_repository.dart';
import 'package:gym_mobile/features/payments/data/billing_json.dart';
import 'package:gym_mobile/features/payments/data/billing_repository.dart';
import 'package:gym_mobile/features/payments/domain/billing.dart';
import 'package:gym_mobile/features/payments/presentation/plan_price.dart';
import 'package:gym_mobile/features/training/data/training_repository.dart';

import '../../support/test_doubles.dart';

void main() {
  test('reads a member\'s code and what it covers (ADR 0061)', () {
    final code = memberPromoCodeFromJson({
      'id': 9,
      'code': 'ABEBE15',
      'discount': '15%',
      'starts_on': null,
      'ends_on': '2027-01-12',
      'covers_plans': false,
      'training_cover': 'chosen',
      'class_passes_cover': 'none',
    });
    expect(code.endsOn, const LocalDate(2027, 1, 12));
    expect(code.covers(PromoKind.plans), isFalse);
    expect(code.covers(PromoKind.training), isTrue, reason: 'some packages');
    expect(code.covers(PromoKind.classPasses), isFalse);
    expect(promoDiscountText(code, 'en'), '15%');

    final amountOff = memberPromoCodeFromJson({'id': 10, 'code': 'PASS200', 'discount': '1,200.50'});
    expect(amountOff.covers(PromoKind.plans), isTrue, reason: 'as the API defaults');
    expect(promoDiscountText(amountOff, 'en'), '1,200.50 ETB');
  });

  test('the applied code goes with the training and class pass shops and purchases', () async {
    final adapter = StubAdapter(
      (request) => switch ((request.method, request.path)) {
        ('GET', '/me/gyms/bole-iron-gym/promo-codes') ||
        ('GET', '/me/gyms/bole-iron-gym/plans') ||
        ('GET', '/me/gyms/bole-iron-gym/training-packages') ||
        ('GET', '/me/gyms/bole-iron-gym/class-pass-types') => jsonResponse(200, {'can_buy': true, 'data': <Object>[]}),
        _ => jsonResponse(201, {
          'data': {
            'id': 77,
            'status': 'pending',
            'amount': {'amount_minor': 180000, 'currency': 'ETB', 'formatted': '…'},
            'checkout_url': 'https://checkout.chapa.co/checkout/payment/t',
          },
        }),
      },
    );
    final container = await containerWithAdapter(adapter, signedInAs: memberOf([boleGym]));
    await container.read(billingRepositoryProvider).memberPromoCodes();
    await container.read(promoCodeProvider.notifier).apply(' pass200 ');
    await container.read(trainingShopProvider.future);
    await container.read(classPassShopProvider.future);
    await container.read(trainingRepositoryProvider).buy('42', branchId: '1', trainerId: '31', promoCode: 'PASS200');
    await container.read(classesRepositoryProvider).buyPass('63', branchId: '1', promoCode: 'PASS200');

    expect(adapter.requests.map((request) => '${request.method} ${request.path}?${request.uri.query}'), [
      'GET /me/gyms/bole-iron-gym/promo-codes?',
      'GET /me/gyms/bole-iron-gym/plans?promo_code=PASS200',
      'GET /me/gyms/bole-iron-gym/training-packages?promo_code=PASS200',
      'GET /me/gyms/bole-iron-gym/class-pass-types?promo_code=PASS200',
      'POST /me/gyms/bole-iron-gym/training-packages/42/purchase?',
      'POST /me/gyms/bole-iron-gym/class-pass-types/63/purchase?',
    ]);
    expect(adapter.requests[4].data, {'branch_id': 1, 'trainer_staff_id': 31, 'promo_code': 'PASS200'});
    expect(adapter.requests[5].data, {'branch_id': 1, 'promo_code': 'PASS200'});
  });
}

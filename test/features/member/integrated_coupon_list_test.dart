import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qingqinglife/core/network/api_response.dart';
import 'package:qingqinglife/core/providers/repository_providers.dart';
import 'package:qingqinglife/features/member/data/models/integrated_coupon_model.dart';
import 'package:qingqinglife/features/member/domain/repositories/member_repository.dart';
import 'package:qingqinglife/features/member/presentation/pages/integrated_coupon_list_page.dart';
import 'package:qingqinglife/features/member/presentation/providers/integrated_coupon_list_provider.dart';

class _IntegratedCouponRepository implements MemberRepository {
  final List<IntegratedCouponSearchStatus> requestedStatuses = [];
  final List<IntegratedCouponInfo> coupons;

  _IntegratedCouponRepository({this.coupons = const []});

  @override
  Future<ApiResponse<IntegratedCouponListResult>> getIntegratedCouponList({required IntegratedCouponSearchStatus status}) async {
    requestedStatuses.add(status);
    return ApiResponse.success(IntegratedCouponListResult(coupons: coupons));
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  testWidgets('shows all documented coupon tabs except unavailable', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [memberRepositoryProvider.overrideWithValue(_IntegratedCouponRepository())],
        child: const MaterialApp(home: IntegratedCouponListPage()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('可用'), findsOneWidget);
    expect(find.text('转赠中'), findsOneWidget);
    expect(find.text('已使用'), findsOneWidget);
    expect(find.text('已过期'), findsOneWidget);
    expect(find.text('不可用'), findsNothing);
  });

  testWidgets('tapping a service coupon opens service actions', (tester) async {
    final coupon = _coupon(type: IntegratedCouponType.service, name: '周末服务券');
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          memberRepositoryProvider.overrideWithValue(_IntegratedCouponRepository(coupons: [coupon])),
        ],
        child: const MaterialApp(home: IntegratedCouponListPage()),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('周末服务券'));
    await tester.pumpAndSettle();

    expect(find.text('到店使用'), findsOneWidget);
    expect(find.text('快递到家'), findsOneWidget);
  });

  testWidgets('tapping a discount coupon opens its integrated detail', (tester) async {
    final coupon = _coupon(type: IntegratedCouponType.tyd, name: '满减券');
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          memberRepositoryProvider.overrideWithValue(_IntegratedCouponRepository(coupons: [coupon])),
        ],
        child: const MaterialApp(home: IntegratedCouponListPage()),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('满减券'));
    await tester.pumpAndSettle();

    expect(find.text('卡券类型'), findsOneWidget);
    expect(find.text('优惠券'), findsWidgets);
  });

  test('parses integrated coupon types and documented item fields', () {
    final result = IntegratedCouponListResult.fromJson({
      'datatag': 'v1',
      'coupons': [
        {
          'integratedcoupontype': 1,
          'origcoupontypeid': 210,
          'origcouponname': '到店服务券',
          'couponcount': 2,
          'origcouponid': 320,
          'couponcode': 'SN-001',
          'isvalid': true,
          'productidlist': [1, 2],
          'coverimage': 'https://example.test/coupon.png',
          'candeliver': true,
          'givestate': 0,
          'sharegroup': '',
          'requirements': {'minimum': 1},
          'cantransfer': true,
          'endtime': '2026-12-31T23:59:59',
          'money': '18.50',
          'remark': '使用说明',
          'statusname': '有效',
          'usersettlement': true,
        },
        {'integratedcoupontype': 4, 'origcouponname': '待解锁红包'},
      ],
    });

    final serviceCoupon = result.coupons.first;
    expect(result.dataTag, 'v1');
    expect(serviceCoupon.type, IntegratedCouponType.service);
    expect(serviceCoupon.origCouponTypeId, 210);
    expect(serviceCoupon.origCouponId, 320);
    expect(serviceCoupon.money.toString(), '18.5');
    expect(serviceCoupon.requirements, {'minimum': 1});
    expect(result.coupons.last.type, IntegratedCouponType.cash);
  });

  test('requests the selected integrated coupon status', () async {
    final repository = _IntegratedCouponRepository();
    final container = ProviderContainer(overrides: [memberRepositoryProvider.overrideWithValue(repository)]);
    addTearDown(container.dispose);
    final subscription = container.listen(integratedCouponListProvider, (_, _) {});
    addTearDown(subscription.close);

    await container.read(integratedCouponListProvider.notifier).load();
    await container.read(integratedCouponListProvider.notifier).selectStatus(IntegratedCouponSearchStatus.transferring);
    await container.read(integratedCouponListProvider.notifier).selectStatus(IntegratedCouponSearchStatus.settlemented);
    await container.read(integratedCouponListProvider.notifier).selectStatus(IntegratedCouponSearchStatus.expired);

    expect(repository.requestedStatuses, [
      IntegratedCouponSearchStatus.valid,
      IntegratedCouponSearchStatus.transferring,
      IntegratedCouponSearchStatus.settlemented,
      IntegratedCouponSearchStatus.expired,
    ]);
    expect(repository.requestedStatuses.map((status) => status.apiValue), [0, 2, 3, 4]);
    expect(container.read(integratedCouponListProvider).status, IntegratedCouponSearchStatus.expired);
    expect(container.read(integratedCouponListProvider).loading, isFalse);
  });
}

IntegratedCouponInfo _coupon({required IntegratedCouponType type, required String name}) {
  return IntegratedCouponInfo.fromJson({
    'integratedcoupontype': type.apiValue,
    'origcoupontypeid': 10,
    'origcouponname': name,
    'couponcount': 1,
    'origcouponid': 20,
    'couponcode': 'CODE-001',
    'isvalid': true,
    'productidlist': <int>[],
    'coverimage': '',
    'candeliver': true,
    'givestate': 0,
    'sharegroup': '',
    'requirements': null,
    'cantransfer': true,
    'endtime': '2027-12-31T23:59:59',
    'money': '18.50',
    'remark': '接口返回的使用说明',
    'statusname': '有效',
    'usersettlement': true,
  });
}

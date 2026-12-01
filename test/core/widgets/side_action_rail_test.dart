import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qingqinglife/core/platform/duo_layout_channel.dart';
import 'package:qingqinglife/core/widgets/side_action_rail.dart';

const _channel = MethodChannel('qingqinglife/duo_layout');

Future<void> _pump(WidgetTester tester, {required EdgeInsets viewPadding, required Size size}) async {
  tester.view.devicePixelRatio = 1.0;
  tester.view.physicalSize = size;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(
    MediaQuery(
      data: MediaQueryData(size: size, viewPadding: viewPadding, padding: viewPadding),
      child: Directionality(
        textDirection: TextDirection.ltr,
        // IconButton 的 tooltip 需要 Overlay，真实应用由 MaterialApp 提供
        child: Overlay(
          initialEntries: [
            OverlayEntry(
              builder: (_) => Stack(
                children: [
                  const SizedBox.expand(),
                  SideActionRail(
                    actions: [
                      SideRailAction(icon: Icons.arrow_back_ios_new, tooltip: '返回', onTap: () {}),
                      SideRailAction(icon: Icons.share_outlined, tooltip: '分享', onTap: () {}),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  tearDown(() => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(_channel, null));

  testWidgets('folded iPhone Duo: buttons sit below the native rail top', (tester) async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(_channel, (call) async {
      expect(call.method, 'getRailTop');
      return 174.0;
    });
    await _pump(tester, size: const Size(466, 678), viewPadding: const EdgeInsets.only(right: 84));

    expect(find.byType(IconButton), findsNWidgets(2));
    final back = tester.getRect(find.byTooltip('返回'));
    expect(back.top, greaterThanOrEqualTo(174));
    expect(back.center.dx, greaterThan(466 - 84));
  });

  testWidgets('no right bar: rail renders nothing', (tester) async {
    await _pump(tester, size: const Size(390, 844), viewPadding: EdgeInsets.zero);
    expect(find.byType(IconButton), findsNothing);
  });

  test('channel returns 0 when native side is not available', () async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(_channel, null);
    expect(await DuoLayoutChannel.railTop(), 0);
  });
}

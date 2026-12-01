import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qingqinglife/core/widgets/right_bar_inset_padding.dart';

Future<void> _pump(WidgetTester tester, {required Size size, required EdgeInsets viewPadding}) async {
  tester.view.devicePixelRatio = 1.0;
  tester.view.physicalSize = size;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(
    MediaQuery(
      data: MediaQueryData(size: size, viewPadding: viewPadding, padding: viewPadding),
      child: const Directionality(
        textDirection: TextDirection.ltr,
        child: RightBarInsetPadding(child: SizedBox.expand(key: ValueKey('child'))),
      ),
    ),
  );
}

void main() {
  testWidgets('iPhone Duo outer screen: child is pushed off the right vertical bar', (tester) async {
    await _pump(tester, size: const Size(466, 678), viewPadding: const EdgeInsets.only(right: 84));
    final rect = tester.getRect(find.byKey(const ValueKey('child')));
    expect(rect.left, 0);
    expect(rect.width, 466 - 84);
  });

  testWidgets('normal phone: child is not padded', (tester) async {
    await _pump(tester, size: const Size(390, 844), viewPadding: EdgeInsets.zero);
    expect(tester.getSize(find.byKey(const ValueKey('child'))).width, 390);
  });
}

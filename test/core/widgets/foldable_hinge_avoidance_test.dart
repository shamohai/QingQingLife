import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qingqinglife/core/widgets/foldable_hinge_avoidance.dart';

Future<void> _pump(WidgetTester tester, {required Size size, EdgeInsets viewPadding = EdgeInsets.zero}) async {
  // 让真实视口与注入的 MediaQuery 尺寸一致，否则约束来自默认的 800×600 视口
  tester.view.devicePixelRatio = 1.0;
  tester.view.physicalSize = size;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(
    MediaQuery(
      data: MediaQueryData(size: size, viewPadding: viewPadding, padding: viewPadding),
      child: const Directionality(
        textDirection: TextDirection.ltr,
        child: FoldableHingeAvoidance(child: SizedBox.expand(key: ValueKey('content'))),
      ),
    ),
  );
}

void main() {
  testWidgets('no inset: content is full width up to max width', (tester) async {
    await _pump(tester, size: const Size(390, 844));
    expect(tester.getSize(find.byKey(const ValueKey('content'))).width, 390);
  });

  testWidgets('side bar inset is NOT applied here (owned by the tab shell)', (tester) async {
    // 外屏合上 466×678，右侧竖状态栏 84pt：留位由 Tab 壳负责，这里不得重复扣除
    await _pump(tester, size: const Size(466, 678), viewPadding: const EdgeInsets.only(top: 24, bottom: 34, right: 84));
    final rect = tester.getRect(find.byKey(const ValueKey('content')));
    expect(rect.left, 0);
    expect(rect.width, 466);
  });

  testWidgets('small side inset below 72 is ignored (e.g. Dynamic Island landscape)', (tester) async {
    await _pump(tester, size: const Size(844, 390), viewPadding: const EdgeInsets.only(left: 59, right: 59));
    // 小于 72 的侧边 inset 不让开，宽度仅受 840 最大宽度约束
    expect(tester.getSize(find.byKey(const ValueKey('content'))).width, 840);
  });

  testWidgets('expanded screen is capped at max width and centered', (tester) async {
    await _pump(tester, size: const Size(951, 669));
    final rect = tester.getRect(find.byKey(const ValueKey('content')));
    expect(rect.width, 840);
    expect(rect.left, (951 - 840) / 2);
  });
}

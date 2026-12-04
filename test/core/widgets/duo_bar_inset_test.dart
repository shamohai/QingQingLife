import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:iphone_duo/iphone_duo.dart';
import 'package:qingqinglife/app/theme/app_breakpoints.dart';
import 'package:qingqinglife/app/theme/app_spacing.dart';
import 'package:qingqinglife/core/widgets/duo_bar_inset.dart';
import 'package:qingqinglife/core/widgets/right_bar_inset_padding.dart';

const _duoCompactSize = Size(466, 678);
const _duoExpandedSize = Size(900, 678);
const _duoRightPadding = EdgeInsets.only(right: 84);
const _key = ValueKey('child');

/// 真实 App 由 `DuoScope` 在 navigator 之上提供 [BarEdgeScope]，判定因此不受
/// `SafeArea` 消费 `MediaQuery.padding` 的影响；测试里直接补上同一层。
Future<void> _pump(WidgetTester tester, {required Size size, required EdgeInsets padding, required Widget child}) async {
  tester.view.devicePixelRatio = 1.0;
  tester.view.physicalSize = size;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  final data = MediaQueryData(size: size, viewPadding: padding, padding: padding);

  await tester.pumpWidget(
    MediaQuery(
      data: data,
      child: BarEdgeScope.of(
        data,
        child: Directionality(textDirection: TextDirection.ltr, child: child),
      ),
    ),
  );
}

void main() {
  group('AppBreakpoints.hasRightSidebar', () {
    testWidgets('小屏右侧有竖栏时返回 true', (tester) async {
      bool? result;
      await _pump(
        tester,
        size: _duoCompactSize,
        padding: _duoRightPadding,
        child: Builder(
          builder: (context) {
            result = AppBreakpoints.hasRightSidebar(context);
            return const SizedBox.shrink();
          },
        ),
      );
      expect(result, isTrue);
    });

    testWidgets('大屏右侧有竖栏时返回 true', (tester) async {
      bool? result;
      await _pump(
        tester,
        size: _duoExpandedSize,
        padding: _duoRightPadding,
        child: Builder(
          builder: (context) {
            result = AppBreakpoints.hasRightSidebar(context);
            return const SizedBox.shrink();
          },
        ),
      );
      expect(result, isTrue);
    });

    testWidgets('SafeArea 已让开竖栏后仍返回 true', (tester) async {
      bool? result;
      await _pump(
        tester,
        size: _duoCompactSize,
        padding: _duoRightPadding,
        child: SafeArea(
          child: Builder(
            builder: (context) {
              result = AppBreakpoints.hasRightSidebar(context);
              return const SizedBox.shrink();
            },
          ),
        ),
      );
      expect(result, isTrue);
    });

    testWidgets('状态栏在顶部（Case 3）时返回 false', (tester) async {
      bool? result;
      await _pump(
        tester,
        size: _duoExpandedSize,
        padding: const EdgeInsets.only(top: 44),
        child: Builder(
          builder: (context) {
            result = AppBreakpoints.hasRightSidebar(context);
            return const SizedBox.shrink();
          },
        ),
      );
      expect(result, isFalse);
    });

    testWidgets('普通安卓 / 苹果手机返回 false', (tester) async {
      bool? result;
      await _pump(
        tester,
        size: const Size(390, 844),
        padding: const EdgeInsets.only(top: 47, bottom: 34),
        child: Builder(
          builder: (context) {
            result = AppBreakpoints.hasRightSidebar(context);
            return const SizedBox.shrink();
          },
        ),
      );
      expect(result, isFalse);
    });
  });

  group('DuoBarInset', () {
    const margin = AppSpacing.compactPageMargin;

    testWidgets('单独使用时（无竖栏让位祖先）按 Body 边距内缩', (tester) async {
      await _pump(
        tester,
        size: _duoCompactSize,
        padding: _duoRightPadding,
        child: const DuoBarInset(child: SizedBox.expand(key: _key)),
      );
      expect(tester.getSize(find.byKey(_key)).width, _duoCompactSize.width - margin * 2);
    });

    testWidgets('位于 SafeArea 内时依然生效', (tester) async {
      await _pump(
        tester,
        size: _duoCompactSize,
        padding: _duoRightPadding,
        child: const SafeArea(
          child: DuoBarInset(child: SizedBox.expand(key: _key)),
        ),
      );
      // SafeArea 已让开 84 的竖栏，再按 Body 边距内缩
      expect(tester.getSize(find.byKey(_key)).width, _duoCompactSize.width - _duoRightPadding.right - margin * 2);
    });

    testWidgets('位于 RightBarInsetPadding 内时与 Body 左右对齐', (tester) async {
      await _pump(
        tester,
        size: _duoExpandedSize,
        padding: _duoRightPadding,
        child: const RightBarInsetPadding(
          child: DuoBarInset(child: SizedBox.expand(key: _key)),
        ),
      );
      final rect = tester.getRect(find.byKey(_key));
      final bodyWidth = _duoExpandedSize.width - _duoRightPadding.right;
      expect(rect.width, bodyWidth - margin * 2);
      // 相对可用区（去掉竖栏）左右间距相等
      expect(rect.left, margin);
      expect(bodyWidth - rect.right, margin);
    });

    testWidgets('嵌套使用时只内缩一次', (tester) async {
      await _pump(
        tester,
        size: _duoCompactSize,
        padding: _duoRightPadding,
        child: const DuoBarInset(
          child: DuoBarInset(child: SizedBox.expand(key: _key)),
        ),
      );
      expect(tester.getSize(find.byKey(_key)).width, _duoCompactSize.width - margin * 2);
    });

    testWidgets('状态栏在顶部（Case 3）时维持全宽', (tester) async {
      await _pump(
        tester,
        size: const Size(900, 678),
        padding: const EdgeInsets.only(top: 44),
        child: const DuoBarInset(child: SizedBox.expand(key: _key)),
      );
      expect(tester.getSize(find.byKey(_key)).width, 900);
    });

    testWidgets('普通安卓 / 苹果手机维持全宽', (tester) async {
      await _pump(
        tester,
        size: const Size(390, 844),
        padding: const EdgeInsets.only(top: 47, bottom: 34),
        child: const DuoBarInset(child: SizedBox.expand(key: _key)),
      );
      expect(tester.getSize(find.byKey(_key)).width, 390);
    });
  });
}

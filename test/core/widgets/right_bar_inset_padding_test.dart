import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:iphone_duo/iphone_duo.dart';
import 'package:qingqinglife/core/widgets/right_bar_inset_padding.dart';

const _duoSize = Size(466, 678);
const _duoPadding = EdgeInsets.only(right: 84);

/// 按指定屏幕尺寸与侧边安全区渲染 [child]。
Future<void> _pump(WidgetTester tester, {required Size size, required EdgeInsets padding, required Widget child}) async {
  tester.view.devicePixelRatio = 1.0;
  tester.view.physicalSize = size;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(
    MediaQuery(
      data: MediaQueryData(size: size, viewPadding: padding, padding: padding),
      child: Directionality(textDirection: TextDirection.ltr, child: child),
    ),
  );
}

void main() {
  testWidgets('外层已有 SafeArea：SafeArea 让开竖栏，组件自身不重复缩进', (tester) async {
    await _pump(
      tester,
      size: _duoSize,
      padding: _duoPadding,
      child: const SafeArea(
        child: RightBarInsetPadding(child: SizedBox.expand(key: ValueKey('child'))),
      ),
    );
    // 只让开一次 84，不叠加
    expect(tester.getSize(find.byKey(const ValueKey('child'))).width, 466 - 84);
  });

  testWidgets('无 SafeArea 包裹时组件自己让位', (tester) async {
    await _pump(
      tester,
      size: _duoSize,
      padding: _duoPadding,
      child: const RightBarInsetPadding(child: SizedBox.expand(key: ValueKey('plain'))),
    );
    // 组件按剩余侧边安全区自行让开
    expect(tester.getSize(find.byKey(const ValueKey('plain'))).width, 466 - 84);
  });

  testWidgets('普通机型：完全不让位', (tester) async {
    await _pump(
      tester,
      size: const Size(390, 844),
      padding: EdgeInsets.zero,
      child: const SafeArea(
        child: RightBarInsetPadding(child: SizedBox.expand(key: ValueKey('phone'))),
      ),
    );
    expect(tester.getSize(find.byKey(const ValueKey('phone'))).width, 390);
  });

  testWidgets('Tab 外壳结构：组件让位后内层 SafeArea 不再缩进', (tester) async {
    // 对应 MainShell：RightBarInsetPadding 包住整个 Tab 导航树
    await _pump(
      tester,
      size: _duoSize,
      padding: _duoPadding,
      child: const RightBarInsetPadding(
        child: SafeArea(child: SizedBox.expand(key: ValueKey('tab'))),
      ),
    );
    expect(tester.getSize(find.byKey(const ValueKey('tab'))).width, 466 - 84);
  });

  testWidgets('EdgeBleedArea 移除侧边安全区后，组件补上让位且嵌套只算一次', (tester) async {
    await _pump(
      tester,
      size: _duoSize,
      padding: _duoPadding,
      child: const EdgeBleedArea(
        child: RightBarInsetPadding(
          child: RightBarInsetPadding(child: SizedBox.expand(key: ValueKey('bleed'))),
        ),
      ),
    );
    expect(tester.getSize(find.byKey(const ValueKey('bleed'))).width, 466 - 84);
  });

  testWidgets('低于竖栏阈值不补让位', (tester) async {
    // 普通 iPhone 横屏灵动岛一侧约 59–62pt，低于 72 的竖栏阈值
    await _pump(
      tester,
      size: const Size(844, 390),
      padding: const EdgeInsets.only(right: 60),
      child: const EdgeBleedArea(
        child: RightBarInsetPadding(child: SizedBox.expand(key: ValueKey('landscape'))),
      ),
    );
    expect(tester.getSize(find.byKey(const ValueKey('landscape'))).width, 844);
  });

  testWidgets('insetOf 在页面级（未让位）返回真实竖栏宽度', (tester) async {
    final insets = <double>[];
    await _pump(
      tester,
      size: _duoSize,
      padding: _duoPadding,
      child: Builder(
        builder: (context) {
          insets.add(RightBarInsetPadding.insetOf(context));
          return const SizedBox.shrink();
        },
      ),
    );
    expect(insets.single, 84);
  });

  testWidgets('insetOf 在 SafeArea 内为 0，页面不会手动再让一次', (tester) async {
    final insets = <double>[];
    await _pump(
      tester,
      size: _duoSize,
      padding: _duoPadding,
      child: SafeArea(
        child: Builder(
          builder: (context) {
            insets.add(RightBarInsetPadding.insetOf(context));
            return const SizedBox.shrink();
          },
        ),
      ),
    );
    expect(insets.single, 0, reason: 'SafeArea 已让开竖栏，页面不应再叠加');
  });

  testWidgets('insetOf 在让位外壳内为 0，在外层为真实竖栏宽度', (tester) async {
    final outer = <double>[];
    final inner = <double>[];

    await _pump(
      tester,
      size: _duoSize,
      padding: _duoPadding,
      child: EdgeBleedArea(
        child: Builder(
          builder: (context) {
            outer.add(RightBarInsetPadding.insetOf(context));
            return RightBarInsetPadding(
              child: Builder(
                builder: (context) {
                  inner.add(RightBarInsetPadding.insetOf(context));
                  return const SizedBox.shrink();
                },
              ),
            );
          },
        ),
      ),
    );

    expect(outer.single, 84, reason: '未让位时返回真实竖栏宽度');
    expect(inner.single, 0, reason: '已让位后不再重复');
  });
}

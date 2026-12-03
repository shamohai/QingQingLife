import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qingqinglife/core/widgets/right_bar_inset_padding.dart';

/// 底部操作栏让位规范的可执行契约。
///
/// 项目统一写法（新增底栏请照此结构，不要自己读屏幕宽度算按钮尺寸）：
///
/// ```dart
/// Container(
///   color: Colors.white,
///   child: RightBarInsetPadding(         // 竖栏只在这里让开一次
///     child: SafeArea(                   // 内层只处理上下，右侧 padding 已被移除
///       top: false,
///       bottom: true,
///       child: Padding(
///         padding: const EdgeInsets.fromLTRB(30, 14, 30, 14),
///         child: SizedBox(height: 51, child: /* width: double.infinity 的按钮 */),
///       ),
///     ),
///   ),
/// )
/// ```
///
/// 反例（曾导致线上按钮被挤窄、不居中）：先用 `Positioned(right: rightInset)`
/// 或 `Padding(right: rightInset)` 压缩宽度，内层 `SafeArea` 又按同一竖栏让一次，
/// 可用宽度变成「整屏宽 − 2 × 竖栏宽」，居中点左移半个竖栏宽。
const _duoSize = Size(466, 678);
const _duoPadding = EdgeInsets.only(right: 84);
const _phoneSize = Size(390, 844);

const _btnKey = ValueKey('bottom-bar-cta');

/// 项目标准底栏结构：外层让位一次，按钮全宽 + 对称水平留白。
Widget _standardBottomBar() {
  return Container(
    color: Colors.white,
    child: RightBarInsetPadding(
      child: SafeArea(
        top: false,
        bottom: true,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(30, 14, 30, 14),
          child: SizedBox(
            height: 51,
            child: Container(key: _btnKey, width: double.infinity, color: const Color(0xFF213775)),
          ),
        ),
      ),
    ),
  );
}

Future<void> _pump(WidgetTester tester, {required Size size, required EdgeInsets padding, required Widget child}) async {
  tester.view.devicePixelRatio = 1.0;
  tester.view.physicalSize = size;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(
    MediaQuery(
      data: MediaQueryData(size: size, viewPadding: padding, padding: padding),
      child: Directionality(
        textDirection: TextDirection.ltr,
        child: Align(alignment: Alignment.bottomCenter, child: child),
      ),
    ),
  );
}

void main() {
  testWidgets('iPhone Duo 合上：按钮在竖栏左侧的可用宽度内左右留白相等', (tester) async {
    await _pump(tester, size: _duoSize, padding: _duoPadding, child: _standardBottomBar());

    final btn = tester.getRect(find.byKey(_btnKey));
    const available = 466.0 - 84.0;

    expect(btn.width, closeTo(available - 60, 0.01), reason: '按钮宽 = 可用宽度 − 左右各 30');
    expect(btn.left, closeTo(30, 0.01), reason: '左侧留白 30');
    expect(available - btn.right, closeTo(30, 0.01), reason: '右侧留白 30，不得被竖栏二次让位挤窄');
  });

  testWidgets('普通手机：完全不让位，按钮同样左右留白相等', (tester) async {
    await _pump(tester, size: _phoneSize, padding: EdgeInsets.zero, child: _standardBottomBar());

    final btn = tester.getRect(find.byKey(_btnKey));

    expect(btn.width, closeTo(390.0 - 60, 0.01));
    expect(btn.left, closeTo(30, 0.01));
    expect(390.0 - btn.right, closeTo(30, 0.01));
  });

  testWidgets('外层已有 SafeArea 时，底栏按钮不会被让位两次', (tester) async {
    // 对应页面 body 已整体让位、底栏又包了一层的情况：两次让位必须等价于一次
    await _pump(
      tester,
      size: _duoSize,
      padding: _duoPadding,
      child: SafeArea(child: _standardBottomBar()),
    );

    final btn = tester.getRect(find.byKey(_btnKey));
    const available = 466.0 - 84.0;

    expect(btn.width, closeTo(available - 60, 0.01), reason: '嵌套让位只生效一次');
    expect(btn.left, closeTo(30, 0.01));
    expect(available - btn.right, closeTo(30, 0.01));
  });
}

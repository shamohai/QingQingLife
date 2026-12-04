import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qingqinglife/core/widgets/right_bar_inset_padding.dart';

/// 底部操作栏让位规范的可执行契约。
///
/// 项目统一写法（新增底栏请照此结构）：
///
/// ```dart
/// RightBarInsetPadding(                  // ① 让位壳必须在最外层
///   child: Container(
///     color: Colors.white,               // ② 背景在壳内，才会一起止于竖栏左侧
///     child: SafeArea(                   // ③ 只处理上下，右侧 padding 已被移除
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
/// 两个必须守住的位置：
///
/// - **让位壳在外、背景在内**。`Scaffold.bottomNavigationBar` 拿到的是整屏宽的紧约束，
///   若 `Container` 在壳外，白色背景会一路铺进右侧竖栏（按钮却是让开的，看起来像"伸进侧边栏"）。
/// - **按钮不自行读取屏幕宽度**。手算 `MediaQuery.sizeOf(context).width - 60 - rightInset`
///   在嵌套让位的容器里必然算错。
const _duoSize = Size(466, 678);
const _duoInset = 84.0;
const _phoneSize = Size(390, 844);

const _barKey = ValueKey('bottom-bar');
const _btnKey = ValueKey('bottom-bar-cta');

/// 项目标准底栏结构：让位壳在最外，背景在壳内，按钮全宽 + 对称水平留白。
Widget _standardBottomBar() {
  return RightBarInsetPadding(
    child: Container(
      key: _barKey,
      color: Colors.white,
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

/// 按 iPhone Duo / 普通手机的窗口尺寸与侧边安全区渲染一个真实 Scaffold。
Future<void> _pumpScaffold(WidgetTester tester, {required Size size, required double rightInset, required Widget bottomBar}) async {
  tester.view.devicePixelRatio = 1.0;
  tester.view.physicalSize = size;
  tester.view.padding = FakeViewPadding(right: rightInset * tester.view.devicePixelRatio);
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  addTearDown(tester.view.resetPadding);
  await tester.pumpWidget(MaterialApp(home: Scaffold(bottomNavigationBar: bottomBar)));
}

void main() {
  testWidgets('iPhone Duo 合上：底栏背景与按钮都止于竖栏左侧', (tester) async {
    await _pumpScaffold(tester, size: _duoSize, rightInset: _duoInset, bottomBar: _standardBottomBar());

    const available = 466.0 - _duoInset;
    final bar = tester.getRect(find.byKey(_barKey));
    final btn = tester.getRect(find.byKey(_btnKey));

    expect(bar.right, closeTo(available, 0.01), reason: '白色底栏背景不得铺进竖栏');
    expect(bar.left, closeTo(0, 0.01));
    expect(btn.width, closeTo(available - 60, 0.01), reason: '按钮宽 = 可用宽度 − 左右各 30');
    expect(btn.left, closeTo(30, 0.01));
    expect(available - btn.right, closeTo(30, 0.01), reason: '右侧留白 30，不得被二次让位挤窄');
  });

  testWidgets('普通手机：完全不让位，底栏与按钮都撑满', (tester) async {
    await _pumpScaffold(tester, size: _phoneSize, rightInset: 0, bottomBar: _standardBottomBar());

    final bar = tester.getRect(find.byKey(_barKey));
    final btn = tester.getRect(find.byKey(_btnKey));

    expect(bar.width, closeTo(390, 0.01));
    expect(btn.width, closeTo(390 - 60, 0.01));
    expect(btn.left, closeTo(30, 0.01));
    expect(390 - btn.right, closeTo(30, 0.01));
  });

  testWidgets('外层已让位时，底栏不会让两次', (tester) async {
    await _pumpScaffold(
      tester,
      size: _duoSize,
      rightInset: _duoInset,
      bottomBar: SafeArea(child: _standardBottomBar()),
    );

    const available = 466.0 - _duoInset;
    final btn = tester.getRect(find.byKey(_btnKey));

    expect(btn.width, closeTo(available - 60, 0.01), reason: '嵌套让位只生效一次');
    expect(btn.left, closeTo(30, 0.01));
    expect(available - btn.right, closeTo(30, 0.01));
  });
}

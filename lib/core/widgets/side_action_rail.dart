import 'package:flutter/material.dart';

import '../../app/theme/app_breakpoints.dart';
import '../platform/duo_layout_channel.dart';

/// 右侧竖栏中的一个操作按钮。
class SideRailAction {
  const SideRailAction({required this.icon, required this.tooltip, required this.onTap});

  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;
}

/// 右侧操作列：iPhone Duo 合上时，把页面的返回、分享等常用按钮放进右侧竖栏。
///
/// - 只在右侧竖栏存在时显示（[AppBreakpoints.sideBarInset] > 0），否则不占位。
/// - 顶部从原生读取的竖栏占用底边开始排列，不写死高度。
/// - 必须作为 [Stack] 的直接子组件使用（内部为 [Positioned]）。
class SideActionRail extends StatefulWidget {
  const SideActionRail({super.key, required this.actions});

  final List<SideRailAction> actions;

  static const double buttonSize = 36;
  static const double _gap = 8;
  static const double _topPadding = 4;

  /// 原生未给出竖栏底边（读取失败或 iOS 27.1 以下）时的回退值：手册实测摄像头 + 状态栏占用约 174pt
  static const double fallbackRailTop = 174;

  @override
  State<SideActionRail> createState() => _SideActionRailState();
}

class _SideActionRailState extends State<SideActionRail> {
  double _railTop = SideActionRail.fallbackRailTop;
  double? _lastInset;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final inset = AppBreakpoints.sideBarInset(context, right: true);
    // 只在竖栏出现或变化时重新读取原生占用区域
    if (inset != _lastInset) {
      _lastInset = inset;
      if (inset > 0) _refreshRailTop();
    }
  }

  Future<void> _refreshRailTop() async {
    final top = await DuoLayoutChannel.railTop();
    if (mounted) setState(() => _railTop = top > 0 ? top : SideActionRail.fallbackRailTop);
  }

  @override
  Widget build(BuildContext context) {
    final inset = AppBreakpoints.sideBarInset(context, right: true);
    if (inset == 0) return const SizedBox.shrink();

    return Positioned(
      top: _railTop + SideActionRail._topPadding,
      right: 0,
      width: inset,
      child: Column(
        children: [
          for (int i = 0; i < widget.actions.length; i++) ...[if (i > 0) const SizedBox(height: SideActionRail._gap), _RailButton(action: widget.actions[i])],
        ],
      ),
    );
  }
}

class _RailButton extends StatelessWidget {
  const _RailButton({required this.action});

  final SideRailAction action;

  @override
  Widget build(BuildContext context) {
    // 与 HeroSection 的圆形按钮保持一致的样式
    return Material(
      color: const Color(0x4D000000),
      shape: const CircleBorder(),
      clipBehavior: Clip.antiAlias,
      child: IconButton(
        tooltip: action.tooltip,
        onPressed: action.onTap,
        icon: Icon(action.icon, color: Colors.white, size: 20),
        constraints: const BoxConstraints.tightFor(width: SideActionRail.buttonSize, height: SideActionRail.buttonSize),
        padding: EdgeInsets.zero,
      ),
    );
  }
}

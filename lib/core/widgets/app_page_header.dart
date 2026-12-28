import 'package:flutter/material.dart';
import 'package:iphone_duo/iphone_duo.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_text_styles.dart';
import 'duo_bar_inset.dart';

/// Shared page header with independently configurable left, center, and right
/// content. Set [safeAreaTop] when using it directly as a [Scaffold.appBar].
class AppPageHeader extends StatelessWidget implements PreferredSizeWidget {
  const AppPageHeader({
    this.title,
    this.onBack,
    this.left,
    this.center,
    this.right,
    this.titleStyle = AppTextStyles.headlineSmall,
    this.iconColor = AppColors.onSurface,
    this.backgroundColor,
    this.backIcon = Icons.arrow_back_ios_new,
    this.iconSize = 22,
    this.height = 44,
    this.leadingWidth = 44,
    this.titleSpacing = 0,
    this.centerAlignment = Alignment.centerLeft,
    this.centerTitle = false,
    this.safeAreaTop = false,
    this.topGap = 0,
    super.key,
  }) : assert(height >= 44),
       assert(leadingWidth >= 44),
       assert(topGap >= 0),
       assert(center == null || title == null);

  final String? title;
  final VoidCallback? onBack;
  final Widget? left;
  final Widget? center;
  final Widget? right;
  final TextStyle titleStyle;
  final Color iconColor;
  final Color? backgroundColor;
  final IconData backIcon;
  final double iconSize;
  final double height;
  final double leadingWidth;
  final double titleSpacing;
  final AlignmentGeometry centerAlignment;
  final bool centerTitle;
  final bool safeAreaTop;

  /// 头部与状态栏之间的顶部间距（页面级标准为 AppSpacing.pageTopGap）。
  /// 作为 Scaffold.appBar 使用（safeAreaTop）时保持 0。
  final double topGap;

  @override
  Size get preferredSize => Size.fromHeight(height);

  @override
  Widget build(BuildContext context) {
    // iphone_duo 官方约定：状态栏在侧边（iPhone Duo 合上 / 横置展开）时，返回按钮属于
    // 竖栏操作列（由 WindowRailButtons 统一提供），顶部栏只保留标题与横向栏文字按钮
    final leading = left ?? (SideToolbar.show(context) ? null : _buildBackButton(context));
    final centerContent = center ?? _buildTitle();
    final trailing = right ?? (centerTitle && leading != null ? SizedBox(width: leadingWidth, height: height) : null);

    final row = SizedBox(
      height: height,
      // 右侧竖栏由 SafeArea 让开；内容再按页面 Body 边距内缩，与正文左右对齐
      child: SafeArea(
        top: false,
        bottom: false,
        child: DuoBarInset(
          child: Row(
            children: [
              ?leading,
              Expanded(
                child: Padding(
                  padding: EdgeInsets.only(left: titleSpacing),
                  child: Align(alignment: centerTitle ? Alignment.center : centerAlignment, child: centerContent ?? const SizedBox.shrink()),
                ),
              ),
              ?trailing,
            ],
          ),
        ),
      ),
    );

    if (safeAreaTop) {
      final topInset = MediaQuery.viewPaddingOf(context).top;
      return Container(
        color: backgroundColor,
        child: Padding(
          padding: EdgeInsets.only(top: topInset),
          child: row,
        ),
      );
    }
    final content = Container(height: height, color: backgroundColor, child: row);
    if (topGap == 0) return content;
    return Padding(
      padding: EdgeInsets.only(top: topGap),
      child: content,
    );
  }

  Widget? _buildBackButton(BuildContext context) {
    if (onBack == null) return null;
    return SizedBox(
      width: leadingWidth,
      height: height,
      child: IconButton(
        icon: Icon(backIcon, color: iconColor, size: iconSize),
        onPressed: onBack,
        padding: EdgeInsets.zero,
        constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
        tooltip: MaterialLocalizations.of(context).backButtonTooltip,
      ),
    );
  }

  Widget? _buildTitle() {
    if (title == null) return null;
    return Text(title!, maxLines: 1, overflow: TextOverflow.ellipsis, style: titleStyle);
  }
}

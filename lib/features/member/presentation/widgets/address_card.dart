import 'package:flutter/material.dart';

import '../../domain/repositories/member_repository.dart';
import '../../../../app/theme/app_colors.dart';

/// 收货地址卡片（「收货地址」列表页）
///
/// 展示：姓名 + 手机号 / 省市区 / 详细地址 / 编辑入口 / 默认地址选择 / 删除入口。
/// 默认（选中）状态：1.5px 蓝色描边 + 蓝色勾选圆点；未选中：灰色圆环。
class AddressCard extends StatelessWidget {
  const AddressCard({
    super.key,
    required this.address,
    this.selected,
    this.onTap,
    this.onSetDefault,
    this.onEdit,
    this.onDelete,
    this.backgroundColor = Colors.white,
  });

  final MemberAddress address;

  /// 卡片背景色（地址选择弹层使用浅色背景，管理页保持白色）
  final Color backgroundColor;

  /// 选择态（地址选择弹层使用）；为 null 时按默认地址高亮（管理页原有行为）
  final bool? selected;

  /// 整卡点击（地址选择弹层用于选中地址）
  final VoidCallback? onTap;

  /// 设为默认地址（当前已是默认地址时传 null）
  final VoidCallback? onSetDefault;

  /// 编辑地址
  final VoidCallback? onEdit;

  /// 删除地址
  final VoidCallback? onDelete;

  /// 卡片高度（设计稿 139，字号与行间距收紧后为 122）
  static const double height = 122;

  static const Color _defaultColor = AppColors.serviceProjectBlue;
  static const Color _grayColor = Color(0xFF8E8E93);
  static const Color _labelColor = Color(0xFF171717);
  static const Color _dividerColor = Color(0xFFDDE2EA);

  @override
  Widget build(BuildContext context) {
    final highlighted = selected ?? address.isDefault;
    final card = Container(
      height: height,
      decoration: BoxDecoration(color: backgroundColor, borderRadius: BorderRadius.circular(6)),
      // 选中态描边画在前景：与设计稿一致，两种状态内容布局完全相同（描边不挤压内容）
      foregroundDecoration: highlighted
          ? BoxDecoration(
              borderRadius: BorderRadius.circular(6),
              border: Border.all(color: _defaultColor, width: 1.5),
            )
          : null,
      child: Stack(
        children: [
          // 姓名 + 手机号
          Positioned(
            left: 8.5,
            top: 8,
            child: Row(
              // 按文字基线对齐：中文字形与数字字形所属字体不同，居中对齐会让手机号视觉上偏上
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Text(
                  address.name,
                  style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: AppColors.addressNameColor, height: 1.2),
                ),
                const SizedBox(width: 6),
                Text(address.phone, style: const TextStyle(fontSize: 17, color: AppColors.addressNameColor, height: 1.2)),
              ],
            ),
          ),
          // 省市区
          Positioned(
            left: 8.5,
            top: 37,
            child: Text('${address.province} ${address.city} ${address.district}', style: const TextStyle(fontSize: 16, color: Colors.black, height: 1.2)),
          ),
          // 详细地址
          Positioned(
            left: 8.5,
            top: 64,
            child: Text(address.detail, style: const TextStyle(fontSize: 14, color: Colors.black, height: 1.2)),
          ),
          // 编辑
          Positioned(
            right: 8.4,
            top: 26,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: onEdit,
              child: const Padding(
                padding: EdgeInsets.all(10),
                child: Icon(Icons.edit_square, size: 16.5, color: _grayColor),
              ),
            ),
          ),
          // 分割线
          const Positioned(
            left: 8.5,
            right: 8.9,
            top: 88,
            child: SizedBox(height: 1, child: ColoredBox(color: _dividerColor)),
          ),
          // 底部行：默认地址 + 删除
          Positioned(
            left: 8,
            right: 18.5,
            top: 89,
            height: 33,
            child: Row(
              children: [
                // 默认地址（设为默认）
                GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: onSetDefault,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _buildDefaultIndicator(),
                      const SizedBox(width: 6.1),
                      const Padding(
                        padding: EdgeInsets.only(top: 4),
                        child: Text('默认地址', style: TextStyle(fontSize: 14, color: _labelColor, height: 1.2)),
                      ),
                    ],
                  ),
                ),
                const Spacer(),
                // 删除（右组在设计稿中略低于圆心，约 +1.5）
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: onDelete,
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.delete_outline, size: 22, color: _grayColor),
                        SizedBox(width: 0.5),
                        Padding(
                          padding: EdgeInsets.only(top: 2),
                          child: Text('删除', style: TextStyle(fontSize: 14, color: _grayColor, height: 1.2)),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
    if (onTap == null) return card;
    return GestureDetector(behavior: HitTestBehavior.opaque, onTap: onTap, child: card);
  }

  /// 默认地址指示圆点：选中为蓝色实心 + 白色对勾；未选中为灰色圆环
  Widget _buildDefaultIndicator() {
    return Container(
      width: 19,
      height: 19,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: address.isDefault ? _defaultColor : Colors.white,
        shape: BoxShape.circle,
        border: address.isDefault ? null : Border.all(color: _grayColor),
      ),
      child: address.isDefault ? const Icon(Icons.check, size: 12, color: Colors.white) : null,
    );
  }
}

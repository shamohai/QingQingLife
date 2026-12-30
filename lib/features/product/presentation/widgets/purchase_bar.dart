import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_text_styles.dart';
import '../../../../core/widgets/app_image.dart';

const _blue = AppColors.serviceTabActive;

TextStyle _t(double size, {Color color = Colors.black, FontWeight weight = FontWeight.w400, double height = 1.4}) =>
    AppTextStyles.bodyMedium.copyWith(fontSize: size, color: color, fontWeight: weight, height: height);

class PurchaseBar extends StatelessWidget {
  final VoidCallback onHome, onService, onCart, onAdd, onBuy;

  /// 是否显示购物车入口与“加入购物车”按钮（仅畅销产品）
  final bool showCart;
  const PurchaseBar({super.key, required this.onHome, required this.onService, required this.onCart, required this.onAdd, required this.onBuy, this.showCart = true});
  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: const BoxDecoration(
      color: Colors.white,
      boxShadow: [BoxShadow(color: Color(0x1A000000), blurRadius: 4, offset: Offset(0, -2))],
    ),
    child: SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16.5),
        child: Row(
          children: [
            _Nav(label: '首页', icon: const Icon(CupertinoIcons.house, size: 24), onTap: onHome),
            _Nav(label: '客服', icon: const Icon(CupertinoIcons.headphones, size: 24), onTap: onService),
            if (showCart)
              _Nav(
                label: '购物车',
                icon: const AppNetworkImage(url: 'assets/images/product/detail-cart.png', width: 25, height: 24),
                onTap: onCart,
              ),
            const SizedBox(width: 12),
            Expanded(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(100),
                child: Row(
                  children: [
                    if (showCart)
                      Expanded(
                        flex: 130,
                        child: _Cta(label: '加入购物车', color: _blue, onTap: onAdd),
                      ),
                    Expanded(
                      flex: 112,
                      child: _Cta(label: '立即购买', color: _blue, onTap: onBuy),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class _Nav extends StatelessWidget {
  final String label;
  final Widget icon;
  final VoidCallback onTap;
  const _Nav({required this.label, required this.icon, required this.onTap});
  @override
  Widget build(BuildContext c) => SizedBox(
    width: 44,
    child: InkWell(
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          icon,
          const SizedBox(height: 8),
          Text(label, style: _t(14, weight: FontWeight.w500)),
        ],
      ),
    ),
  );
}

class _Cta extends StatelessWidget {
  final String label;
  final Color color;
  final VoidCallback onTap;
  const _Cta({required this.label, required this.color, required this.onTap});
  @override
  Widget build(BuildContext c) => Material(
    color: label == '立即购买' ? color : color.withValues(alpha: .1),
    child: InkWell(
      onTap: onTap,
      child: SizedBox(
        height: 47,
        child: LayoutBuilder(
          builder: (context, constraints) => Center(
            child: Text(
              label,
              maxLines: 1,
              style: _t(
                constraints.maxWidth < 90
                    ? 14
                    : constraints.maxWidth < 105
                    ? 16
                    : 18,
                color: label == '立即购买' ? Colors.white : color,
                weight: FontWeight.w500,
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

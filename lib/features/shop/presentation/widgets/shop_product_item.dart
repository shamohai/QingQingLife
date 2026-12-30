import 'package:flutter/material.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../core/utils/money.dart';
import '../../domain/models/shop_catalog.dart';

/// 特色商城商品行：左侧商品图 + 右侧「自营」标签/标题/价格/加购按钮
class ShopProductItem extends StatelessWidget {
  const ShopProductItem({super.key, required this.product, required this.scale, required this.onAddTap});

  final ShopProduct product;
  final double scale;
  final VoidCallback onAddTap;

  @override
  Widget build(BuildContext context) {
    final imageSize = 112 * scale;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(8 * scale),
          child: Image.asset(product.imageAsset, width: imageSize, height: imageSize, fit: BoxFit.cover),
        ),
        SizedBox(width: 10 * scale),
        Expanded(
          child: SizedBox(
            height: imageSize,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text.rich(
                  TextSpan(
                    children: [
                      if (product.isSelfOperated)
                        WidgetSpan(
                          alignment: PlaceholderAlignment.middle,
                          child: Container(
                            margin: EdgeInsets.only(right: 4 * scale),
                            padding: EdgeInsets.symmetric(horizontal: 3 * scale, vertical: 1 * scale),
                            decoration: BoxDecoration(color: AppColors.primary, borderRadius: BorderRadius.circular(2 * scale)),
                            child: Text(
                              '自营',
                              style: TextStyle(color: Colors.white, fontSize: 10 * scale, height: 1),
                            ),
                          ),
                        ),
                      TextSpan(
                        text: product.title,
                        style: TextStyle(color: Colors.black, fontSize: 16 * scale, height: 1.3, fontWeight: FontWeight.w400),
                      ),
                    ],
                  ),
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Text(
                      Money.formatCentsWhole(product.priceCents),
                      style: TextStyle(color: AppColors.serviceButtonRed, fontSize: 20 * scale, fontWeight: FontWeight.w500, height: 1),
                    ),
                    GestureDetector(
                      onTap: onAddTap,
                      behavior: HitTestBehavior.opaque,
                      child: Container(
                        width: 24 * scale,
                        height: 24 * scale,
                        decoration: BoxDecoration(color: AppColors.serviceButtonRed, shape: BoxShape.circle),
                        alignment: Alignment.center,
                        child: Icon(Icons.add, color: Colors.white, size: 18 * scale),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

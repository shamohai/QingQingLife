import 'package:flutter/material.dart';
import 'package:iphone_duo/iphone_duo.dart';

import '../../../../../app/theme/app_breakpoints.dart';
import '../../../../../core/widgets/app_image.dart';
import '../../data/models/points_product_model.dart';
import '../../../../../app/theme/app_colors.dart';

class PointsHotProductCard extends StatelessWidget {
  final PointsProduct product;
  final VoidCallback? onTap;

  const PointsHotProductCard({super.key, required this.product, this.onTap});

  /// 名称区域高度：3 行 × 12sp × 1.5，随系统字体缩放，避免大字体下被裁切
  static double _nameAreaHeight(TextScaler scaler) => scaler.scale(12) * 1.5 * 3;

  @override
  Widget build(BuildContext context) {
    final scaler = MediaQuery.textScalerOf(context);
    final isExpanded = TwoPane.fits(context);
    final isWideSlab = context.isWideSlabPhone;
    final cardWidth = isExpanded ? 130.0 : (isWideSlab ? 112.0 : 100.0);
    final imageHeight = isExpanded ? 130.0 : (isWideSlab ? 112.0 : 100.0);

    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: cardWidth,
        color: Colors.transparent,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            // 图片：正方形且有 5dp 缩放圆角
            ClipRRect(
              borderRadius: BorderRadius.circular(5),
              child: SizedBox(
                width: cardWidth,
                height: imageHeight,
                child: AppNetworkImage(url: product.imageUrl, width: cardWidth, height: imageHeight, fit: BoxFit.cover),
              ),
            ),
            const SizedBox(height: 5),
            // 名称：宽度，高度按 3 行设计
            SizedBox(
              width: cardWidth,
              height: _nameAreaHeight(scaler),
              child: Text(
                product.name,
                style: const TextStyle(fontSize: 12, color: Color(0xFF000000), fontWeight: FontWeight.w500, height: 1.5),
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            SizedBox(
              width: cardWidth,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  // 左侧：积分数值。积分最大可能为 5 位数（如 20000），宽度不足时自动等比缩小，避免出现省略号
                  Expanded(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        '${product.points}积分',
                        style: const TextStyle(fontSize: 13, color: AppColors.serviceButtonRed, fontWeight: FontWeight.bold),
                        maxLines: 1,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:iphone_duo/iphone_duo.dart';

import '../../../../app/theme/app_breakpoints.dart';
import '../../../../app/theme/app_text_styles.dart';
import '../../../../core/widgets/app_image.dart';
import '../../../points/mall/data/models/get_recommend_product_list_model.dart';
import '../../../../core/utils/money.dart';
import '../../../../app/theme/app_colors.dart';

/// 首页热卖商品卡片（compact 模式，95px 宽；阔直板 112px 宽；iPhone Duo / 折叠屏展开时 130px 宽）
/// 数据源：CreditMallProduct（推荐位接口）
///
/// 高度不写死：由内容自然撑开，字体缩放（大字体）时不会被裁切或溢出。
/// 外层需提供宽松的纵向空间（如 IntrinsicHeight / 无固定高度的 Row）。
class HomeCreditProductCard extends StatelessWidget {
  final CreditMallProduct product;

  const HomeCreditProductCard({super.key, required this.product});

  @override
  Widget build(BuildContext context) {
    final isExpanded = TwoPane.fits(context);
    final isWideSlab = context.isWideSlabPhone;
    final cardWidth = isExpanded ? 130.0 : (isWideSlab ? 112.0 : 95.0);
    final imageHeight = isExpanded ? 130.0 : (isWideSlab ? 112.0 : 95.0);
    // memCache 单位 is 物理像素，需按设备像素比换算，否则高分屏上图片会被放大发糊
    final dpr = MediaQuery.devicePixelRatioOf(context);

    return SizedBox(
      width: cardWidth,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          // 商品图片
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: AppNetworkImage(
              url: product.imgUrl,
              width: cardWidth,
              height: imageHeight,
              fit: BoxFit.cover,
              memCacheWidth: (cardWidth * dpr).round(),
              memCacheHeight: (imageHeight * dpr).round(),
            ),
          ),
          const SizedBox(height: 6),
          // 商品名称：固定 3 行高度（随字体缩放），不显示"自营"标签
          SizedBox(
            height: MediaQuery.textScalerOf(context).scale(12) * 1.33 * 3,
            child: Text(product.productName, style: AppTextStyles.bodySmall.copyWith(fontSize: 12), maxLines: 3, overflow: TextOverflow.ellipsis),
          ),
          const SizedBox(height: 4),
          // 价格 + 右侧购物车图标
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // 第一行：积分价 creditPrice（宽度不足时等比缩小，避免横向溢出）
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            '${product.creditPrice}',
                            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Color(0xFFFF2121)),
                          ),
                          const SizedBox(width: 2),
                          const Text('积分', style: TextStyle(fontSize: 10, color: Color(0xFFFF2121))),
                        ],
                      ),
                    ),
                    // 第二行：市场价 marketPrice（划线）
                    Text(
                      Money.formatYuan(product.marketPrice),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 9,
                        color: Color(0xFF8E8E93),
                        decoration: TextDecoration.lineThrough,
                        // 删除线单独加深、加粗，保证在暗色主题下清晰可见
                        decorationColor: Color(0xFF3A3A3C),
                        decorationThickness: 2,
                      ),
                    ),
                  ],
                ),
              ),
              // 右侧：红色购物车图标 #FF2105
              const Icon(Icons.shopping_cart_outlined, size: 20, color: AppColors.serviceButtonRed),
            ],
          ),
        ],
      ),
    );
  }
}

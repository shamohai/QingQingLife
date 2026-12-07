import 'package:flutter/material.dart';

import '../../../../../core/widgets/app_image.dart';
import '../../data/models/get_credit_product_list_model.dart';
import '../../../../../app/theme/app_colors.dart';

/// 全部商品网格中的商品卡片
///
/// 图片正方形，名称最多两行截断，底部为积分价格 + 兑换按钮。
/// 卡片宽度随屏幕自适应（由 SliverGrid childAspectRatio 控制）。
class AllProductCard extends StatelessWidget {
  final CreditProductItem item;
  final VoidCallback? onTap;

  const AllProductCard({super.key, required this.item, this.onTap});

  @override
  Widget build(BuildContext context) {
    final isService = item.isService;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 商品图片：正方形，顶部圆角与卡片一致
            ClipRRect(
              borderRadius: const BorderRadius.vertical(top: Radius.circular(14)),
              child: AspectRatio(
                aspectRatio: 1.0,
                child: AppNetworkImage(url: item.imgUrl, fit: BoxFit.cover, radius: 0),
              ),
            ),
            // 名称：最多两行，动态分配剩余空间
            Expanded(
              child: Container(
                alignment: Alignment.topLeft,
                padding: const EdgeInsets.only(top: 4, left: 10, right: 10),
                child: Text(
                  item.productName,
                  style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: Color(0xFF1F2024), height: 1.3),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ),
            // 价格 + 按钮行
            Padding(
              padding: const EdgeInsets.only(left: 10, right: 10, top: 4, bottom: 4),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Flexible(
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Flexible(
                          child: Text(
                            '${item.creditPrice}',
                            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.serviceButtonRed),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const Text(
                          ' 积分',
                          style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: AppColors.serviceButtonRed),
                        ),
                      ],
                    ),
                  ),
                  SizedBox(
                    width: 50,
                    height: 24,
                    child: OutlinedButton(
                      onPressed: onTap,
                      style: OutlinedButton.styleFrom(
                        side: const BorderSide(color: AppColors.serviceButtonRed, width: 1),
                        shape: const StadiumBorder(),
                        minimumSize: Size.zero,
                        padding: EdgeInsets.zero,
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      child: Text(
                        isService ? '查看' : '兑换',
                        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w400, color: AppColors.serviceButtonRed),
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

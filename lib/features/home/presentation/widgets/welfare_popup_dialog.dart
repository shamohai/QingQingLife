import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/route_names.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../core/widgets/app_image.dart';
import '../../../member/data/models/welfare_list_model.dart';

/// 弹出“权益心意”福利对话框
Future<void> showWelfarePopupDialog(BuildContext context, List<WelfareItem> welfareList) {
  return showDialog<void>(
    context: context,
    barrierDismissible: true,
    builder: (dialogContext) => WelfarePopupDialog(welfareList: welfareList),
  );
}

class WelfarePopupDialog extends StatelessWidget {
  final List<WelfareItem> welfareList;

  const WelfarePopupDialog({super.key, required this.welfareList});

  void _onItemTap(BuildContext context, WelfareItem item) {
    Navigator.of(context).pop();
    if (item.welfareType == 2) {
      context.push(RouteNames.pointsDetail);
    } else {
      context.push(RouteNames.coupons);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      elevation: 0,
      insetPadding: const EdgeInsets.symmetric(horizontal: 32, vertical: 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // 弹窗主卡片
          Container(
            width: double.infinity,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.15),
                  blurRadius: 16,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            clipBehavior: Clip.antiAlias,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // 顶部 header 区域
                _buildHeader(),

                // 中间福利内容列表区域 (固定高度约束的可滚动列表)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 20),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(
                      minHeight: 140,
                      maxHeight: 280,
                    ),
                    child: welfareList.isEmpty
                        ? const SizedBox.shrink()
                        : ListView.separated(
                            shrinkWrap: true,
                            itemCount: welfareList.length,
                            separatorBuilder: (_, _) => const SizedBox(height: 10),
                            itemBuilder: (ctx, index) {
                              final item = welfareList[index];
                              return _buildWelfareTile(context, item);
                            },
                          ),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 20),

          // 底部 X 关闭按钮
          GestureDetector(
            onTap: () => Navigator.of(context).pop(),
            child: Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withValues(alpha: 0.9),
                border: Border.all(color: Colors.white, width: 1.5),
              ),
              child: const Icon(
                Icons.close_rounded,
                size: 20,
                color: AppColors.onSurface,
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// 顶部 header：主题蓝渐变背景与标题
  Widget _buildHeader() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 16),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFF1E52E8),
            Color(0xFF3B72FF),
          ],
        ),
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          Positioned(
            right: -10,
            top: -20,
            child: Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withValues(alpha: 0.1),
              ),
            ),
          ),
          Column(
            children: const [
              Text(
                '您的权益  我的心意',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1.2,
                ),
              ),
              SizedBox(height: 4),
              Text(
                '— 恭喜获得专属福利 —',
                style: TextStyle(
                  color: Color(0xFFFFE3B3),
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// 单个福利条目 Widget
  Widget _buildWelfareTile(BuildContext context, WelfareItem item) {
    return InkWell(
      onTap: () => _onItemTap(context, item),
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: const Color(0xFFF7F9FC),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: const Color(0xFFEBEFF5)),
        ),
        child: Row(
          children: [
            // 福利图标 / 图片
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: SizedBox(
                width: 44,
                height: 44,
                child: item.imgUrl != null && item.imgUrl!.isNotEmpty
                    ? AppNetworkImage(url: item.imgUrl!, fit: BoxFit.cover)
                    : Container(
                        color: AppColors.primary.withValues(alpha: 0.1),
                        child: Icon(
                          item.welfareType == 2 ? Icons.stars_rounded : Icons.card_giftcard_rounded,
                          color: AppColors.primary,
                          size: 26,
                        ),
                      ),
              ),
            ),
            const SizedBox(width: 12),
            // 福利标题与描述
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.welfareName.isEmpty ? (item.welfareType == 2 ? '积分奖励' : '福利卡券') : item.welfareName,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: AppColors.onSurface,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  if (item.desc != null && item.desc!.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      item.desc!,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.onSurfaceVariant,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 8),
            // 数量角标或查看按钮
            if (item.count > 0)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: AppColors.secondary.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  'x${item.count}',
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: AppColors.secondary,
                  ),
                ),
              ),
            const SizedBox(width: 4),
            const Icon(
              Icons.chevron_right_rounded,
              size: 20,
              color: AppColors.onSurfaceVariant,
            ),
          ],
        ),
      ),
    );
  }
}

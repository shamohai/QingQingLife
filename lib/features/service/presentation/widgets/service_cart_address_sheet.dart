import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_radius.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../core/widgets/adaptive_sheet_height.dart';
import '../../../../core/widgets/app_loading.dart';
import '../../../../features/member/domain/repositories/member_repository.dart';
import '../../../../features/member/presentation/providers/member_addresses_provider.dart';

/// 购酒享服务地址选择底部面板
///
/// 高度随地址数量自适应，可见内容区最小占屏幕高度的 50%（不含底部系统导航栏），最大占 80%（不超过状态栏以下可用高度），
/// 超出后列表内部滚动。
class ServiceCartAddressSheet extends ConsumerWidget {
  final MemberAddress? selectedAddress;
  final ValueChanged<MemberAddress> onSelectAddress;
  final VoidCallback onCreateNewAddress;

  const ServiceCartAddressSheet({super.key, this.selectedAddress, required this.onSelectAddress, required this.onCreateNewAddress});

  /// 顶部间距 + 标题行 + 标题与列表间距
  static const double _headerBlockHeight = AppSpacing.md + 48 + AppSpacing.md;
  static const double _bodyPlaceholderHeight = 160;
  static const double _cardHeight = 98;
  static const double _cardGap = AppSpacing.compactItemGap;
  static const double _bottomBarHeight = AppSpacing.md + 51 + AppSpacing.md;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final media = MediaQuery.of(context);
    final addressesAsync = ref.watch(memberAddressesProvider);
    final bodyHeight = addressesAsync.when(
      data: (items) => items.isEmpty ? _bodyPlaceholderHeight : items.length * _cardHeight + (items.length - 1) * _cardGap,
      loading: () => _bodyPlaceholderHeight,
      error: (_, _) => _bodyPlaceholderHeight,
    );
    final height = resolveAdaptiveSheetHeight(
      screenHeight: media.size.height,
      topInset: media.padding.top,
      contentHeight: _headerBlockHeight + bodyHeight + _bottomBarHeight + media.padding.bottom,
      bottomInset: media.padding.bottom,
    );
    return SizedBox(
      height: height,
      child: Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
          boxShadow: [BoxShadow(color: Color(0x1A000000), blurRadius: 4, offset: Offset(0, -2))],
        ),
        child: SafeArea(
          top: false,
          child: Column(
            children: [
              // 标题行
              Padding(
                padding: const EdgeInsets.fromLTRB(AppSpacing.lg, AppSpacing.md, AppSpacing.xs, 0),
                child: SizedBox(
                  height: 48,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      const Text(
                        '收货地址',
                        style: TextStyle(fontSize: 20, fontWeight: FontWeight.w600, color: Colors.black),
                      ),
                      Align(
                        alignment: Alignment.centerRight,
                        child: IconButton(
                          icon: const Icon(Icons.close, size: 30, color: Colors.black),
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                          onPressed: () => Navigator.pop(context),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              // 地址列表
              Expanded(
                child: _AddressListView(selectedAddress: selectedAddress, onSelectAddress: onSelectAddress),
              ),
              // 创建新地址按钮
              Padding(
                padding: const EdgeInsets.fromLTRB(AppSpacing.lg, AppSpacing.md, AppSpacing.lg, AppSpacing.md),
                child: SizedBox(
                  width: double.infinity,
                  height: 51,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.transparent,
                      shadowColor: Colors.transparent,
                      padding: EdgeInsets.zero,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.round)),
                    ),
                    onPressed: onCreateNewAddress,
                    child: Container(
                      decoration: const BoxDecoration(
                        borderRadius: BorderRadius.all(Radius.circular(999)),
                        gradient: LinearGradient(colors: [AppColors.serviceCtaGradStart, AppColors.serviceTabActive]),
                      ),
                      child: const Center(
                        child: Text(
                          '创建新地址',
                          style: TextStyle(fontSize: 18, fontWeight: FontWeight.w500, color: Colors.white),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AddressListView extends ConsumerWidget {
  final MemberAddress? selectedAddress;
  final ValueChanged<MemberAddress> onSelectAddress;

  const _AddressListView({required this.selectedAddress, required this.onSelectAddress});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final addressesAsync = ref.watch(memberAddressesProvider);
    return addressesAsync.when(
      data: (addresses) => addresses.isEmpty
          ? const SizedBox(
              height: 160,
              child: Center(child: Text('暂无收货地址', style: TextStyle(fontSize: 16))),
            )
          : ListView.separated(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              itemCount: addresses.length,
              separatorBuilder: (_, _) => const SizedBox(height: ServiceCartAddressSheet._cardGap),
              itemBuilder: (context, index) {
                final addr = addresses[index];
                return _AddressCardItem(address: addr, isSelected: addr.id == selectedAddress?.id, onTap: () => onSelectAddress(addr));
              },
            ),
      loading: () => const SizedBox(height: 160, child: Center(child: AppLoading())),
      error: (_, _) => const SizedBox(
        height: 160,
        child: Center(
          child: Text('加载地址失败，请重试', style: TextStyle(color: Colors.grey)),
        ),
      ),
    );
  }
}

class _AddressCardItem extends StatelessWidget {
  final MemberAddress address;
  final bool isSelected;
  final VoidCallback onTap;

  const _AddressCardItem({required this.address, required this.isSelected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        height: ServiceCartAddressSheet._cardHeight,
        decoration: BoxDecoration(
          color: AppColors.addressCardBackground,
          borderRadius: BorderRadius.circular(8),
          border: isSelected ? Border.all(color: AppColors.serviceProjectBlue, width: 1.5) : null,
        ),
        child: Stack(
          children: [
            // 姓名 + 手机号
            Positioned(
              left: 10,
              top: 8,
              child: Row(
                // 按文字基线对齐：中文字形与数字字形所属字体不同，居中对齐会让手机号视觉上偏上
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  Text(
                    address.name,
                    style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: AppColors.addressNameColor),
                  ),
                  const SizedBox(width: 6),
                  Text(address.phone, style: const TextStyle(fontSize: 17, color: AppColors.addressNameColor)),
                ],
              ),
            ),
            // 省市区
            Positioned(
              left: 10,
              top: 38,
              child: Text('${address.province} ${address.city} ${address.district}', style: const TextStyle(fontSize: 16, color: Colors.black)),
            ),
            // 详细地址
            Positioned(
              left: 10,
              top: 66,
              child: Text(address.detail, style: const TextStyle(fontSize: 14, color: Colors.black)),
            ),
            Positioned(
              right: 10,
              top: 31,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 150),
                width: 24,
                height: 24,
                decoration: BoxDecoration(
                  color: isSelected ? AppColors.serviceProjectBlue : Colors.white,
                  shape: BoxShape.circle,
                  border: isSelected ? null : Border.all(color: AppColors.outlineVariant, width: 1.5),
                ),
                child: isSelected ? const Center(child: Icon(Icons.check, size: 16, color: Colors.white)) : null,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

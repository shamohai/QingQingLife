import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/route_names.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../core/widgets/adaptive_sheet_height.dart';
import '../../../../core/widgets/app_bottom_sheet.dart';
import '../../../../core/widgets/app_loading.dart';
import '../../domain/repositories/member_repository.dart';
import '../address_actions.dart';
import '../providers/member_addresses_provider.dart';
import 'address_card.dart';

/// 弹出收货地址选择弹层。
///
/// 高度随地址数量自适应，可见内容区最小占屏幕高度的 50%（不含底部系统导航栏），最大占 80%（不超过状态栏以下可用高度），
/// 超出后列表内部滚动。
///
/// 返回值：
/// - 非 null：用户点选了该地址（含"仅一条地址时编辑保存后自动返回"与"空列表新增后自动返回"）；
/// - null：用户直接关闭弹层 / 只做了设默认、删除等管理操作，调用方应按最新地址列表回读当前地址。
Future<MemberAddress?> showAddressSelectSheet(BuildContext context, {String? selectedId}) {
  return showModalBottomSheet<MemberAddress>(
    context: context,
    isScrollControlled: true,
    showDragHandle: false,
    barrierColor: const Color(0x4D000000),
    backgroundColor: Colors.white,
    constraints: adaptiveBottomSheetConstraints(context),
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(18))),
    builder: (sheetContext) {
      final media = MediaQuery.of(sheetContext);
      return AddressSelectSheet(selectedAddressId: selectedId, bottomInset: media.padding.bottom);
    },
  );
}

class AddressSelectSheet extends ConsumerStatefulWidget {
  const AddressSelectSheet({super.key, required this.selectedAddressId, required this.bottomInset});

  final String? selectedAddressId;
  final double bottomInset;

  @override
  ConsumerState<AddressSelectSheet> createState() => _AddressSelectSheetState();
}

class _AddressSelectSheetState extends ConsumerState<AddressSelectSheet> {
  /// 顶部间距 + 标题行 + 标题与列表间距（与 service_cart_address_sheet 一致）
  static const double _headerBlockHeight = AppSpacing.md + 48 + AppSpacing.md;
  static const double _bodyPlaceholderHeight = 160;
  static const double _cardGap = AppSpacing.compactItemGap;
  static const double _listBottomPadding = 14;
  static const double _bottomBarHeight = 80;

  String? _selectedId;

  @override
  void initState() {
    super.initState();
    _selectedId = widget.selectedAddressId;
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final addressesAsync = ref.watch(memberAddressesProvider);
    final bodyHeight = addressesAsync.when(
      data: (items) => items.isEmpty ? _bodyPlaceholderHeight : items.length * AddressCard.height + (items.length - 1) * _cardGap + _listBottomPadding,
      loading: () => _bodyPlaceholderHeight,
      error: (_, _) => _bodyPlaceholderHeight,
    );
    final height = resolveAdaptiveSheetHeight(
      screenHeight: media.size.height,
      topInset: media.padding.top,
      contentHeight: _headerBlockHeight + bodyHeight + _bottomBarHeight + widget.bottomInset,
      bottomInset: widget.bottomInset,
    );
    return SizedBox(
      height: height,
      child: Column(
        children: [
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
                      onPressed: () => Navigator.of(context).pop(),
                      tooltip: '关闭',
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                      icon: const Icon(Icons.close, size: 30, color: Colors.black),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Expanded(
            child: addressesAsync.when(
              data: (items) => items.isEmpty
                  ? const SizedBox(
                      height: _bodyPlaceholderHeight,
                      child: Center(child: Text('暂无收货地址', style: TextStyle(fontSize: 16))),
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.fromLTRB(14, 0, 14, _listBottomPadding),
                      itemCount: items.length,
                      separatorBuilder: (_, _) => const SizedBox(height: _cardGap),
                      itemBuilder: (context, index) {
                        final address = items[index];
                        return AddressCard(
                          address: address,
                          backgroundColor: AppColors.addressCardBackground,
                          selected: address.id == _selectedId,
                          onTap: () => Navigator.of(context).pop(address),
                          onSetDefault: address.isDefault ? null : () => _onSetDefault(address),
                          onEdit: () => _onEdit(address),
                          onDelete: () => _onDelete(address),
                        );
                      },
                    ),
              loading: () => const SizedBox(
                height: _bodyPlaceholderHeight,
                child: Center(child: AppLoading()),
              ),
              error: (_, _) => SizedBox(
                height: _bodyPlaceholderHeight,
                child: Center(
                  child: TextButton(onPressed: () => ref.invalidate(memberAddressesProvider), child: const Text('地址加载失败，点击重试')),
                ),
              ),
            ),
          ),
          Container(
            height: _bottomBarHeight,
            padding: const EdgeInsets.fromLTRB(30, 15, 30, 14),
            decoration: const BoxDecoration(
              color: Colors.white,
              boxShadow: [BoxShadow(color: Color(0x1A000000), blurRadius: 4, offset: Offset(0, -2))],
            ),
            child: SizedBox(
              width: double.infinity,
              height: 51,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    begin: Alignment.centerLeft,
                    end: Alignment.centerRight,
                    colors: [AppColors.serviceTabActive, AppColors.serviceCtaGradStart],
                  ),
                  borderRadius: BorderRadius.circular(100),
                ),
                child: TextButton(
                  onPressed: _onCreate,
                  style: TextButton.styleFrom(padding: EdgeInsets.zero, shape: const StadiumBorder()),
                  child: const Text(
                    '新增收货地址',
                    style: TextStyle(fontSize: 18, height: 1.5, fontWeight: FontWeight.w500, color: Colors.white),
                  ),
                ),
              ),
            ),
          ),
          SizedBox(height: widget.bottomInset),
        ],
      ),
    );
  }

  /// 读取刷新后的地址列表；失败时返回空列表，避免弹层状态异常。
  Future<List<MemberAddress>> _refreshAddresses() async {
    try {
      return await ref.read(memberAddressesProvider.future);
    } catch (_) {
      return const <MemberAddress>[];
    }
  }

  Future<void> _onSetDefault(MemberAddress address) async {
    // 只切换默认标记，不改变当前选中，也不关闭弹层。
    await setDefaultAddress(ref, context, address);
  }

  Future<void> _onEdit(MemberAddress address) async {
    final updated = await context.push<MemberAddress>(RouteNames.addressEdit, extra: address);
    if (!mounted || updated == null) return;
    final addresses = await _refreshAddresses();
    if (!mounted) return;
    // 仅一条地址时没有"再选一次"的必要，保存后直接回确认页。
    if (addresses.length == 1) {
      Navigator.of(context).pop(updated);
    }
  }

  Future<void> _onCreate() async {
    final hadAddresses = (ref.read(memberAddressesProvider).value ?? const <MemberAddress>[]).isNotEmpty;
    final created = await context.push<MemberAddress>(RouteNames.addressAdd);
    if (!mounted || created == null) return;
    await _refreshAddresses();
    if (!mounted) return;
    // 原本没有地址：新增后直接回确认页并选中；已有地址则留在弹层让用户点选。
    if (!hadAddresses) {
      Navigator.of(context).pop(created);
    }
  }

  Future<void> _onDelete(MemberAddress address) async {
    final deleted = await deleteAddress(ref, context, address);
    if (!mounted || !deleted) return;
    final addresses = await _refreshAddresses();
    if (!mounted) return;
    if (address.id != _selectedId) return;
    // 删除的是当前选中地址：回退到默认地址，无默认取第一条，无地址则为空。
    setState(() => _selectedId = resolveSelectedAddress(addresses, null)?.id);
  }
}

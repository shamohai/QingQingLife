import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/route_names.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../core/providers/repository_providers.dart';
import '../../../../core/widgets/app_dialog.dart';
import '../../../../core/widgets/app_empty.dart';
import '../../../../core/widgets/app_error.dart';
import '../../../../core/widgets/app_loading.dart';
import '../../../../core/widgets/app_page_header.dart';
import '../../../../core/widgets/right_bar_inset_padding.dart';
import '../../domain/repositories/member_repository.dart';
import '../providers/member_addresses_provider.dart';
import '../widgets/address_card.dart';
import '../../../../core/widgets/app_toast.dart';

/// 收货地址列表页（/address）
///
/// 入口：「我的」页功能宫格「收货地址」。
/// 结构（设计稿）：返回栏「收货地址」→ 地址卡片列表（默认地址为蓝色描边 + 勾选圆点）
///   → 底部湖泊背景图 → 底部固定「新增收货地址」按钮。
/// 数据：memberAddressesProvider（调用用户地址列表真实接口）。
/// 新增 / 编辑地址跳转 AddressFormPage（/address/add、/address/edit）。
class AddressListPage extends ConsumerStatefulWidget {
  const AddressListPage({super.key});

  @override
  ConsumerState<AddressListPage> createState() => _AddressListPageState();
}

class _AddressListPageState extends ConsumerState<AddressListPage> {
  /// 导航栏底部与第一张卡片的距离（设计稿：卡片顶 92.25 - 导航栏底 74）
  static const double _navToCardGap = 18.25;

  /// 卡片间距（设计稿）
  static const double _cardGap = 17.25;

  /// 湖泊插画底边到页面底部的留白（设计稿：815 - 760.7）
  static const double _lakeBottomGap = 54;

  @override
  Widget build(BuildContext context) {
    final addressesAsync = ref.watch(memberAddressesProvider);
    final rightInset = RightBarInsetPadding.insetOf(context);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: AppColors.servicePageBackground,
        body: Stack(
          fit: StackFit.expand,
          children: [
            // 底部湖泊背景图（不随内容滚动）
            // 贴住页面底部定位：设计稿画板 815 高、图片顶边 504、底边留白 54，
            // 底部锚定后设计尺寸下位置不变，其他屏幕尺寸下不会悬空或被裁切。
            Positioned(
              left: 0,
              right: rightInset,
              bottom: _lakeBottomGap,
              child: IgnorePointer(
                child: Image.asset('assets/images/member/about_lake_bg.png', width: double.infinity, fit: BoxFit.fitWidth),
              ),
            ),

            // 前景内容
            SafeArea(
              // Match the 「我的」 page: keep the status-bar/menu inset above
              // the navigation row, while leaving the bottom bar to its own SafeArea.
              // 右侧竖栏由 SafeArea 统一让开；不要再叠加 rightInset，否则会双倍缩进。
              top: true,
              bottom: false,
              child: Column(
                children: [
                  _buildNav(context),
                  const SizedBox(height: _navToCardGap),
                  Expanded(child: _buildContent(addressesAsync)),
                ],
              ),
            ),

            // 底部固定操作栏
            // 让位交给 RightBarInsetPadding：它会把右侧 padding 从子树移除，
            // 内层 SafeArea 因此不会对同一竖栏再让一次（否则按钮会被挤窄并左偏）。
            Positioned(left: 0, right: 0, bottom: 0, child: RightBarInsetPadding(child: _buildBottomBar())),
          ],
        ),
      ),
    );
  }

  /// 顶部返回栏（标题左对齐）
  Widget _buildNav(BuildContext context) {
    return AppPageHeader(
      title: '收货地址',
      onBack: () => context.pop(),
      titleStyle: const TextStyle(fontSize: 18, fontWeight: FontWeight.w500, color: AppColors.onSurface),
      height: 56,
      titleSpacing: 4,
    );
  }

  /// 地址列表（加载 / 失败 / 空态 / 正常）
  Widget _buildContent(AsyncValue<List<MemberAddress>> addressesAsync) {
    if (addressesAsync.hasError && !addressesAsync.hasValue) {
      return Center(child: AppError(onRetry: () => ref.invalidate(memberAddressesProvider)));
    }
    if (!addressesAsync.hasValue) {
      return const Center(child: AppLoading());
    }
    final addresses = addressesAsync.value!;
    if (addresses.isEmpty) {
      return const AppEmpty(message: '暂无收货地址', icon: Icons.location_on_outlined);
    }

    return RefreshIndicator(
      onRefresh: () async {
        ref.invalidate(memberAddressesProvider);
        await ref.read(memberAddressesProvider.future);
      },
      child: ListView.separated(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(AppSpacing.compactPageMargin, 0, AppSpacing.compactPageMargin, 144),
        itemCount: addresses.length,
        separatorBuilder: (context, index) => const SizedBox(height: _cardGap),
        itemBuilder: (context, index) {
          final address = addresses[index];
          return AddressCard(
            address: address,
            onSetDefault: address.isDefault ? null : () => _onSetDefault(address),
            onEdit: () => _onEdit(address),
            onDelete: () => _onDelete(address),
          );
        },
      ),
    );
  }

  /// 设为默认地址（通过地址编辑接口 isdefult=true）
  Future<void> _onSetDefault(MemberAddress address) async {
    final id = address.id;
    if (id == null) return;
    // 复用地址编辑接口：isdefult 取自 address.isDefault，故将当前地址标记为默认后提交。
    final response = await ref.read(memberRepositoryProvider).saveAddress(address.copyWith(isDefault: true));
    if (!mounted) return;
    if (response.success) {
      // 修改后刷新列表（该 provider 正被本页 watch，invalidate 会立即重新拉取）
      ref.invalidate(memberAddressesProvider);
      AppToast.show(context, '默认地址已更新');
    } else {
      AppToast.show(context, response.message);
    }
  }

  /// 编辑地址：进入编辑页（带入原地址）
  void _onEdit(MemberAddress address) {
    context.push(RouteNames.addressEdit, extra: address);
  }

  /// 删除地址（二次确认后，通过更新接口 isdelete=true 逻辑删除）
  Future<void> _onDelete(MemberAddress address) async {
    final id = address.id;
    if (id == null) return;
    final confirmed = await AppDialog.show(context: context, title: '删除地址', content: '确定要删除该收货地址吗？');
    if (confirmed != true || !mounted) return;
    final response = await ref.read(memberRepositoryProvider).saveAddress(address, isDelete: true);
    if (!mounted) return;
    if (response.success) {
      // 删除后刷新列表（该 provider 正被本页 watch，invalidate 会立即重新拉取）
      ref.invalidate(memberAddressesProvider);
      AppToast.show(context, '地址已删除');
    } else {
      AppToast.show(context, response.message);
    }
  }

  /// 新增收货地址：进入新增页（空表单）
  void _onAddAddress() {
    context.push(RouteNames.addressAdd);
  }

  /// 底部固定操作栏（白色，无分割线/阴影）
  Widget _buildBottomBar() {
    return Container(
      color: Colors.white,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20.5, 13, 20.5, 13),
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: _onAddAddress,
            child: Container(
              height: 43,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(21.5),
                gradient: const LinearGradient(begin: Alignment.centerLeft, end: Alignment.centerRight, colors: [Color(0xFF1F3573), Color(0xFF3050AE)]),
              ),
              child: const Padding(
                padding: EdgeInsets.only(top: 2),
                child: Text(
                  '新增收货地址',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w500, color: Colors.white, height: 1.2),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

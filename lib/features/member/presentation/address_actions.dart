import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers/repository_providers.dart';
import '../../../core/widgets/app_dialog.dart';
import '../../../core/widgets/app_toast.dart';
import '../domain/repositories/member_repository.dart';
import 'providers/member_addresses_provider.dart';

/// 将地址设为默认地址（复用地址编辑接口 isdefult=true）。
///
/// 返回是否设置成功；成功后已刷新 [memberAddressesProvider]。
Future<bool> setDefaultAddress(WidgetRef ref, BuildContext context, MemberAddress address) async {
  final id = address.id;
  if (id == null) return false;
  final response = await ref.read(memberRepositoryProvider).saveAddress(address.copyWith(isDefault: true));
  if (!context.mounted) return false;
  if (response.success) {
    ref.invalidate(memberAddressesProvider);
    AppToast.show(context, '默认地址已更新');
    return true;
  }
  AppToast.show(context, response.message);
  return false;
}

/// 二次确认后删除地址（通过更新接口 isdelete=true 逻辑删除）。
///
/// 返回是否删除成功；成功后已刷新 [memberAddressesProvider]。
Future<bool> deleteAddress(WidgetRef ref, BuildContext context, MemberAddress address) async {
  final id = address.id;
  if (id == null) return false;
  final confirmed = await AppDialog.show(context: context, title: '删除地址', content: '确定要删除该收货地址吗？');
  if (confirmed != true || !context.mounted) return false;
  final response = await ref.read(memberRepositoryProvider).saveAddress(address, isDelete: true);
  if (!context.mounted) return false;
  if (response.success) {
    ref.invalidate(memberAddressesProvider);
    AppToast.show(context, '地址已删除');
    return true;
  }
  AppToast.show(context, response.message);
  return false;
}

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/providers/repository_providers.dart';
import '../../domain/repositories/member_repository.dart';

/// 会员收货地址列表（「账号安全」页「我的地址」行展示用）
///
/// 数据源：MemberRepository.getAddresses()（真实接口：POST /api/sys/getuseraddresslist）。
final memberAddressesProvider = FutureProvider<List<MemberAddress>>((ref) async {
  final repository = ref.watch(memberRepositoryProvider);
  final response = await repository.getAddresses();
  return response.success ? (response.data ?? const <MemberAddress>[]) : const <MemberAddress>[];
});

/// 从最新地址列表中解析当前应展示/提交的地址：
/// 优先按 [selectedId] 匹配；匹配不到时回退默认地址，再回退第一条；列表为空返回 null。
MemberAddress? resolveSelectedAddress(List<MemberAddress> addresses, String? selectedId) {
  if (addresses.isEmpty) return null;
  if (selectedId != null) {
    for (final address in addresses) {
      if (address.id == selectedId) return address;
    }
  }
  for (final address in addresses) {
    if (address.isDefault) return address;
  }
  return addresses.first;
}

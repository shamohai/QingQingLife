import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:qingqinglife/core/logging/app_logger.dart';

import '../../../../core/network/exceptions/exceptions.dart';
import '../../../../core/providers/repository_providers.dart';
import '../../data/models/integrated_coupon_model.dart';

class IntegratedCouponListState {
  final IntegratedCouponSearchStatus status;
  final bool loading;
  final String? errorMessage;
  final List<IntegratedCouponInfo> coupons;

  const IntegratedCouponListState({this.status = IntegratedCouponSearchStatus.valid, this.loading = false, this.errorMessage, this.coupons = const []});

  IntegratedCouponListState copyWith({
    IntegratedCouponSearchStatus? status,
    bool? loading,
    String? errorMessage,
    bool clearError = false,
    List<IntegratedCouponInfo>? coupons,
  }) {
    return IntegratedCouponListState(
      status: status ?? this.status,
      loading: loading ?? this.loading,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      coupons: coupons ?? this.coupons,
    );
  }
}

final integratedCouponListProvider = NotifierProvider<IntegratedCouponListNotifier, IntegratedCouponListState>(IntegratedCouponListNotifier.new);

class IntegratedCouponListNotifier extends Notifier<IntegratedCouponListState> {
  int _requestToken = 0;

  @override
  IntegratedCouponListState build() => const IntegratedCouponListState();

  Future<void> load() async {
    final status = state.status;
    final token = ++_requestToken;
    state = state.copyWith(loading: true, clearError: true);

    try {
      final response = await ref.read(memberRepositoryProvider).getIntegratedCouponList(status: status);
      if (token != _requestToken || state.status != status) return;

      if (!response.success || response.data == null) {
        state = state.copyWith(loading: false, errorMessage: friendlyMessageOr(response.message, '卡券加载失败，请稍后重试'));
        return;
      }

      state = state.copyWith(loading: false, coupons: response.data!.coupons, clearError: true);
    } catch (error) {
      if (token != _requestToken || state.status != status) return;
      AppLogger.error('load error', module: 'integrated_coupon_list', error: error);
      state = state.copyWith(loading: false, errorMessage: '卡券加载失败，请稍后重试');
    }
  }

  Future<void> selectStatus(IntegratedCouponSearchStatus status) async {
    if (status == state.status && !state.loading) return;

    _requestToken++;
    state = IntegratedCouponListState(status: status, loading: true);
    await load();
  }
}

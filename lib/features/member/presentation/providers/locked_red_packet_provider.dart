import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:qingqinglife/core/logging/app_logger.dart';

import '../../../../core/providers/repository_providers.dart';
import '../../data/models/cash_coupon_model.dart';

class LockedRedPacketListState {
  final CashCouponStatus status;
  final bool loading;
  final bool loadingMore;
  final String? errorMessage;
  final List<CashCouponInfo> coupons;
  final int totalCount;
  final bool hasMore;
  final int pageIndex;

  const LockedRedPacketListState({
    this.status = CashCouponStatus.valid,
    this.loading = false,
    this.loadingMore = false,
    this.errorMessage,
    this.coupons = const [],
    this.totalCount = 0,
    this.hasMore = false,
    this.pageIndex = 0,
  });

  LockedRedPacketListState copyWith({
    CashCouponStatus? status,
    bool? loading,
    bool? loadingMore,
    String? errorMessage,
    bool clearError = false,
    List<CashCouponInfo>? coupons,
    int? totalCount,
    bool? hasMore,
    int? pageIndex,
  }) {
    return LockedRedPacketListState(
      status: status ?? this.status,
      loading: loading ?? this.loading,
      loadingMore: loadingMore ?? this.loadingMore,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      coupons: coupons ?? this.coupons,
      totalCount: totalCount ?? this.totalCount,
      hasMore: hasMore ?? this.hasMore,
      pageIndex: pageIndex ?? this.pageIndex,
    );
  }
}

final lockedRedPacketListProvider = NotifierProvider<LockedRedPacketListNotifier, LockedRedPacketListState>(LockedRedPacketListNotifier.new);

class LockedRedPacketListNotifier extends Notifier<LockedRedPacketListState> {
  static const int pageSize = 20;

  int _requestToken = 0;

  @override
  LockedRedPacketListState build() => const LockedRedPacketListState();

  Future<void> load() async {
    final status = state.status;
    final token = ++_requestToken;
    state = state.copyWith(loading: true, loadingMore: false, clearError: true);

    try {
      final response = await ref.read(memberRepositoryProvider).getCashCouponList(status: status, pageIndex: 1, pageSize: pageSize);
      if (token != _requestToken || state.status != status) return;

      if (!response.success || response.data == null) {
        state = state.copyWith(loading: false, errorMessage: _friendlyMessage(response.message));
        return;
      }

      final result = response.data!;
      state = state.copyWith(
        loading: false,
        coupons: result.coupons,
        totalCount: result.totalCount,
        // 首页为空时视为没有下一页，避免 hasMore 与实际数据不一致导致反复请求
        hasMore: result.coupons.isNotEmpty && result.hasMore,
        pageIndex: 1,
        clearError: true,
      );
    } catch (error) {
      if (token != _requestToken || state.status != status) return;
      AppLogger.error('load error', module: 'locked_red_packet_list', error: error);
      state = state.copyWith(loading: false, errorMessage: '红包加载失败，请稍后重试');
    }
  }

  Future<void> selectStatus(CashCouponStatus status) async {
    if (status == state.status && !state.loading) return;

    _requestToken++;
    state = LockedRedPacketListState(status: status, loading: true);
    await load();
  }

  /// 加载下一页。
  ///
  /// [auto] 为 true 表示由滚动触底触发：请求失败后不再自动重试，
  /// 避免接口异常时滚动反复发起同一请求。用户点击重试时传 false。
  Future<void> loadMore({bool auto = false}) async {
    if (state.loading || state.loadingMore || !state.hasMore) return;
    if (auto && state.errorMessage != null) return;

    final status = state.status;
    final nextPage = state.pageIndex + 1;
    final token = ++_requestToken;
    state = state.copyWith(loadingMore: true, clearError: true);

    try {
      final response = await ref.read(memberRepositoryProvider).getCashCouponList(status: status, pageIndex: nextPage, pageSize: pageSize);
      if (token != _requestToken || state.status != status) return;

      if (!response.success || response.data == null) {
        state = state.copyWith(loadingMore: false, errorMessage: _friendlyMessage(response.message));
        return;
      }

      final result = response.data!;
      state = state.copyWith(
        loadingMore: false,
        coupons: [...state.coupons, ...result.coupons],
        totalCount: result.totalCount,
        // 本页为空即已到底，终止翻页
        hasMore: result.coupons.isNotEmpty && result.hasMore,
        pageIndex: nextPage,
        clearError: true,
      );
    } catch (error) {
      if (token != _requestToken || state.status != status) return;
      AppLogger.error('load more error', module: 'locked_red_packet_list', error: error);
      state = state.copyWith(loadingMore: false, errorMessage: '加载更多失败，请稍后重试');
    }
  }

  static String _friendlyMessage(String? raw) {
    final message = raw?.trim() ?? '';
    if (message.isEmpty || message == 'unknown error') return '红包加载失败，请稍后重试';
    return message;
  }
}

final cashCouponDetailProvider = FutureProvider.autoDispose.family<CashCouponInfo, String>((ref, couponSn) async {
  final response = await ref.read(memberRepositoryProvider).getCashCouponDetail(couponSn: couponSn);
  final detail = response.data?.detail;
  if (!response.success || detail == null) {
    throw Exception(response.message.isEmpty ? '红包详情加载失败，请稍后重试' : response.message);
  }
  return detail;
});

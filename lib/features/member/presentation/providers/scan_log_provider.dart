import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/presentation/paging/paging_controller_mixin.dart';
import '../../../../core/presentation/paging/paging_list_view.dart';
import '../../data/datasources/scan_log_remote_datasource.dart';
import '../../data/models/scan_log_item.dart';

/// 页面顶部汇总数字（接口返回的 citycount / totalcount）。
class ScanLogSummary {
  final int cityCount;
  final int totalCount;

  const ScanLogSummary({this.cityCount = 0, this.totalCount = 0});
}

/// 汇总数字跟随首屏请求刷新，列表分页时不覆盖。
class ScanLogSummaryNotifier extends Notifier<ScanLogSummary> {
  @override
  ScanLogSummary build() => const ScanLogSummary();

  void update(ScanLogSummary summary) => state = summary;
}

final scanLogSummaryProvider = NotifierProvider<ScanLogSummaryNotifier, ScanLogSummary>(ScanLogSummaryNotifier.new);

/// 扫码记录分页列表。
///
/// 接口支持 pageindex/pagesize，且返回 totalcount，因此按总条数判断是否还有下一页，
/// 而不是用「本页是否满页」推断（最后一页刚好满页时会多请求一次）。
class ScanLogListNotifier extends PagingNotifier<ScanLogItem> {
  @override
  int get pageSize => 20;

  @override
  PagingData<ScanLogItem> build() {
    ref.keepAlive();
    return super.build();
  }

  @override
  Future<PagingResult<ScanLogItem>> fetchPage(int page, int pageSize) async {
    final response = await ref.read(scanLogRepositoryProvider).getScanLogList(pageIndex: page, pageSize: pageSize);
    final result = response.requireData;

    if (page == 1) {
      ref.read(scanLogSummaryProvider.notifier).update(ScanLogSummary(cityCount: result.cityCount, totalCount: result.totalCount));
    }

    return PagingResult<ScanLogItem>(
      items: result.scanList,
      hasMore: page * pageSize < result.totalCount,
      totalItems: result.totalCount,
      totalPages: (result.totalCount / pageSize).ceil(),
    );
  }
}

final scanLogListProvider = NotifierProvider<ScanLogListNotifier, PagingData<ScanLogItem>>(ScanLogListNotifier.new);

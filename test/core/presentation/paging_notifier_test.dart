import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qingqinglife/core/presentation/paging/paging_controller_mixin.dart';
import 'package:qingqinglife/core/presentation/paging/paging_list_view.dart';

/// 可控的分页 Notifier：记录每次请求的页码，可返回指定页数据或抛出异常。
class _FakePagingNotifier extends PagingNotifier<int> {
  /// 页码 → 该页返回的数据
  Map<int, List<int>> pages = {};

  /// 已请求过的页码，用于断言是否重复发起请求
  final List<int> requestedPages = [];

  /// 下一次请求是否抛出异常
  bool failNextRequest = false;

  @override
  int get pageSize => 2;

  @override
  Future<PagingResult<int>> fetchPage(int page, int pageSize) async {
    requestedPages.add(page);
    if (failNextRequest) {
      failNextRequest = false;
      throw Exception('network error');
    }
    final items = pages[page] ?? const <int>[];
    return PagingResult<int>(items: items, hasMore: items.isNotEmpty, totalItems: 100, totalPages: 50);
  }
}

final _fakeProvider = NotifierProvider<_FakePagingNotifier, PagingData<int>>(_FakePagingNotifier.new);

ProviderContainer _createContainer() {
  final container = ProviderContainer();
  container.listen(_fakeProvider, (_, _) {});
  addTearDown(container.dispose);
  return container;
}

void main() {
  test('首页返回空数组时直接进入 empty 且不再继续分页', () async {
    final container = _createContainer();
    final notifier = container.read(_fakeProvider.notifier)..pages = {1: const []};

    await notifier.loadFirstPage();
    final state = container.read(_fakeProvider);

    expect(state.status, PagingStatus.empty);
    expect(state.items, isEmpty);
    expect(state.hasMore, isFalse);
    expect(notifier.requestedPages, [1]);
  });

  test('加载更多返回空数组时停止分页，不会无限请求下一页', () async {
    final container = _createContainer();
    final notifier = container.read(_fakeProvider.notifier)
      ..pages = {
        1: [1, 2],
        2: const [],
      };

    await notifier.loadFirstPage();
    expect(container.read(_fakeProvider).hasMore, isTrue);

    await notifier.loadMore();
    final state = container.read(_fakeProvider);

    expect(state.items, [1, 2]);
    // 空页必须强制终止分页
    expect(state.hasMore, isFalse);

    // 再次触发不会产生新的请求
    await notifier.loadMore();
    expect(notifier.requestedPages, [1, 2]);
  });

  test('请求异常后自动触发被拦截，手动重试可以恢复', () async {
    final container = _createContainer();
    final notifier = container.read(_fakeProvider.notifier)
      ..pages = {
        1: [1, 2],
        2: [3, 4],
      };

    await notifier.loadFirstPage();
    notifier.failNextRequest = true;

    await notifier.loadMore();
    expect(container.read(_fakeProvider).status, PagingStatus.error);

    // 自动触发（滚动触底）不再发起请求
    await notifier.loadMore();
    expect(notifier.requestedPages, [1, 2]);

    // 用户主动重试才允许再次请求
    await notifier.retryLoadMore();
    expect(notifier.requestedPages, [1, 2, 2]);
    expect(container.read(_fakeProvider).status, PagingStatus.loaded);
  });
}

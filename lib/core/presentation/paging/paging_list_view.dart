import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'paging_controller_mixin.dart';

/// 分页数据控制器基类 (适用于 Riverpod 3.x)
abstract class PagingNotifier<T> extends Notifier<PagingData<T>> {
  /// 子类需实现：加载指定页数据
  Future<PagingResult<T>> fetchPage(int page, int pageSize);

  /// 每页大小
  int get pageSize => 20;

  /// 首屏请求代次：只采纳最后一次发出的请求结果，避免切换筛选条件时旧请求的
  /// 迟到结果覆盖新列表（快速连点时旧请求往往比新请求更晚返回）。
  int _firstPageGeneration = 0;

  @override
  PagingData<T> build() {
    return const PagingData(items: [], hasMore: true, currentPage: 1);
  }

  /// 加载第一页。
  ///
  /// [force] 为 true 时忽略「正在加载中」的守卫：筛选条件已改变，旧请求的参数已经
  /// 过期，必须立即发出新请求，否则页面会一直显示上一个筛选条件的数据。
  Future<void> loadFirstPage({bool force = false}) async {
    if (!force && state.status == PagingStatus.loading) return;

    final generation = ++_firstPageGeneration;
    state = state.copyWith(status: PagingStatus.loading, errorMessage: null);
    try {
      final result = await fetchPage(1, pageSize);
      if (!ref.mounted) return;
      // 期间又发起了新的首屏请求，当前结果已过期，不得覆盖更新的数据
      if (generation != _firstPageGeneration) return;
      state = PagingData<T>(
        status: result.items.isEmpty ? PagingStatus.empty : PagingStatus.loaded,
        items: result.items,
        // 首页返回空数组时一律视为没有下一页，避免接口 hasMore 与实际数据不一致导致反复请求
        hasMore: result.items.isNotEmpty && result.hasMore,
        currentPage: 1,
        totalItems: result.totalItems,
        totalPages: result.totalPages,
      );
    } catch (e) {
      if (!ref.mounted) return;
      if (generation != _firstPageGeneration) return;
      state = state.copyWith(status: PagingStatus.error, errorMessage: e.toString());
    }
  }

  Future<void> loadMore() async {
    // 请求失败后不再自动重试：滚动触底会反复触发 loadMore，
    // 接口异常时会形成无限请求。错误态下改由用户主动点击重试（retryLoadMore）。
    if (state.status == PagingStatus.loading || state.status == PagingStatus.error || !state.hasMore) return;
    await _loadNextPage();
  }

  /// 错误态下由用户主动触发的「加载更多」重试
  Future<void> retryLoadMore() async {
    if (state.status == PagingStatus.loading || !state.hasMore) return;
    await _loadNextPage();
  }

  Future<void> _loadNextPage() async {
    final nextPage = state.currentPage + 1;
    state = state.copyWith(status: PagingStatus.loading, errorMessage: null);

    try {
      final result = await fetchPage(nextPage, pageSize);
      if (!ref.mounted) return;
      final newItems = [...state.items, ...result.items];
      state = PagingData<T>(
        status: PagingStatus.loaded,
        items: newItems,
        // 空页表示已经到底，强制终止分页，避免接口 hasMore 与实际数据不一致时反复请求
        hasMore: result.items.isNotEmpty && result.hasMore,
        currentPage: nextPage,
        totalItems: result.totalItems,
        totalPages: result.totalPages,
      );
    } catch (e) {
      if (!ref.mounted) return;
      state = state.copyWith(status: PagingStatus.error, errorMessage: e.toString());
    }
  }

  Future<void> refresh() => loadFirstPage();
}

/// 通用分页列表 Widget
class PagingListView<T> extends ConsumerStatefulWidget {
  /// 分页数据 Provider
  /// 分页数据 Provider。类型化后 `ref.read(...)` 直接拿到 `PagingData<T>`，
  /// 避免整条链路上都是 dynamic 导致方法名写错也能编译通过。
  final NotifierProvider<PagingNotifier<T>, PagingData<T>> provider;

  /// 构建列表项
  final Widget Function(BuildContext context, T item, int index) itemBuilder;

  /// 分隔符
  final Widget? separatorBuilder;

  /// 初始加载 Widget
  final Widget? loadingWidget;

  /// 初始错误 Widget
  final Widget? errorWidget;

  /// 空数据 Widget
  final Widget? emptyWidget;

  /// 加载更多失败 Widget
  final Widget? loadMoreErrorWidget;

  /// 没有更多数据 Widget
  final Widget? noMoreWidget;

  /// 是否 shrinkWrap
  final bool shrinkWrap;

  /// 滚动物理效果
  final ScrollPhysics? physics;

  /// 内边距
  final EdgeInsetsGeometry? padding;

  /// 外部 ScrollController
  final ScrollController? controller;

  /// 是否启用下拉刷新
  final bool enablePullToRefresh;

  /// 滚动方向
  final Axis scrollDirection;

  /// 列数；大于 1 时以网格展示（仅纵向）。默认 1，即普通列表。
  final int columns;

  /// 网格模式下每个单元格的宽高比（宽 / 高）
  final double gridAspectRatio;

  const PagingListView({
    required this.provider,
    required this.itemBuilder,
    this.separatorBuilder,
    this.loadingWidget,
    this.errorWidget,
    this.emptyWidget,
    this.loadMoreErrorWidget,
    this.noMoreWidget,
    this.shrinkWrap = false,
    this.physics,
    this.padding = const EdgeInsets.all(0),
    this.controller,
    this.enablePullToRefresh = true,
    this.scrollDirection = Axis.vertical,
    this.columns = 1,
    this.gridAspectRatio = 0.7,
    super.key,
  });

  @override
  ConsumerState<PagingListView<T>> createState() => _PagingListViewState<T>();
}

class _PagingListViewState<T> extends ConsumerState<PagingListView<T>> {
  late ScrollController _scrollController;
  bool _isLoadingMore = false;

  @override
  void initState() {
    super.initState();
    _scrollController = widget.controller ?? ScrollController();
    _scrollController.addListener(_onScroll);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _triggerFirstLoad();
    });
  }

  void _triggerFirstLoad() {
    // 仅在从未加载（initial）时发起首屏请求。
    // empty 表示已经请求过且结果为空，重复触发会造成接口空数据时反复请求。
    final pagingData = ref.read(widget.provider);
    if (pagingData.status == PagingStatus.initial) {
      _getNotifier()?.loadFirstPage();
    }
  }

  PagingNotifier<T>? _getNotifier() {
    try {
      return ref.read(widget.provider.notifier);
    } catch (_) {
      return null;
    }
  }

  @override
  void dispose() {
    if (widget.controller == null) {
      _scrollController.dispose();
    } else {
      _scrollController.removeListener(_onScroll);
    }
    super.dispose();
  }

  void _onScroll() {
    if (!_scrollController.hasClients) return;
    if (_scrollController.position.extentAfter < 200 && !_isLoadingMore) {
      final pagingData = ref.read(widget.provider);
      if (pagingData.hasMore && !pagingData.isLoading && !pagingData.isError) {
        final notifier = _getNotifier();
        if (notifier != null) {
          _isLoadingMore = true;
          notifier.loadMore().whenComplete(() {
            if (mounted) _isLoadingMore = false;
          });
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final pagingData = ref.watch(widget.provider);

    // 初始加载状态
    if (pagingData.status == PagingStatus.loading && pagingData.items.isEmpty) {
      return widget.loadingWidget ?? const Center(child: CircularProgressIndicator());
    }

    // 初始错误状态
    if (pagingData.status == PagingStatus.error && pagingData.items.isEmpty) {
      return widget.errorWidget ??
          Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(pagingData.errorMessage ?? '加载失败'),
                const SizedBox(height: 8),
                ElevatedButton(onPressed: () => _getNotifier()?.refresh(), child: const Text('重试')),
              ],
            ),
          );
    }

    // 空状态
    if (pagingData.status == PagingStatus.empty || (pagingData.status == PagingStatus.loaded && pagingData.items.isEmpty)) {
      return widget.emptyWidget ?? const Center(child: Text('暂无数据'));
    }

    Widget listView;
    if (widget.columns > 1 && widget.scrollDirection == Axis.vertical) {
      listView = GridView.builder(
        controller: widget.shrinkWrap ? null : _scrollController,
        shrinkWrap: widget.shrinkWrap,
        physics: widget.physics,
        padding: widget.padding,
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: widget.columns,
          crossAxisSpacing: 10,
          mainAxisSpacing: 10,
          childAspectRatio: widget.gridAspectRatio,
        ),
        itemCount: pagingData.items.length + (pagingData.hasMore ? 1 : (pagingData.items.isNotEmpty ? 1 : 0)),
        itemBuilder: (context, index) {
          if (index == pagingData.items.length) {
            return _buildFooter(pagingData);
          }
          return widget.itemBuilder(context, pagingData.items[index], index);
        },
      );
    } else {
      listView = ListView.separated(
        controller: widget.shrinkWrap ? null : _scrollController,
        scrollDirection: widget.scrollDirection,
        shrinkWrap: widget.shrinkWrap,
        physics: widget.physics,
        padding: widget.padding,
        itemCount: pagingData.items.length + (pagingData.hasMore ? 1 : (pagingData.items.isNotEmpty ? 1 : 0)),
        separatorBuilder: (context, index) =>
            widget.separatorBuilder ?? (widget.scrollDirection == Axis.vertical ? const SizedBox(height: 8) : const SizedBox(width: 8)),
        itemBuilder: (context, index) {
          if (index == pagingData.items.length) {
            return _buildFooter(pagingData);
          }
          return widget.itemBuilder(context, pagingData.items[index], index);
        },
      );
    }

    if (widget.enablePullToRefresh) {
      return RefreshIndicator(onRefresh: () async => await _getNotifier()?.refresh(), child: listView);
    }

    return listView;
  }

  Widget _buildFooter(PagingData<T> pagingData) {
    if (pagingData.status == PagingStatus.loading) {
      return const Padding(
        padding: EdgeInsets.all(16),
        child: Center(child: CircularProgressIndicator()),
      );
    }

    if (pagingData.status == PagingStatus.error) {
      return widget.loadMoreErrorWidget ??
          Padding(
            padding: const EdgeInsets.all(16),
            child: Center(
              child: InkWell(
                // 用户主动重试：loadMore 在错误态下会直接返回，这里走 retryLoadMore 才能重新发起请求
                onTap: () => _getNotifier()?.retryLoadMore(),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(pagingData.errorMessage ?? '加载更多失败，点击重试', style: const TextStyle(fontSize: 14, color: Colors.grey)),
                    const SizedBox(height: 4),
                    const Icon(Icons.refresh, color: Colors.grey, size: 20),
                  ],
                ),
              ),
            ),
          );
    }

    if (!pagingData.hasMore && pagingData.items.isNotEmpty) {
      return widget.noMoreWidget ??
          const Padding(
            padding: EdgeInsets.all(16),
            child: Center(
              child: Text('没有更多数据了', style: TextStyle(fontSize: 14, color: Colors.grey)),
            ),
          );
    }

    return const SizedBox.shrink();
  }
}

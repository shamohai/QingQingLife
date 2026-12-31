import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/api_response.dart';
import '../../data/repositories/cart_repository.dart';
import '../../domain/models/cart_page_models.dart';

class CartPageState {
  const CartPageState({
    required this.addresses,
    required this.selectedAddress,
    required this.items,
    required this.recommendations,
    this.isManaging = false,
    this.isLoading = false,
    this.errorMessage = '',
    this.priceSummary = CartPriceSummary.zero,
    this.invalidItems = const [],
  });

  final List<String> addresses;
  final String selectedAddress;
  final List<CartDisplayItem> items;
  final List<CartRecommendation> recommendations;
  final bool isManaging;
  final bool isLoading;
  final String errorMessage;

  /// 勾选商品的金额与优惠，由 CalculateShopProduct 计算。
  final CartPriceSummary priceSummary;

  /// 失效商品（只读展示，不参与勾选与计价）。
  final List<CartDisplayItem> invalidItems;

  bool get hasError => errorMessage.isNotEmpty;

  bool get allSelected => items.isNotEmpty && items.every((item) => item.selected);
  bool get hasSelectedItems => items.any((item) => item.selected);

  int get selectedQuantity => items.where((item) => item.selected).fold(0, (sum, item) => sum + item.quantity);

  int get selectedSubtotalCents => priceSummary.totalCents;

  int get selectedSavingsCents => priceSummary.discountCents;

  int get selectedPayableCents => selectedSubtotalCents - selectedSavingsCents;

  CartPageState copyWith({
    List<String>? addresses,
    String? selectedAddress,
    List<CartDisplayItem>? items,
    List<CartRecommendation>? recommendations,
    bool? isManaging,
    bool? isLoading,
    String? errorMessage,
    CartPriceSummary? priceSummary,
    List<CartDisplayItem>? invalidItems,
  }) {
    return CartPageState(
      addresses: addresses ?? this.addresses,
      selectedAddress: selectedAddress ?? this.selectedAddress,
      items: items ?? this.items,
      recommendations: recommendations ?? this.recommendations,
      isManaging: isManaging ?? this.isManaging,
      isLoading: isLoading ?? this.isLoading,
      errorMessage: errorMessage ?? this.errorMessage,
      priceSummary: priceSummary ?? this.priceSummary,
      invalidItems: invalidItems ?? this.invalidItems,
    );
  }
}

final cartPageProvider = NotifierProvider<CartPageController, CartPageState>(CartPageController.new);

class CartPageController extends Notifier<CartPageState> {
  /// 计价请求序号：只采用最后一次请求的结果，避免慢响应覆盖新金额。
  int _priceRequestSeq = 0;

  @override
  CartPageState build() {
    unawaited(Future.microtask(load));
    return const CartPageState(addresses: [], selectedAddress: '', items: [], recommendations: [], isLoading: true);
  }

  /// 加载（或重新加载）购物车商品列表，并按勾选状态计价。
  Future<void> load() async {
    state = state.copyWith(isLoading: true, errorMessage: '');
    final response = await ref.read(cartPageRepositoryProvider).loadSeedData();
    if (!ref.mounted) return;
    if (!response.success) {
      state = state.copyWith(isLoading: false, errorMessage: _messageOf(response, '购物车加载失败，请稍后重试'));
      return;
    }
    final seed = response.requireData;
    state = state.copyWith(
      addresses: seed.addresses,
      selectedAddress: seed.addresses.isEmpty ? '' : seed.addresses.first,
      items: seed.items,
      recommendations: seed.recommendations,
      invalidItems: seed.invalidItems,
      isLoading: false,
    );
    await _recalculate();
  }

  Future<String?> toggleItem(String id) async {
    state = state.copyWith(items: state.items.map((item) => item.id == id ? item.copyWith(selected: !item.selected) : item).toList(growable: false));
    return _recalculate();
  }

  Future<String?> toggleAll(bool selected) async {
    state = state.copyWith(items: state.items.map((item) => item.copyWith(selected: selected)).toList(growable: false));
    return _recalculate();
  }

  /// 修改数量：先同步服务端，成功后更新本地并重新计价。
  Future<String?> updateQuantity(String id, int quantity) async {
    final item = _findItem(id);
    final safeQuantity = quantity.clamp(1, 99);
    if (item == null || item.quantity == safeQuantity) return null;

    final pid = item.productId;
    if (pid != null) {
      final response = await ref.read(cartPageRepositoryProvider).setShopCartProduct(pid: pid, num: safeQuantity, delete: false);
      if (!ref.mounted) return null;
      if (!response.success) return _messageOf(response, '修改数量失败，请稍后重试');
    }

    state = state.copyWith(items: state.items.map((i) => i.id == id ? i.copyWith(quantity: safeQuantity) : i).toList(growable: false));
    return _recalculate();
  }

  void setAddress(String address) {
    if (!state.addresses.contains(address)) return;
    state = state.copyWith(selectedAddress: address);
  }

  void toggleManaging() {
    state = state.copyWith(isManaging: !state.isManaging);
  }

  Future<String?> deleteSelected() async {
    final error = await _removeItems(state.items.where((item) => item.selected).toList(growable: false));
    if (ref.mounted) state = state.copyWith(isManaging: false);
    return error;
  }

  Future<String?> deleteItem(String id) async {
    final item = _findItem(id);
    if (item == null) return null;
    return _removeItems([item]);
  }

  Future<String?> clearAll() async {
    final error = await _removeItems(state.items);
    if (ref.mounted) state = state.copyWith(isManaging: false);
    return error;
  }

  Future<String?> addRecommendation(CartRecommendation recommendation) {
    final existingIndex = state.items.indexWhere((item) => item.name == recommendation.name);

    if (existingIndex >= 0) {
      final existing = state.items[existingIndex];
      return updateQuantity(existing.id, existing.quantity + 1);
    }

    state = state.copyWith(
      items: [
        ...state.items,
        CartDisplayItem(
          id: 'recommendation-cart-${recommendation.id}',
          imageUrl: recommendation.imageUrl,
          name: recommendation.name,
          priceCents: recommendation.priceCents,
          quantity: 1,
          selected: true,
          volumeLabel: recommendation.volumeLabel,
          flavorLabel: recommendation.flavorLabel,
        ),
      ],
    );
    return _recalculate();
  }

  /// 逐个从服务端删除（无 productId 的本地商品直接移除）。遇到失败即停止，已成功的仍从本地移除。
  Future<String?> _removeItems(List<CartDisplayItem> targets) async {
    String? error;
    for (final item in targets) {
      final pid = item.productId;
      if (pid != null) {
        final response = await ref.read(cartPageRepositoryProvider).setShopCartProduct(pid: pid, num: item.quantity, delete: true);
        if (!ref.mounted) return null;
        if (!response.success) {
          error = _messageOf(response, '删除失败，请稍后重试');
          break;
        }
      }
      state = state.copyWith(items: state.items.where((i) => i.id != item.id).toList(growable: false));
    }
    final recalcError = await _recalculate();
    return error ?? recalcError;
  }

  /// 按当前勾选的商品（带 productId）调用 CalculateShopProduct。
  Future<String?> _recalculate() async {
    final seq = ++_priceRequestSeq;
    final lines = [
      for (final item in state.items)
        if (item.selected && item.productId != null) CartPriceLine(pid: item.productId!, num: item.quantity),
    ];
    if (lines.isEmpty) {
      state = state.copyWith(priceSummary: CartPriceSummary.zero);
      return null;
    }

    final response = await ref.read(cartPageRepositoryProvider).calculateShopProduct(lines);
    if (!ref.mounted || seq != _priceRequestSeq) return null;
    final summary = response.dataOrNull;
    if (!response.success || summary == null) return _messageOf(response, '金额计算失败，请稍后重试');
    state = state.copyWith(priceSummary: summary);
    return null;
  }

  CartDisplayItem? _findItem(String id) {
    for (final item in state.items) {
      if (item.id == id) return item;
    }
    return null;
  }

  String _messageOf<T>(ApiResponse<T> response, String fallback) => response.displayMessage.isEmpty ? fallback : response.displayMessage;
}

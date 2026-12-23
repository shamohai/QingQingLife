import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:iphone_duo/iphone_duo.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_radius.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../core/widgets/app_image.dart';
import '../../../../core/network/exceptions/exceptions.dart';
import '../../domain/entities/order_list_order.dart';
import 'order_amount_text.dart';
import '../../../../core/widgets/app_toast.dart';

class OrderCard extends StatelessWidget {
  final OrderListOrder item;
  final Future<void> Function(String orderId)? onCancelOrder;
  final Future<void> Function(String orderId)? onConfirmReceived;

  const OrderCard({super.key, required this.item, this.onCancelOrder, this.onConfirmReceived});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        final orderId = item.id;
        if (orderId == null || orderId.isEmpty) return;
        context.push('/orders/$orderId');
      },
      behavior: HitTestBehavior.opaque,
      child: Container(
        margin: const EdgeInsets.only(bottom: AppSpacing.md),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14)),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildHeaderRow(),
              const SizedBox(height: AppSpacing.sm),
              for (final product in item.products.isEmpty ? const [OrderListProduct()] : item.products)
                Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                  child: _buildProductRow(product),
                ),
              _buildStatusBadgeRow(),
              const SizedBox(height: AppSpacing.sm),
              SizedBox(height: 30, child: _buildMetaRow()),
              if (item.actions.isNotEmpty) ...[const SizedBox(height: AppSpacing.sm), _buildActionButtonsRow(context)],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeaderRow() {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: Text(
            '${_orderPrefix(item.typeCode)}${item.orderNo ?? '—'}',
            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w400, color: AppColors.primary),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            softWrap: false,
          ),
        ),
        const SizedBox(width: 8),
        Text(
          item.statusLabel,
          textAlign: TextAlign.end,
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w400, color: AppColors.serviceButtonRed),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          softWrap: false,
        ),
      ],
    );
  }

  Widget _buildProductRow(OrderListProduct product) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(AppRadius.sm),
          child: SizedBox(
            width: 100,
            height: 100,
            child: product.image == null
                ? const ColoredBox(
                    color: AppColors.servicePageBackground,
                    child: Center(child: Icon(Icons.broken_image_outlined, size: 48, color: AppColors.onSurfaceVariant)),
                  )
                : AppNetworkImage(url: product.image!, width: 100, height: 100, fit: BoxFit.cover),
          ),
        ),
        const SizedBox(width: 13),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                product.name ?? '商品名称',
                style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500, color: AppColors.onSurface, height: 1.3),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 5),
              _buildSpecTags(product),
            ],
          ),
        ),
        const SizedBox(width: 10),
        Flexible(
          flex: 0,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              _buildProductPrice(product),
              const SizedBox(height: 6),
              Text('×${product.quantity ?? 'j'}', style: const TextStyle(fontSize: 12, color: Color(0xFF8E8E97))),
            ],
          ),
        ),
      ],
    );
  }

  Widget _specTag(String label) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
    decoration: BoxDecoration(
      border: Border.all(color: AppColors.serviceButtonRed, width: 0.8),
      borderRadius: BorderRadius.circular(AppRadius.xs),
    ),
    child: Text(label, style: const TextStyle(fontSize: 10, color: AppColors.serviceButtonRed)),
  );

  Widget _buildStatusBadgeRow() {
    return Container(
      width: double.infinity,
      constraints: const BoxConstraints(minHeight: 44),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(color: AppColors.servicePageBackground, borderRadius: BorderRadius.circular(AppRadius.sm)),
      child: Row(
        children: [
          Expanded(
            child: Text(item.statusLabel, style: const TextStyle(fontSize: 14, color: AppColors.onSurface)),
          ),
          const Icon(Icons.chevron_right, size: 18, color: Color(0xFF8E8E97)),
        ],
      ),
    );
  }

  Widget _buildMetaRow() {
    final createdAt = item.createdAt;
    final time = createdAt == null
        ? '暂无'
        : '${createdAt.year}-${_pad(createdAt.month)}-${_pad(createdAt.day)}  ${_pad(createdAt.hour)}:${_pad(createdAt.minute)}:${_pad(createdAt.second)}';
    final isCreditOrder = const [2, 7, 25].contains(item.typeCode);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: Text(
            isCreditOrder ? '兑换时间: $time' : '下单时间: $time',
            style: const TextStyle(fontSize: 14, color: Color(0xFF8E8E97)),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        const SizedBox(width: 12),
        _buildTotalPrice(),
      ],
    );
  }

  static String _pad(int value) => value.toString().padLeft(2, '0');

  static String _orderPrefix(int? typeCode) {
    if (const [2, 7, 25].contains(typeCode)) return '积分订单编号：';
    if (typeCode == 9 || typeCode == 23) return '服务订单编号：';
    return '商城订单编号：';
  }

  Widget _buildSpecTags(OrderListProduct product) {
    final parameters = <String, String>{for (final parameter in product.parameters) parameter.name.trim(): parameter.value.trim()};
    final degree = parameters['度数'];
    final flavor = parameters['香型'];
    final tags = <String>[if (degree != null && degree.isNotEmpty) _degreeLabel(degree), if (flavor != null && flavor.isNotEmpty) flavor];
    if (tags.isEmpty) return const SizedBox.shrink();
    return Wrap(spacing: 6, children: tags.map(_specTag).toList());
  }

  static String _degreeLabel(String value) {
    final trimmed = value.trim();
    if (trimmed.endsWith('°') || trimmed.endsWith('度')) {
      return '${trimmed.substring(0, trimmed.length - 1)}%vol';
    }
    return trimmed;
  }

  Widget _buildProductPrice(OrderListProduct product) {
    // 商品行展示单价：积分订单取 creditprice（积分价格），现金订单取 shopprice/price；
    // payamountdescr 是应付小计（整行金额），只在总计处展示。
    if (item.isCreditOrder == true) {
      final creditPrice = product.creditPrice;
      if (creditPrice == null) {
        return const Text('—', style: TextStyle(fontSize: 14, color: AppColors.onSurface));
      }
      return _amountDescriptionText('$creditPrice青稞粒', mainFontSize: 14);
    }
    if (product.priceCents == null) {
      return const Text('—', style: TextStyle(fontSize: 14, color: AppColors.onSurface));
    }
    final absolute = product.priceCents!.abs();
    return Text(
      '${product.priceCents! < 0 ? '-' : ''}¥${absolute ~/ 100}.${_pad(absolute % 100)}',
      style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.onSurface),
    );
  }

  Widget _amountDescriptionText(String value, {required double mainFontSize}) {
    return OrderAmountText(value: value, mainFontSize: mainFontSize);
  }

  Widget _buildTotalPrice() {
    final payAmountDescription = item.payAmountDescription ?? (item.products.isNotEmpty ? item.products.first.payAmountDescription : null);
    if (payAmountDescription != null) {
      return Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.baseline,
        textBaseline: TextBaseline.alphabetic,
        children: [
          const Text('总计: ', style: TextStyle(fontSize: 14, color: AppColors.onSurface)),
          _amountDescriptionText(payAmountDescription, mainFontSize: 14),
        ],
      );
    }
    if (item.isCreditOrder == true) {
      return RichText(
        text: TextSpan(
          style: const TextStyle(color: AppColors.onSurface),
          children: [
            const TextSpan(text: '总计: ', style: TextStyle(fontSize: 14)),
            TextSpan(
              text: '${item.consumedPoints ?? '—'}积分',
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
            ),
          ],
        ),
      );
    }
    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.baseline,
      textBaseline: TextBaseline.alphabetic,
      children: [
        const Text('总计: ', style: TextStyle(fontSize: 14, color: AppColors.onSurface)),
        _moneyText(item.amountCents, mainFontSize: 14),
      ],
    );
  }

  Widget _moneyText(int? cents, {required double mainFontSize}) {
    if (cents == null) return const Text('—', style: TextStyle(fontSize: 14, color: AppColors.onSurface));
    final absolute = cents.abs();
    final prefix = cents < 0 ? '-¥' : '¥';
    return RichText(
      text: TextSpan(
        style: const TextStyle(color: AppColors.onSurface),
        children: [
          TextSpan(
            text: prefix,
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
          ),
          TextSpan(
            text: '${absolute ~/ 100}',
            style: TextStyle(fontSize: mainFontSize, fontWeight: FontWeight.w600),
          ),
          TextSpan(
            text: '.${_pad(absolute % 100)}',
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }

  Widget _buildActionButtonsRow(BuildContext context) {
    // 申请售后功能暂时保留数据映射，但不在订单列表展示入口。
    final visibleActions = item.actions.where((action) => action != OrderListAction.afterSale).toList();
    if (visibleActions.isEmpty) return const SizedBox.shrink();

    return Align(
      alignment: Alignment.centerRight,
      child: Wrap(
        spacing: AppSpacing.sm,
        runSpacing: AppSpacing.sm,
        alignment: WrapAlignment.end,
        children: visibleActions.map((action) => _buildButton(context, action)).toList(),
      ),
    );
  }

  Widget _buildButton(BuildContext context, OrderListAction action) {
    return GestureDetector(
      onTap: () {
        if (action == OrderListAction.cancel) {
          _confirmCancel(context);
        } else if (action == OrderListAction.confirm) {
          _confirmReceived(context);
        }
      },
      child: Container(
        height: 44,
        width: 96,
        decoration: action.isPrimary
            ? BoxDecoration(
                gradient: const LinearGradient(
                  colors: [AppColors.serviceCtaGradStart, AppColors.primary],
                  begin: Alignment.centerLeft,
                  end: Alignment.centerRight,
                ),
                borderRadius: BorderRadius.circular(999),
              )
            : BoxDecoration(color: AppColors.servicePageBackground, borderRadius: BorderRadius.circular(999)),
        child: Center(
          child: Text(
            action.label,
            style: TextStyle(
              fontSize: 16,
              fontWeight: action.isPrimary ? FontWeight.w500 : FontWeight.w400,
              color: action.isPrimary ? Colors.white : AppColors.onSurface,
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _confirmCancel(BuildContext context) async {
    final orderId = item.id;
    if (orderId == null || orderId.isEmpty || onCancelOrder == null) return;

    final confirmed = await showCancelOrderConfirmDialog(context);
    if (!confirmed || !context.mounted) return;

    try {
      await onCancelOrder!(orderId);
      if (!context.mounted) return;
      AppToast.show(context, '订单已取消');
    } catch (error) {
      if (!context.mounted) return;
      final message = error is NetworkException ? error.message : '请稍后重试';
      AppToast.show(context, '取消订单失败：$message');
    }
  }

  Future<void> _confirmReceived(BuildContext context) async {
    final orderId = item.id;
    if (orderId == null || orderId.isEmpty || onConfirmReceived == null) return;

    final confirmed = await showDialog<bool>(
      context: context,
      barrierColor: const Color(0x4D000000),
      builder: (dialogContext) => DialogOffFold(
        child: Dialog(
          elevation: 0,
          backgroundColor: Colors.transparent,
          insetPadding: const EdgeInsets.symmetric(horizontal: 13),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 414, minHeight: 207, maxHeight: 207),
            child: _CancelOrderDialog(
              title: '你确定已收到货了吗？',
              onCancel: () => Navigator.of(dialogContext).pop(false),
              onConfirm: () => Navigator.of(dialogContext).pop(true),
            ),
          ),
        ),
      ),
    );
    if (confirmed != true || !context.mounted) return;

    try {
      await onConfirmReceived!(orderId);
      if (!context.mounted) return;
      AppToast.show(context, '已确认收货');
    } catch (error) {
      if (!context.mounted) return;
      final message = error is NetworkException ? error.message : '请稍后重试';
      AppToast.show(context, '确认收货失败：$message');
    }
  }
}

/// 取消订单二次确认弹窗，列表页与订单详情页共用。返回是否确认取消。
Future<bool> showCancelOrderConfirmDialog(BuildContext context) async {
  final confirmed = await showDialog<bool>(
    context: context,
    barrierColor: const Color(0x4D000000),
    barrierDismissible: true,
    builder: (dialogContext) => DialogOffFold(
      child: Dialog(
        elevation: 0,
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.symmetric(horizontal: 13),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 414, minHeight: 140, maxHeight: 140),
          child: _CancelOrderDialog(
            compact: true,
            onCancel: () => Navigator.of(dialogContext).pop(false),
            onConfirm: () => Navigator.of(dialogContext).pop(true),
          ),
        ),
      ),
    ),
  );
  return confirmed == true;
}

class _CancelOrderDialog extends StatelessWidget {
  final String title;
  final VoidCallback onCancel;
  final VoidCallback onConfirm;

  /// 紧凑样式（取消订单弹窗使用）：更矮的高度、更小的字号，适配小屏设备
  final bool compact;

  const _CancelOrderDialog({this.title = '你确定要取消订单吗？', required this.onCancel, required this.onConfirm, this.compact = false});

  @override
  Widget build(BuildContext context) {
    final titleFontSize = compact ? 18.0 : 20.0;
    final buttonFontSize = compact ? 22.0 : 24.0;
    final titlePaddingTop = compact ? 24.0 : 48.0;
    final buttonAreaHeight = compact ? 52.0 : 79.0;

    return DecoratedBox(
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14)),
      child: Column(
        children: [
          Padding(
            padding: EdgeInsets.only(top: titlePaddingTop),
            child: Text(
              title,
              style: TextStyle(fontSize: titleFontSize, height: 1.4, fontWeight: FontWeight.w500, color: Colors.black),
            ),
          ),
          const Spacer(),
          SizedBox(
            height: buttonAreaHeight,
            child: DecoratedBox(
              decoration: const BoxDecoration(
                border: Border(top: BorderSide(color: Color(0xFFE5E5E5))),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: _CancelOrderDialogButton(label: '取消', color: Color(0xFF8E8E93), onPressed: onCancel, fontSize: buttonFontSize),
                  ),
                  const SizedBox(
                    height: double.infinity,
                    child: VerticalDivider(width: 1, thickness: 1, color: Color(0xFFE5E5E5)),
                  ),
                  Expanded(
                    child: _CancelOrderDialogButton(label: '确认', color: AppColors.primary, onPressed: onConfirm, fontSize: buttonFontSize),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CancelOrderDialogButton extends StatelessWidget {
  final String label;
  final Color color;
  final VoidCallback onPressed;
  final double fontSize;

  const _CancelOrderDialogButton({required this.label, required this.color, required this.onPressed, this.fontSize = 24});

  @override
  Widget build(BuildContext context) {
    return TextButton(
      onPressed: onPressed,
      style: TextButton.styleFrom(
        foregroundColor: color,
        shape: const RoundedRectangleBorder(),
        textStyle: TextStyle(fontSize: fontSize, height: 1.4, fontWeight: FontWeight.w500),
      ),
      child: Text(label),
    );
  }
}

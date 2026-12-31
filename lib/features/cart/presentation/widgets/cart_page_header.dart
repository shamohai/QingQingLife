import 'package:flutter/material.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../core/widgets/app_page_header.dart';
import '../../../../core/widgets/duo_bar_inset.dart';
import 'cart_design_tokens.dart';

class CartPageHeader extends StatelessWidget {
  const CartPageHeader({
    super.key,
    required this.address,
    required this.isManaging,
    required this.hasItems,
    required this.onBack,
    required this.onAddressTap,
    required this.onManageTap,
  });

  final String address;
  final bool isManaging;
  final bool hasItems;
  final VoidCallback onBack;
  final VoidCallback onAddressTap;
  final VoidCallback onManageTap;

  @override
  Widget build(BuildContext context) {
    return DuoBarInset(
      borderRadius: const BorderRadius.vertical(bottom: Radius.circular(18)),
      child: DecoratedBox(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(bottom: Radius.circular(18)),
        ),
        child: SafeArea(
          bottom: false,
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 8, right: 15),
                child: AppPageHeader(
                  title: '购物车',
                  onBack: onBack,
                  titleStyle: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600, color: AppColors.onSurface),
                  right: hasItems
                      ? GestureDetector(
                          onTap: onManageTap,
                          child: Text(
                            isManaging ? '完成' : '管理',
                            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w400, color: AppColors.onSurface),
                          ),
                        )
                      : null,
                ),
              ),
              Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: onAddressTap,
                  child: SizedBox(
                    height: 42,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(24, 0, 18, 8),
                      child: Row(
                        children: [
                          const Icon(Icons.location_on_outlined, size: 23, color: Color(0xFF5373BC)),
                          const SizedBox(width: 5),
                          Expanded(
                            child: Text(
                              address,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(color: CartDesignTokens.muted, fontSize: 14, height: 1.2, fontWeight: FontWeight.w400),
                            ),
                          ),
                          const Icon(Icons.keyboard_arrow_down_rounded, size: 24, color: CartDesignTokens.muted),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

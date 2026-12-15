import 'package:flutter_widget_from_html/flutter_widget_from_html.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../app/router/auth_redirect.dart';
import '../../../../app/config/app_config.dart';
import '../../../../app/theme/app_breakpoints.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_radius.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_text_styles.dart';
import '../../../../core/providers/session_provider.dart';
import '../../../../core/widgets/app_error.dart';
import '../../../../core/widgets/app_image.dart';
import '../../../../core/widgets/app_loading.dart';
import '../../../../core/widgets/duo_bar_inset.dart';
import '../../../../core/widgets/right_bar_inset_padding.dart';
import '../providers/share_cart_template_detail_provider.dart';
import '../../domain/models/share_cart_template_detail_model.dart';
import '../../../../features/points/mall/presentation/utils/butler_mini_program_launcher.dart';

/// 购酒享服务模板详情页面
///
/// 路由: /service/template/:id/:userServiceId
/// 进入方式: 从服务中心「购酒享服务」列表页点击跳转（传递 templateId 和 userServiceId）
///
/// 数据来源：接口 POST /api/groupMall/shareCart/gettemplatedetail
///
/// 页面结构（蓝湖设计稿还原 + 接口数据）：
///   - AppBar：返回图标 + 动态标题（取自模板名称）
///   - Banner：headImg 网络图片，高度自适应，底部圆角
///   - 白色信息卡片：大标题「服务简介」+ 蓝色渐变指示条 + 接口 requirements 文案
///   - 详情富文本：HtmlWidget 渲染 descriptionHtml
///   - 客服信息区：二维码 + 电话
///   - 底部固定栏：渐变胶囊按钮「立即加购」→ 跳转 /service/cart?templateId=xxx
class ServiceTemplateDetailPage extends ConsumerStatefulWidget {
  final int templateId;
  final int userServiceId;

  const ServiceTemplateDetailPage({super.key, required this.templateId, required this.userServiceId});

  @override
  ConsumerState<ServiceTemplateDetailPage> createState() => _ServiceTemplateDetailPageState();
}

class _ServiceTemplateDetailPageState extends ConsumerState<ServiceTemplateDetailPage> {
  @override
  Widget build(BuildContext context) {
    final detailAsync = ref.watch(shareCartTemplateDetailProvider(widget.templateId));
    final bottomInset = MediaQuery.viewPaddingOf(context).bottom;

    return Scaffold(
      backgroundColor: AppColors.servicePageBackground,
      appBar: _buildAppBar(context),
      body: RightBarInsetPadding(
        child: SafeArea(
          top: false,
          child: detailAsync.when(
            loading: () => const Center(child: AppLoading()),
            error: (_, _) => Center(
              child: AppError(message: '加载失败，请稍后重试', onRetry: () => ref.invalidate(shareCartTemplateDetailProvider(widget.templateId))),
            ),
            data: (detail) => _buildBody(detail, bottomInset),
          ),
        ),
      ),
      bottomNavigationBar: detailAsync.maybeWhen(
        data: (detail) => RightBarInsetPadding(child: _buildBottomBar(context, detail)),
        orElse: () => null,
      ),
    );
  }

  /// AppBar：动态标题取自模板名称
  PreferredSizeWidget _buildAppBar(BuildContext context) {
    return AppBar(
      backgroundColor: AppColors.servicePageBackground,
      elevation: 0,
      scrolledUnderElevation: 0,
      leadingWidth: 52,
      leading: IconButton(
        icon: const Icon(Icons.arrow_back_ios_new, color: Colors.black, size: 22),
        onPressed: () => Navigator.of(context).pop(),
        padding: EdgeInsets.zero,
        constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
      ),
      title: Text('服务详情', style: AppTextStyles.headlineSmall.copyWith(fontSize: 18, color: Colors.black)),
      centerTitle: false,
    );
  }

  /// 主体内容：Banner + 白色信息卡片 + 详情富文本 + 客服信息区
  Widget _buildBody(ShareCartTemplateDetail detail, double bottomInset) {
    final headImg = detail.headImg;
    final requirements = detail.requirements;
    final descriptionHtml = detail.descriptionHtml;
    final contactRemark = detail.contactRemark;
    final contacttPhone = detail.contacttPhone;

    return CustomScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      slivers: [
        // ── Section A: Banner（高度自适应，根据图片宽高比计算）──
        SliverToBoxAdapter(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final bannerHeight = (constraints.maxWidth - 28) * (230 / 414);
              return Container(
                margin: const EdgeInsets.symmetric(horizontal: AppSpacing.compactPageMargin),
                decoration: BoxDecoration(borderRadius: BorderRadius.circular(AppRadius.md)),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(AppRadius.sm),
                  child: AppNetworkImage(
                    url: headImg.isNotEmpty ? headImg : 'assets/images/service/service_goujiu.webp',
                    height: bannerHeight,
                    fit: BoxFit.cover,
                  ),
                ),
              );
            },
          ),
        ),
        // ── Section B: 白色信息卡片 ──
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(AppSpacing.compactPageMargin, AppSpacing.sm, AppSpacing.compactPageMargin, 0),
          sliver: SliverToBoxAdapter(
            child: Container(
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(AppRadius.sm)),
              padding: const EdgeInsets.fromLTRB(19, 10, 19, AppSpacing.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    height: 43,
                    child: Stack(
                      clipBehavior: Clip.none,
                      children: [
                        Positioned(
                          left: 0,
                          top: 25,
                          child: Container(
                            width: 94,
                            height: 7,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(AppRadius.round),
                              gradient: const LinearGradient(colors: [AppColors.serviceProjectBlue, Color(0x00F3F5F7)]),
                            ),
                          ),
                        ),
                        Text(
                          '服务简介',
                          style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w600, color: Colors.black, height: 1.5),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                  if (requirements.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      child: Text(
                        requirements,
                        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w400, color: Colors.black, height: 1.5),
                      ),
                    ),
                  // 详情富文本：HtmlWidget 渲染 descriptionHtml
                  if (descriptionHtml.isNotEmpty) ...[const SizedBox(height: 18), _buildHtmlWidget(descriptionHtml)],
                ],
              ),
            ),
          ),
        ),
        // ── Section C: 客服信息区（时间/电话左侧 + 联系客服按钮右侧）──
        if (contactRemark.isNotEmpty || contacttPhone.isNotEmpty || detail.workWxMpPath.isNotEmpty)
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.compactPageMargin,
              AppSpacing.sm,
              AppSpacing.compactPageMargin,
              0,
            ),
            sliver: SliverToBoxAdapter(
              child: Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(AppRadius.sm),
                ),
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    // 左侧：时间备注 + 电话（蓝色可点击拨号）
                    if (contactRemark.isNotEmpty || contacttPhone.isNotEmpty)
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (contactRemark.isNotEmpty)
                              Text(
                                contactRemark,
                                style: const TextStyle(
                                  fontSize: 14,
                                  color: Colors.black54,
                                  height: 1.4,
                                ),
                              ),
                            if (contacttPhone.isNotEmpty) ...[
                              const SizedBox(height: 4),
                              GestureDetector(
                                onTap: () => _launchPhone(contacttPhone),
                                child: Text(
                                  contacttPhone,
                                  style: TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.serviceTabActive,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    // 右侧：联系客服按钮
                    if (detail.workWxMpPath.isNotEmpty) ...[
                      const SizedBox(width: AppSpacing.md),
                      _ContactCustomerServiceButton(workWxMpPath: detail.workWxMpPath),
                    ],
                  ],
                ),
              ),
            ),
          ),
        // 底部留白，确保最后一项内容不被底部栏遮挡
        SliverToBoxAdapter(child: SizedBox(height: 88 + bottomInset)),
      ],
    );
  }

  /// HtmlWidget 渲染详情富文本 HTML，高度随内容自动适应
  Widget _buildHtmlWidget(String html) {
    return HtmlWidget(
      _removeTableFixedHeights(html),
      baseUrl: Uri.parse(AppConfig.baseUrl),
      textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w400, color: Colors.black, height: 1.5),
      // 兜底：通过 customStylesBuilder 再次确保单元格高度自适应
      customStylesBuilder: (element) {
        final tag = element.localName;
        if (tag == 'td' || tag == 'th') {
          return {'height': 'auto', 'min-height': '0', 'vertical-align': 'top'};
        }
        return null;
      },
    );
  }

  /// 预处理 HTML：移除 table/tr/td/th 的固定 height 样式
  /// 解决 flutter_widget_from_html 解析后仍施加固定高度约束导致溢出
  String _removeTableFixedHeights(String html) {
    return html
        // 移除 tr 的 height 样式
        .replaceAllMapped(RegExp(r'(<tr[^>]*\s)height\s*:\s*\d+px([^>]*>)'), (m) => '${m.group(1)}${m.group(2)}')
        .replaceAllMapped(RegExp(r'(<tr[^>]*\s)style\s*=\s*"([^"]*?)height\s*:\s*\d+px([^"]*?)"'), (m) {
          final style = m.group(2)!.replaceAll(RegExp(r'height\s*:\s*\d+px\s*;?'), '');
          return '${m.group(1)}style="$style"${m.group(3)}';
        })
        // 移除 td/th 的 height 样式
        .replaceAllMapped(RegExp(r'(<t[dh][^>]*\s)height\s*:\s*\d+px([^>]*>)'), (m) => '${m.group(1)}${m.group(2)}')
        .replaceAllMapped(RegExp(r'(<t[dh][^>]*\s)style\s*=\s*"([^"]*?)height\s*:\s*\d+px([^"]*?)"'), (m) {
          final style = m.group(2)!.replaceAll(RegExp(r'height\s*:\s*\d+px\s*;?'), '');
          return '${m.group(1)}style="$style"${m.group(3)}';
        });
  }

  /// 点击「立即加购」前校验登录状态
  Future<void> _onAddToCartTap(BuildContext context, WidgetRef ref, String headImg, int cartId) async {
    // 检查登录状态
    final session = ref.read(sessionProvider.notifier);
    await session.ensureInitialized();
    final isLoggedIn = ref.read(sessionProvider) == SessionState.authenticated;

    if (!context.mounted) return;

    if (!isLoggedIn) {
      // 未登录：跳转登录页，登录后返回当前页面
      final returnTo = GoRouterState.of(context).uri.toString();
      GoRouter.of(context).push(loginLocationFor(returnTo));
      return;
    }

    // 已登录：跳转购物车页面
    if (!context.mounted) return;
    final encodedHeadImg = Uri.encodeComponent(headImg);
    final uri = '/service/cart?templateId=${widget.templateId}&userServiceId=${widget.userServiceId}&headImg=$encodedHeadImg&cartId=$cartId';
    context.push(uri);
  }

  /// 底部固定操作栏：白色背景 + 向上阴影 + 渐变胶囊按钮
  Widget _buildBottomBar(BuildContext context, ShareCartTemplateDetail detail) {
    final headImg = detail.headImg;
    final cartId = detail.cartInfo?.cartId ?? 0;
    // Duo 竖栏模式下按钮与正文卡片左右对齐；普通手机保持 30 的设计留白。
    final double sidePadding = AppBreakpoints.hasRightSidebar(context) ? 0 : 30;

    return DuoBarInset(
      borderRadius: BorderRadius.circular(AppRadius.sm),
      child: SafeArea(
        top: false,
        bottom: true,
        child: Container(
          height: 80,
          decoration: const BoxDecoration(
            color: Colors.white,
            boxShadow: [BoxShadow(color: Color(0x1A000000), blurRadius: 4, offset: Offset(0, -2))],
          ),
          child: Center(
            // 横向 30 的留白取代原先按整屏宽计算的 btnWidth，竖栏让开后按钮仍随可用宽度自适应
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: sidePadding),
              child: GestureDetector(
                onTap: () => _onAddToCartTap(context, ref, headImg, cartId),
                child: Container(
                  width: double.infinity,
                  height: 51,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(AppRadius.round),
                    gradient: const LinearGradient(
                      begin: Alignment.centerLeft,
                      end: Alignment.centerRight,
                      colors: [AppColors.serviceTabActive, AppColors.serviceCtaGradStart],
                    ),
                  ),
                  child: const Center(
                    child: Text(
                      '立即加购',
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.w500, color: Colors.white),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

            /// 右侧「联系客服」按钮：点击跳转微信企业客服小程序
            class _ContactCustomerServiceButton extends StatefulWidget {
              final String workWxMpPath;

              const _ContactCustomerServiceButton({required this.workWxMpPath});

              @override
              State<_ContactCustomerServiceButton> createState() => _ContactCustomerServiceButtonState();
            }

            class _ContactCustomerServiceButtonState extends State<_ContactCustomerServiceButton> {
              bool _opening = false;

              Future<void> _onTap() async {
                if (_opening) return;
                setState(() => _opening = true);
                try {
                  await launchMiniProgramPath(
                    context,
                    path: widget.workWxMpPath,
                    serviceName: '微信客服',
                  );
                } finally {
                  if (mounted) setState(() => _opening = false);
                }
              }

              @override
              Widget build(BuildContext context) {
                return SizedBox(
                  child: FilledButton(
                    onPressed: _opening ? null : _onTap,
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.serviceProjectBlue,
                      foregroundColor: Colors.white,
                      disabledBackgroundColor: AppColors.serviceProjectBlue,
                      disabledForegroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg, vertical: AppSpacing.lg),
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.round)),
                    ),
                    child: _opening
                        ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                        : const Text('联系客服'),
                  ),
                );
              }
            }

            /// 拨打电话
            Future<void> _launchPhone(String phone) async {
              final uri = Uri(scheme: 'tel', path: phone.trim());
              if (await canLaunchUrl(uri)) {
                await launchUrl(uri);
              }
            }

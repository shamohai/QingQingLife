import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:package_info_plus/package_info_plus.dart';

import 'package:qingqinglife/app/theme/app_spacing.dart';
import 'package:qingqinglife/core/logging/app_logger.dart';

import '../../../../app/router/route_names.dart';
import '../../../../core/network/providers.dart';
import '../../../../core/update/providers/app_update_provider.dart';
import '../../../../core/update/widgets/app_update_dialog.dart';
import '../../../../core/widgets/app_page_header.dart';
import '../../../../core/widgets/right_bar_inset_padding.dart';
import '../../../../core/widgets/app_toast.dart';
import '../../../../app/theme/app_colors.dart';

/// 关于我们页（/member/about-us）
///
/// 入口：「我的」页常用功能宫格「关于我们」（ProfileFeatureGrid）。
///
/// 结构（设计稿）：
///   浅灰渐变背景 → 返回栏「关于我们」→ 品牌 Logo（虚线框 + 竖排字 + 印章圆环）
///   → 版本号 → 链接卡片（检查更新 / 用户服务协议 / 用户隐私政策）→ 备案号
///   → 底部湖面插画（全宽、贴近屏幕底部，下方为留白）。
///
/// 说明：
///   - 版本号通过 package_info_plus 读取当前实际安装版本名；
///     品牌 Logo 使用应用图标资源 assets/icon/logo.png（pubspec 已注册 assets/icon/）。
///   - 用户服务协议与隐私政策通过 App 内 H5 页面打开。
///   - 「检查更新」复用启动弹窗的 CheckUpdate 逻辑：有新版弹出同一个更新弹窗，
///     无新版提示「当前已是最新版本」。主动检查会重新请求接口，且不受「今日不再提醒」影响。
///   - 底部湖面插画取自设计稿切图 assets/images/member/about_lake_bg.png。
class AboutUsPage extends ConsumerStatefulWidget {
  const AboutUsPage({super.key});

  @override
  ConsumerState<AboutUsPage> createState() => _AboutUsPageState();
}

class _AboutUsPageState extends ConsumerState<AboutUsPage> {
  String _version = '';
  bool _isChecking = false;

  @override
  void initState() {
    super.initState();
    _loadVersion();
  }

  Future<void> _loadVersion() async {
    try {
      final info = await PackageInfo.fromPlatform();
      if (!mounted) return;
      setState(() => _version = '${info.version}.${info.buildNumber}');
    } catch (e) {
      AppLogger.warning('读取版本号失败', module: 'about_us', error: e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final rightInset = RightBarInsetPadding.insetOf(context);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: Colors.white,
        body: Stack(
          fit: StackFit.expand,
          children: [
            // ── 背景：浅灰渐变（底部渐白，承接插画下方留白）─────────────
            Positioned.fill(child: _buildBackground()),

            // ── 底部湖面插画（全宽，与屏幕底部留白同设计稿）─────────────
            Positioned(
              left: 0,
              right: rightInset,
              bottom: 51,
              child: IgnorePointer(
                child: Image.asset('assets/images/member/about_lake_bg.png', width: double.infinity, fit: BoxFit.fitWidth),
              ),
            ),

            // ── 前景内容 ───────────────────────────────────────────────
            RightBarInsetPadding(
              child: SafeArea(
                bottom: false,
                child: SingleChildScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  child: Column(
                    children: [
                      _buildNavBar(context),
                      const SizedBox(height: 42),
                      Image.asset('assets/icon/logo.png', width: 101.5, height: 101.5, fit: BoxFit.contain),
                      const SizedBox(height: 13.3),
                      Text(
                        '版本号 ${_version.isEmpty ? '—' : _version}',
                        style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w400, color: Color(0xFF8E8E93), height: 1.2),
                      ),
                      const SizedBox(height: 40.1),
                      _buildLinkCard(context),
                      const SizedBox(height: 14.5),
                      const Text(
                        'APP备案服务号：青ICP备案0506767778号-41A',
                        style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w400, color: Color(0xFF8E8E93), height: 1.2),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// 背景：顶浅灰 → 中段保持 → 底部渐白（湖面插画下方为白色留白）
  Widget _buildBackground() {
    return const DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          stops: [0, 0.4, 0.65, 0.94],
          colors: [AppColors.servicePageBackground, AppColors.servicePageBackground, Color(0xFFF2F4F6), Color(0xFFFFFFFF)],
        ),
      ),
    );
  }

  /// 返回栏（黑字标题，页面为浅色底）
  Widget _buildNavBar(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.pageTopGap),
      child: AppPageHeader(
        title: '关于我们',
        onBack: () => context.pop(),
        titleStyle: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w400, color: Color(0xFF000000), height: 1.2),
        iconColor: const Color(0xFF000000),
        backgroundColor: Colors.transparent,
        titleSpacing: 0,
      ),
    );
  }

  /// 链接卡片：白色卡片（直角）+ 检查更新 / 用户服务协议 / 用户隐私政策
  Widget _buildLinkCard(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.compactPageMargin),
      child: Container(
        color: Colors.white,
        child: Column(
          children: [
            _LinkRow(
              label: '检查更新',
              height: 54.6,
              showDivider: true,
              onTap: _isChecking ? () {} : _onCheckUpdate,
              trailing: _isChecking
                  ? const Padding(
                      padding: EdgeInsets.only(right: 4),
                      child: SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2)),
                    )
                  : null,
            ),
            _LinkRow(label: '用户服务协议', height: 57.5, showDivider: true, onTap: () => _openAgreement(context, RouteNames.userServiceAgreementUrl, '用户服务协议')),
            _LinkRow(label: '用户隐私政策', height: 57.5, showDivider: false, onTap: () => _openAgreement(context, RouteNames.userPrivacyPolicyUrl, '用户隐私政策')),
          ],
        ),
      ),
    );
  }

  /// 检查更新：与启动弹窗共用 checkAppUpdate，有新版打开同一个弹窗，无新版提示已是最新。
  Future<void> _onCheckUpdate() async {
    if (_isChecking) return;
    setState(() => _isChecking = true);
    try {
      final info = await checkAppUpdate(
        apiClient: ref.read(apiClientProvider),
        storage: ref.read(localStorageProvider),
        forceRefresh: true,
        ignoreDismissedToday: true,
      );
      if (!mounted) return;

      if (info == null) {
        AppToast.show(context, '当前已是最新版本');
        return;
      }

      await showAppUpdateDialog(context, info, onDismissToday: () => ref.read(localStorageProvider).putString(appUpdateDismissedDateKey, todayDateKey()));
    } finally {
      if (mounted) setState(() => _isChecking = false);
    }
  }

  Future<void> _openAgreement(BuildContext context, String url, String title) async {
    final route = Uri(path: RouteNames.webView, queryParameters: {'url': url, 'title': title});
    await context.push(route.toString());
  }
}

/// 列表行：左标题 + 右箭头；分割线内缩（距卡片左右各 10）
class _LinkRow extends StatelessWidget {
  const _LinkRow({required this.label, required this.height, required this.onTap, required this.showDivider, this.trailing});

  final String label;
  final double height;
  final VoidCallback onTap;
  final bool showDivider;

  /// 右侧 widget，默认箭头；检查更新进行中时替换为 loading。
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: SizedBox(
        height: height,
        child: Column(
          children: [
            Expanded(
              child: Padding(
                padding: const EdgeInsets.only(left: 12),
                child: Row(
                  children: [
                    Text(
                      label,
                      style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w400, color: Color(0xFF000000), height: 1.2),
                    ),
                    const Spacer(),
                    trailing ?? const Icon(Icons.chevron_right, size: 28, color: Color(0xFF8E8E93)),
                  ],
                ),
              ),
            ),
            if (showDivider) Container(height: 0.83, margin: const EdgeInsets.symmetric(horizontal: 10), color: const Color(0xFFEEF2F6)),
          ],
        ),
      ),
    );
  }
}

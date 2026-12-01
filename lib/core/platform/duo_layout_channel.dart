import 'package:flutter/services.dart';

/// iPhone Duo 原生布局信息通道。
///
/// 竖栏（摄像头 + 状态栏）的占用高度由 UIKit 的 reservedRegions 给出，不写死。
/// 非 iOS 27.1 或读取失败时返回 0，调用方按 0 处理。
abstract final class DuoLayoutChannel {
  static const MethodChannel _channel = MethodChannel('qingqinglife/duo_layout');

  /// 竖栏占用区域的底边（pt）。
  static Future<double> railTop() async {
    try {
      final value = await _channel.invokeMethod<num>('getRailTop');
      return (value ?? 0).toDouble();
    } on MissingPluginException {
      return 0;
    } on PlatformException {
      return 0;
    }
  }
}

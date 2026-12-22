import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/services.dart';

enum ImageSaveStatus { success, invalidUrl, downloadFailed, tooLarge, permissionDenied, invalidImage, saveFailed, unsupportedPlatform }

class ImageSaveResult {
  final ImageSaveStatus status;
  final String? message;

  const ImageSaveResult(this.status, {this.message});

  bool get isSuccess => status == ImageSaveStatus.success;

  String get userMessage => switch (status) {
    ImageSaveStatus.success => '已保存到相册',
    ImageSaveStatus.permissionDenied => '请在系统设置中允许访问相册后重试',
    ImageSaveStatus.tooLarge => '图片过大，无法保存',
    _ => '保存失败，请稍后重试',
  };
}

/// 将 H5 提供的海报图片保存到系统相册。
///
/// 支持两种来源：
/// - 远程图片 URL：使用独立的 Dio 实例下载，不经过业务接口的加密与签名拦截器；
/// - canvas 导出的 base64 data URL：形如 `data:image/jpeg;base64,...`，直接在本地解码。
class ImageSaveService {
  static const String channelName = 'qingqinglife/image_saver';
  static const MethodChannel _defaultChannel = MethodChannel(channelName);
  static const int maxImageBytes = 20 * 1024 * 1024;
  static final RegExp _imageDataUrlPattern = RegExp(r'^data:image/(?:jpeg|jpg|png|webp);base64,([A-Za-z0-9+/=]+)$');

  final Dio _dio;
  final MethodChannel _channel;

  ImageSaveService({Dio? dio, MethodChannel? channel})
    : _channel = channel ?? _defaultChannel,
      _dio = dio ?? Dio(BaseOptions(connectTimeout: const Duration(seconds: 30), receiveTimeout: const Duration(seconds: 60)));

  Future<ImageSaveResult> saveFromUrl(String rawUrl) async {
    final url = rawUrl.trim();
    if (!_isHttpUrl(url)) {
      return const ImageSaveResult(ImageSaveStatus.invalidUrl);
    }

    final bytes = await _downloadImage(url);
    if (bytes == null) return const ImageSaveResult(ImageSaveStatus.downloadFailed);
    if (bytes.length > maxImageBytes) {
      return const ImageSaveResult(ImageSaveStatus.tooLarge);
    }
    return _saveBytes(bytes);
  }

  /// 保存 canvas 导出的 base64 data URL，如 `data:image/jpeg;base64,/9j/4AAQ...`。
  Future<ImageSaveResult> saveFromDataUrl(String rawDataUrl) async {
    final value = rawDataUrl.trim();
    final match = _imageDataUrlPattern.firstMatch(value);
    if (match == null) {
      return const ImageSaveResult(ImageSaveStatus.invalidImage);
    }

    final payload = match.group(1)!;
    // base64 解码后的字节数约为编码长度的 3/4，先按编码长度预判，避免解码超大报文占用内存。
    if (payload.length > maxImageBytes ~/ 3 * 4 + 4) {
      return const ImageSaveResult(ImageSaveStatus.tooLarge);
    }

    final Uint8List bytes;
    try {
      bytes = base64Decode(payload);
    } on FormatException {
      return const ImageSaveResult(ImageSaveStatus.invalidImage);
    }
    if (bytes.isEmpty) {
      return const ImageSaveResult(ImageSaveStatus.invalidImage);
    }
    if (bytes.length > maxImageBytes) {
      return const ImageSaveResult(ImageSaveStatus.tooLarge);
    }
    return _saveBytes(bytes);
  }

  Future<ImageSaveResult> _saveBytes(Uint8List bytes) async {
    final fileName = 'qingqing_poster_${DateTime.now().millisecondsSinceEpoch}';
    try {
      await _channel.invokeMethod<Object?>('saveImage', <String, Object>{'bytes': bytes, 'fileName': fileName});
      return const ImageSaveResult(ImageSaveStatus.success);
    } on PlatformException catch (e) {
      return switch (e.code) {
        'PERMISSION_DENIED' => const ImageSaveResult(ImageSaveStatus.permissionDenied),
        'INVALID_IMAGE' => const ImageSaveResult(ImageSaveStatus.invalidImage),
        _ => ImageSaveResult(ImageSaveStatus.saveFailed, message: e.message),
      };
    } on MissingPluginException {
      return const ImageSaveResult(ImageSaveStatus.unsupportedPlatform);
    }
  }

  Future<Uint8List?> _downloadImage(String url) async {
    try {
      final response = await _dio.get<List<int>>(url, options: Options(responseType: ResponseType.bytes));
      final data = response.data;
      if (data == null || data.isEmpty) {
        return null;
      }
      return data is Uint8List ? data : Uint8List.fromList(data);
    } on DioException {
      return null;
    } catch (_) {
      return null;
    }
  }

  static bool _isHttpUrl(String value) {
    final uri = Uri.tryParse(value);
    return uri != null && (uri.scheme == 'https' || uri.scheme == 'http') && uri.host.isNotEmpty;
  }
}

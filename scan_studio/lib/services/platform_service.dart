import 'dart:io';

import 'package:flutter/services.dart';

/// Tình trạng Google Play Services trên thiết bị.
class PlayServicesStatus {
  const PlayServicesStatus({
    required this.checked,
    this.servicesAvailable = false,
    this.hasPlayStore = false,
    this.detail = '',
  });

  /// false = không kiểm tra được (không phải Android, lỗi kênh native).
  final bool checked;

  /// GoogleApiAvailability trả về SUCCESS.
  final bool servicesAvailable;

  /// Có ứng dụng Google Play Store (com.android.vending) — cần để tải
  /// module ML Kit/Mobile Vision theo yêu cầu (on-demand).
  final bool hasPlayStore;
  final String detail;

  /// Có thể tải module tải-theo-yêu-cầu (simple_barcode_scanner trên
  /// Android, ML Kit Document Scanner) hay không.
  bool get canDownloadModules => servicesAvailable && hasPlayStore;
}

/// Gọi mã native Android (Kotlin, file MainActivity.kt) qua MethodChannel.
///
/// MethodChannel là "cầu nối" giữa Dart và Kotlin: Dart gửi tên hàm,
/// Kotlin xử lý và trả kết quả về dạng Map.
class PlatformService {
  PlatformService._();

  static const channel = MethodChannel('scan_studio/platform');

  static PlayServicesStatus? _cache;

  static Future<PlayServicesStatus> playServices({bool refresh = false}) async {
    if (!refresh && _cache != null) return _cache!;
    if (!Platform.isAndroid) {
      return const PlayServicesStatus(
        checked: false,
        detail: 'Chỉ kiểm tra được trên Android',
      );
    }
    try {
      final m = await channel.invokeMapMethod<String, Object?>(
        'playServicesStatus',
      );
      final code = m?['code'] as int? ?? -1;
      final status = PlayServicesStatus(
        checked: true,
        servicesAvailable: code == 0,
        hasPlayStore: m?['playStore'] == true,
        detail: m?['message'] as String? ?? 'code=$code',
      );
      return _cache = status;
    } on PlatformException catch (e) {
      return PlayServicesStatus(checked: false, detail: e.message ?? e.code);
    } on MissingPluginException {
      return const PlayServicesStatus(
        checked: false,
        detail: 'Kênh native chưa sẵn sàng',
      );
    }
  }
}

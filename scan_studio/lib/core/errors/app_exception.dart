import 'dart:io';

import 'package:flutter/services.dart';

/// Lỗi có thông điệp thân thiện để hiển thị cho người dùng.
///
/// Các tầng repository/service ném [AppException]; màn hình chỉ việc
/// hiển thị [message] mà không cần biết lỗi gốc là gì.
class AppException implements Exception {
  const AppException(this.message, [this.cause]);

  /// Thông điệp tiếng Việt cho người dùng.
  final String message;

  /// Lỗi gốc (để debug), không hiển thị trực tiếp.
  final Object? cause;

  @override
  String toString() => 'AppException: $message';
}

/// Chuyển một lỗi bất kỳ thành câu tiếng Việt dễ hiểu.
String describeError(Object error) {
  if (error is AppException) return error.message;
  // Lỗi dữ liệu do chính app ném ra (vd. ảnh hỏng) đã có thông điệp tiếng Việt.
  if (error is FormatException) return error.message;
  if (error is FileSystemException) {
    return 'Lỗi đọc/ghi file: ${error.osError?.message ?? error.message}';
  }
  if (error is PlatformException) {
    final msg = error.message ?? error.code;
    if (msg.toLowerCase().contains('cancel')) return 'Đã huỷ thao tác';
    return 'Lỗi hệ thống: $msg';
  }
  return 'Đã xảy ra lỗi không mong muốn';
}

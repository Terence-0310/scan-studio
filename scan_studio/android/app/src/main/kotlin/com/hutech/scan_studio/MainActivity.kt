package com.hutech.scan_studio

import android.content.pm.PackageManager
import com.google.android.gms.common.ConnectionResult
import com.google.android.gms.common.GoogleApiAvailability
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

/**
 * Activity chính. Ngoài phần Flutter mặc định, đăng ký một MethodChannel
 * "scan_studio/platform" để Dart hỏi tình trạng Google Play Services
 * (dùng cho màn hình Kiểm tra khả năng demo và Đề tài 2, 5).
 */
class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "scan_studio/platform")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "playServicesStatus" -> result.success(playServicesStatus())
                    else -> result.notImplemented()
                }
            }
    }

    private fun playServicesStatus(): Map<String, Any> {
        val api = GoogleApiAvailability.getInstance()
        val code = api.isGooglePlayServicesAvailable(this)
        // Image emulator "Google APIs" có gói com.android.vending nhưng chỉ là
        // bản rút gọn LicenseChecker (không có giao diện, không tải được module).
        // Play Store thật luôn có màn hình mở được từ launcher → kiểm tra điều đó.
        val playStore = try {
            packageManager.getPackageInfo("com.android.vending", 0)
            packageManager.getLaunchIntentForPackage("com.android.vending") != null
        } catch (e: PackageManager.NameNotFoundException) {
            false
        }
        val message = if (code == ConnectionResult.SUCCESS) {
            "Google Play Services sẵn sàng"
        } else {
            api.getErrorString(code)
        }
        return mapOf("code" to code, "playStore" to playStore, "message" to message)
    }
}

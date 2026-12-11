# BlueScan Pro

App Flutter quét mã vạch và QR bằng package [`simple_barcode_scanner`](https://pub.dev/packages/simple_barcode_scanner).
Đây là phần của thành viên NguyenThanhDat2059 trong đề tài 10 (thư viện Simple Barcode Scanner),
lấy từ nhánh `feature/simplebarcodescan_NTD`.

## Tính năng

- Quét QR, mã vạch sản phẩm, hoặc nhập mã thủ công.
- Tự phân loại mã: liên kết web, QR thanh toán (VietQR/EMVCo), mã vạch sản phẩm, văn bản.
- Tra tên sản phẩm theo mã vạch qua Open Food Facts (cần Internet).
- Lưu lịch sử quét bằng `shared_preferences`, có thống kê theo loại mã.
- Mở liên kết, sao chép mã, xóa từng mục hoặc toàn bộ lịch sử.

## Chạy

```bash
cd bluescan_pro
flutter pub get
flutter run
flutter test
```

`simple_barcode_scanner` trên Android cần Google Play Services. Trên emulator image
*Google APIs* (không có Play Store) camera quét có thể không mở được; dùng máy thật
hoặc chức năng nhập mã thủ công.

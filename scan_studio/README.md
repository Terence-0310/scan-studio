# scan_studio

Mã nguồn app Android **Scan Studio 2.0** (Flutter). Hướng dẫn đầy đủ nằm ở [README gốc](../README.md) và [docs/SETUP.md](../docs/SETUP.md).

```bash
flutter pub get
flutter run                                                   # emulator / điện thoại
flutter test                                                  # test trên máy tính
flutter test integration_test/app_test.dart -d emulator-5554  # test trên thiết bị
flutter build apk --release
```

Nếu đường dẫn có dấu tiếng Việt hoặc khoảng trắng, chạy qua ổ ảo (`subst`) hoặc dùng các script `.bat` ở thư mục gốc.

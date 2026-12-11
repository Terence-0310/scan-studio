import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:simple_barcode_scanner/simple_barcode_scanner.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:animated_bottom_navigation_bar/animated_bottom_navigation_bar.dart';
import '../models/scan_item.dart';
import '../services/product_lookup_service.dart';
import '../services/scan_storage_service.dart';
import '../theme/app_theme.dart';
import 'home_screen.dart';
import 'history_screen.dart';
import 'analytics_screen.dart';

class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  final ScanStorageService _storage = ScanStorageService();
  List<ScanItem> _items = [];
  int _currentIndex = 0;
  bool _isLoading = true;
  static const List<({IconData icon, String label})> _navItems = [
    (icon: Icons.home_rounded, label: 'Trang chủ'),
    (icon: Icons.receipt_long_rounded, label: 'Lịch sử'),
    (icon: Icons.bar_chart_rounded, label: 'Thống kê'),
    (icon: Icons.settings_outlined, label: 'Cài đặt'),
  ];
  @override
  void initState() {
    super.initState();
    _loadHistory();
  }

  Future<void> _loadHistory() async {
    final data = await _storage.loadItems();
    if (!mounted) return;
    setState(() {
      _items = data;
      _isLoading = false;
    });
  }

  Future<void> _openScanner({
    String title = 'Quét Mã Vạch / QR',
    ScanFormat scanFormat = ScanFormat.ALL_FORMATS,
  }) async {
    final String? result = await SimpleBarcodeScanner.scanBarcode(
      context,
      barcodeAppBar: BarcodeAppBar(
        appBarTitle: title,
        centerTitle: false,
        enableBackButton: true,
        backButtonIcon: const Icon(Icons.arrow_back_ios),
      ),
      lineColor: '#2563EB',
      isShowFlashIcon: true,
      delayMillis: 400,
      cameraFace: CameraFace.back,
      scanFormat: scanFormat,
    );

    if (!mounted) return;
    if (result == null || result.isEmpty || result == '-1') return;

    await _showSaveScanSheet(result);
  }

  Future<void> _openUrl(String rawUrl) async {
    var formatted = rawUrl.trim();
    if (!formatted.toLowerCase().startsWith('http://') &&
        !formatted.toLowerCase().startsWith('https://')) {
      formatted = 'https://$formatted';
    }

    final uri = Uri.tryParse(formatted);
    if (uri == null) return;

    final launched = await launchUrl(
      uri,
      mode: LaunchMode.externalApplication,
    );

    if (!launched && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Không thể mở liên kết này'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Future<void> _showSaveScanSheet(String rawCode) async {
    final newItem = await showModalBottomSheet<ScanItem>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => _SaveScanSheet(
        rawCode: rawCode,
        onOpenUrl: _openUrl,
      ),
    );

    if (newItem != null) {
      setState(() => _items.insert(0, newItem));
      await _storage.saveItems(_items);
    }
  }

  Future<void> _showManualInputDialog() async {
    final codeController = TextEditingController();
    final code = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Nhập mã thủ công'),
        content: TextField(
          controller: codeController,
          autofocus: true,
          decoration: const InputDecoration(
            hintText: 'VD: 8934588012112 hoặc https://...',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Hủy'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.primaryBlue,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(ctx, codeController.text.trim()),
            child: const Text('Tiếp tục'),
          ),
        ],
      ),
    );

    if (code != null && code.isNotEmpty) {
      await _showSaveScanSheet(code);
    }
  }

  Future<void> _deleteItem(String id) async {
    setState(() => _items.removeWhere((e) => e.id == id));
    await _storage.saveItems(_items);
  }

  void _copyCode(String code) {
    Clipboard.setData(ClipboardData(text: code));
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Đã sao chép mã vào bộ nhớ tạm'),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    final pages = [
      HomeScreen(
        items: _items,
        onScanQr: () => _openScanner(
          title: 'Quét mã QR',
          scanFormat: ScanFormat.ONLY_QR_CODE,
        ),
        onScanBarcode: () => _openScanner(
          title: 'Quét mã vạch sản phẩm',
          scanFormat: ScanFormat.ONLY_BARCODE,
        ),
        onManualInput: _showManualInputDialog,
        onSwitchTab: (index) => setState(() => _currentIndex = index),
        onCopyItem: _copyCode,
        onOpenUrl: _openUrl,
        onDeleteItem: _deleteItem,
      ),
      HistoryScreen(
        items: _items,
        onCopyItem: _copyCode,
        onOpenUrl: _openUrl,
        onDeleteItem: _deleteItem,
      ),
      AnalyticsScreen(items: _items),
      _buildProfilePlaceholder(),
    ];

    return Scaffold(
      extendBody: true,
      body: SafeArea(
        bottom: false,
        child: AnimatedSwitcher(
          duration: const Duration(seconds: 1),
          reverseDuration: const Duration(milliseconds: 150),
          switchInCurve: Curves.easeOutCubic,
          switchOutCurve: Curves.easeIn,
          transitionBuilder: (child, animation) {
            final scale = Tween<double>(
              begin: 0.85,
              end: 1.0,
            ).animate(animation);
            return FadeTransition(
              opacity: animation,
              child: ScaleTransition(scale: scale, child: child),
            );
          },
          child: KeyedSubtree(
            key: ValueKey<int>(_currentIndex),
            child: pages[_currentIndex],
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _openScanner(),
        backgroundColor: AppTheme.primaryBlue,
        foregroundColor: Colors.white,
        elevation: 6,
        shape: const CircleBorder(),
        child: const Icon(Icons.qr_code_scanner_rounded, size: 28),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
      bottomNavigationBar: AnimatedBottomNavigationBar.builder(
        itemCount: _navItems.length,
        tabBuilder: (int index, bool isActive) {
          final color =
              isActive ? AppTheme.primaryBlue : AppTheme.textSecondary;
          final item = _navItems[index];
          return Column(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              AnimatedScale(
                scale: isActive ? 1.15 : 1.0,
                duration: const Duration(milliseconds: 220),
                curve: Curves.easeOutBack,
                child: Icon(item.icon, size: 24, color: color),
              ),
              const SizedBox(height: 3),
              Text(
                item.label,
                maxLines: 1,
                style: TextStyle(
                  color: color,
                  fontSize: 11,
                  fontWeight: isActive ? FontWeight.w600 : FontWeight.w400,
                ),
              ),
            ],
          );
        },
        backgroundColor: Colors.white,
        activeIndex: _currentIndex,
        splashColor: AppTheme.primaryBlue,
        splashSpeedInMilliseconds: 300,
        gapLocation: GapLocation.center,
        notchSmoothness: NotchSmoothness.verySmoothEdge,
        leftCornerRadius: 24,
        rightCornerRadius: 24,
        height: 64,
        shadow: const BoxShadow(
          offset: Offset(0, -2),
          blurRadius: 16,
          spreadRadius: 0,
          color: Color(0x14000000),
        ),
        onTap: (index) => setState(() => _currentIndex = index),
      ),
    );
  }

  Widget _buildProfilePlaceholder() {
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        const Text(
          'Cài đặt',
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.bold,
            color: AppTheme.textPrimary,
          ),
        ),
        const SizedBox(height: 16),
        ListTile(
          tileColor: Colors.white,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          leading: const Icon(Icons.delete_sweep_rounded, color: Colors.red),
          title: const Text('Xóa toàn bộ lịch sử quét'),
          subtitle: Text('Hiện đang lưu ${_items.length} mục'),
          onTap: () async {
            setState(() => _items.clear());
            await _storage.saveItems(_items);
          },
        ),
      ],
    );
  }
}

class _SaveScanSheet extends StatefulWidget {
  final String rawCode;
  final ValueChanged<String> onOpenUrl;

  const _SaveScanSheet({
    required this.rawCode,
    required this.onOpenUrl,
  });

  @override
  State<_SaveScanSheet> createState() => _SaveScanSheetState();
}

class _SaveScanSheetState extends State<_SaveScanSheet> {
  late final ScanCategory _category;
  late final TextEditingController _titleController;

  bool _isLookingUp = false;
  bool _copied = false;
  ProductLookupResult? _productInfo;

  @override
  void initState() {
    super.initState();
    _category = ScanItem.detectCategory(widget.rawCode);
    _titleController = TextEditingController(
      text: ScanItem.defaultTitleFor(_category),
    );

    if (_category == ScanCategory.productBarcode) {
      _fetchProductInfo();
    }
  }

  Future<void> _fetchProductInfo() async {
    setState(() => _isLookingUp = true);
    final info = await ProductLookupService.lookupBarcode(widget.rawCode);
    if (!mounted) return;

    setState(() {
      _isLookingUp = false;
      _productInfo = info;
      if (info != null) {
        _titleController.text = info.name;
      }
    });
  }

  Future<void> _copyRawCode() async {
    await Clipboard.setData(ClipboardData(text: widget.rawCode));
    if (!mounted) return;
    setState(() => _copied = true);

    Future.delayed(const Duration(seconds: 2), () {
      if (mounted) {
        setState(() => _copied = false);
      }
    });
  }

  @override
  void dispose() {
    _titleController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 20,
        bottom: MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppTheme.lightBlueBg,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.check_circle_rounded,
                    color: AppTheme.primaryBlue,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    _category == ScanCategory.webUrl
                        ? 'Đã quét liên kết QR'
                        : _category == ScanCategory.productBarcode
                            ? 'Đã quét mã vạch'
                            : 'Quét mã thành công',
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.textPrimary,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // 1. TRƯỜNG HỢP QR DẠNG LINK
            if (_category == ScanCategory.webUrl) ...[
              Material(
                color: AppTheme.lightBlueBg,
                borderRadius: BorderRadius.circular(14),
                child: InkWell(
                  onTap: () => widget.onOpenUrl(widget.rawCode),
                  borderRadius: BorderRadius.circular(14),
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Nhấn vào liên kết để truy cập ngay',
                              style: TextStyle(
                                fontSize: 12,
                                color: AppTheme.textSecondary,
                              ),
                            ),
                            Icon(
                              Icons.open_in_new_rounded,
                              size: 18,
                              color: AppTheme.primaryBlue,
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          widget.rawCode,
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            color: AppTheme.primaryBlue,
                            decoration: TextDecoration.underline,
                            decorationColor: AppTheme.primaryBlue,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: _copyRawCode,
                  icon: Icon(
                    _copied ? Icons.check_rounded : Icons.copy_rounded,
                    size: 18,
                  ),
                  label: Text(
                    _copied ? 'Đã sao chép liên kết' : 'Sao chép liên kết',
                  ),
                  style: OutlinedButton.styleFrom(
                    foregroundColor:
                        _copied ? Colors.green : AppTheme.primaryBlue,
                    side: BorderSide(
                      color: _copied ? Colors.green : AppTheme.primaryBlue,
                    ),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                ),
              ),
            ]

            // 2. TRƯỜNG HỢP MÃ VẠCH SẢN PHẨM
            else if (_category == ScanCategory.productBarcode) ...[
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppTheme.scaffoldBg,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Số mã vạch',
                            style: TextStyle(
                              fontSize: 12,
                              color: AppTheme.textSecondary,
                            ),
                          ),
                          const SizedBox(height: 4),
                          SelectableText(
                            widget.rawCode,
                            style: const TextStyle(
                              fontFamily: 'monospace',
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 1.2,
                              color: AppTheme.primaryDarkBlue,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: _copyRawCode,
                      tooltip: 'Sao chép mã vạch',
                      icon: Icon(
                        _copied ? Icons.check_rounded : Icons.copy_rounded,
                        color: _copied ? Colors.green : AppTheme.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),

              // Chỉ hiện thông tin sản phẩm nếu đang tra hoặc tìm thấy; không có thì bỏ qua
              if (_isLookingUp) ...[
                const SizedBox(height: 12),
                const Row(
                  children: [
                    SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                    SizedBox(width: 10),
                    Text(
                      'Đang kiểm tra thông tin sản phẩm...',
                      style: TextStyle(
                        fontSize: 13,
                        color: AppTheme.textSecondary,
                      ),
                    ),
                  ],
                ),
              ] else if (_productInfo != null) ...[
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppTheme.lightBlueBg,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Row(
                    children: [
                      if (_productInfo!.imageUrl != null) ...[
                        ClipRRect(
                          borderRadius: BorderRadius.circular(10),
                          child: Image.network(
                            _productInfo!.imageUrl!,
                            width: 52,
                            height: 52,
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) => const Icon(
                              Icons.inventory_2_rounded,
                              color: AppTheme.primaryBlue,
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                      ],
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _productInfo!.name,
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                color: AppTheme.textPrimary,
                              ),
                            ),
                            if (_productInfo!.brand != null) ...[
                              const SizedBox(height: 2),
                              Text(
                                'Thương hiệu: ${_productInfo!.brand}',
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: AppTheme.textSecondary,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ]

            // 3. CÁC LOẠI MÃ KHÁC (VĂN BẢN / QR THANH TOÁN)
            else ...[
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppTheme.scaffoldBg,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: SelectableText(
                        widget.rawCode,
                        style: const TextStyle(
                          fontFamily: 'monospace',
                          fontWeight: FontWeight.w600,
                          color: AppTheme.primaryDarkBlue,
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: _copyRawCode,
                      icon: Icon(
                        _copied ? Icons.check_rounded : Icons.copy_rounded,
                        color: _copied ? Colors.green : AppTheme.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],

            const SizedBox(height: 16),
            TextField(
              controller: _titleController,
              decoration: InputDecoration(
                labelText: 'Tên gọi / Ghi chú',
                filled: true,
                fillColor: AppTheme.scaffoldBg,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
            const SizedBox(height: 18),
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.primaryBlue,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                onPressed: () {
                  final item = ScanItem(
                    id: DateTime.now().millisecondsSinceEpoch.toString(),
                    rawCode: widget.rawCode,
                    title: _titleController.text.trim().isEmpty
                        ? ScanItem.defaultTitleFor(_category)
                        : _titleController.text.trim(),
                    category: _category,
                    amount: 0,
                    scannedAt: DateTime.now(),
                    brand: _productInfo?.brand,
                    imageUrl: _productInfo?.imageUrl,
                  );
                  Navigator.pop(context, item);
                },
                child: const Text(
                  'Lưu vào lịch sử',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

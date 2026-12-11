import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/scan_item.dart';
import '../theme/app_theme.dart';

class HomeScreen extends StatelessWidget {
  final List<ScanItem> items;
  final VoidCallback onScanQr;
  final VoidCallback onScanBarcode;
  final VoidCallback onManualInput;
  final ValueChanged<int> onSwitchTab;
  final ValueChanged<String> onCopyItem;
  final ValueChanged<String> onOpenUrl;
  final ValueChanged<String> onDeleteItem;

  const HomeScreen({
    super.key,
    required this.items,
    required this.onScanQr,
    required this.onScanBarcode,
    required this.onManualInput,
    required this.onSwitchTab,
    required this.onCopyItem,
    required this.onOpenUrl,
    required this.onDeleteItem,
  });

  @override
  Widget build(BuildContext context) {
    final currencyFormat = NumberFormat.currency(locale: 'vi_VN', symbol: '₫');
    final latestItem = items.isNotEmpty ? items.first : null;
    final recentItems = items.take(5).toList();

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 96),
      children: [
        // 1. Header chào hỏi
        // 1. Header
        const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'BlueScan Pro',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: AppTheme.textPrimary,
              ),
            ),
            SizedBox(height: 2),
            Text(
              'Quét mã vạch & QR thông minh',
              style: TextStyle(
                fontSize: 13,
                color: AppTheme.textSecondary,
              ),
            ),
          ],
        ),
        const SizedBox(height: 20),

        // 2. Thẻ Hero Gradient Xanh Dương hiển thị mã vạch gần nhất
        Container(
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(
            gradient: AppTheme.heroGradient,
            borderRadius: BorderRadius.circular(24),
            boxShadow: [
              BoxShadow(
                color: AppTheme.primaryBlue.withAlpha(85),
                blurRadius: 20,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Mã quét gần nhất',
                    style: TextStyle(color: Colors.white70, fontSize: 13),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withAlpha(45),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      '${items.length} mã',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                latestItem?.rawCode ?? 'Chưa có mã nào',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 25,
                  fontWeight: FontWeight.bold,
                  fontFamily: 'monospace',
                  letterSpacing: 0.8,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                latestItem != null
                    ? '${latestItem.title} • ${latestItem.categoryLabel}'
                    : 'Sẵn sàng quét đa định dạng QR & Barcode',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: Colors.white70, fontSize: 12.5),
              ),
              const SizedBox(height: 20),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Động cơ quét',
                        style: TextStyle(color: Colors.white60, fontSize: 11),
                      ),
                      SizedBox(height: 2),
                      Text(
                        'Simple Barcode Scanner',
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w600,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      const Text(
                        'Cập nhật',
                        style: TextStyle(color: Colors.white60, fontSize: 11),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        DateFormat('MM/yyyy').format(DateTime.now()),
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w600,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),

        // 3. Lưới Thao tác nhanh (Quick Actions)
        const Text(
          'Thao tác nhanh',
          style: TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.bold,
            color: AppTheme.textPrimary,
          ),
        ),
        const SizedBox(height: 14),
        GridView.count(
          crossAxisCount: 3,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
          childAspectRatio: 1.05,
          children: [
            _QuickActionTile(
              icon: Icons.qr_code_scanner_rounded,
              label: 'Quét QR',
              color: const Color(0xFF2563EB),
              onTap: onScanQr,
            ),
            _QuickActionTile(
              icon: Icons.barcode_reader,
              label: 'Mã vạch',
              color: const Color(0xFF10B981),
              onTap: onScanBarcode,
            ),
            _QuickActionTile(
              icon: Icons.keyboard_alt_rounded,
              label: 'Nhập tay',
              color: const Color(0xFF8B5CF6),
              onTap: onManualInput,
            ),
            _QuickActionTile(
              icon: Icons.history_rounded,
              label: 'Lịch sử',
              color: const Color(0xFF0EA5E9),
              onTap: () => onSwitchTab(1),
            ),
            _QuickActionTile(
              icon: Icons.pie_chart_rounded,
              label: 'Thống kê',
              color: const Color(0xFF14B8A6),
              onTap: () => onSwitchTab(2),
            ),
            _QuickActionTile(
              icon: Icons.tune_rounded,
              label: 'Thiết lập',
              color: const Color(0xFF64748B),
              onTap: () => onSwitchTab(3),
            ),
          ],
        ),
        const SizedBox(height: 24),

        // 4. Hoạt động gần đây ("Tháng này")
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Tháng này',
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.bold,
                color: AppTheme.textPrimary,
              ),
            ),
            TextButton(
              onPressed: () => onSwitchTab(1),
              child: const Text('Xem tất cả'),
            ),
          ],
        ),
        const SizedBox(height: 6),
        if (recentItems.isEmpty)
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
            ),
            child: const Center(
              child: Text(
                'Chưa có mã nào được quét. Nhấn nút xanh để bắt đầu!',
                style: TextStyle(color: AppTheme.textSecondary),
              ),
            ),
          )
        else
          ...recentItems.map(
            (item) => _ScanHistoryCard(
              item: item,
              currencyFormat: currencyFormat,
              onCopy: () => onCopyItem(item.rawCode),
              onOpenUrl: () => onOpenUrl(item.rawCode),
              onDelete: () => onDeleteItem(item.id),
            ),
          ),
      ],
    );
  }
}

class _QuickActionTile extends StatefulWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  const _QuickActionTile({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  @override
  State<_QuickActionTile> createState() => _QuickActionTileState();
}

class _QuickActionTileState extends State<_QuickActionTile> {
  bool _isPressed = false;

  @override
  Widget build(BuildContext context) {
    return AnimatedScale(
      scale: _isPressed ? 0.92 : 1.0,
      duration: const Duration(milliseconds: 120),
      curve: Curves.easeOut,
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        elevation: _isPressed ? 0 : 2,
        shadowColor: Colors.black.withAlpha(20),
        child: InkWell(
          onTap: widget.onTap,
          onTapDown: (_) => setState(() => _isPressed = true),
          onTapUp: (_) => setState(() => _isPressed = false),
          onTapCancel: () => setState(() => _isPressed = false),
          borderRadius: BorderRadius.circular(18),
          splashColor: widget.color.withAlpha(38),
          highlightColor: widget.color.withAlpha(20),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.all(11),
                decoration: BoxDecoration(
                  color: widget.color,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(widget.icon, color: Colors.white, size: 22),
              ),
              const SizedBox(height: 8),
              Text(
                widget.label,
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.textPrimary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ScanHistoryCard extends StatelessWidget {
  final ScanItem item;
  final NumberFormat currencyFormat;
  final VoidCallback onCopy;
  final VoidCallback onOpenUrl;
  final VoidCallback onDelete;

  const _ScanHistoryCard({
    required this.item,
    required this.currencyFormat,
    required this.onCopy,
    required this.onOpenUrl,
    required this.onDelete,
  });

  IconData get _icon {
    switch (item.category) {
      case ScanCategory.productBarcode:
        return Icons.inventory_2_rounded;
      case ScanCategory.paymentQr:
        return Icons.account_balance_wallet_rounded;
      case ScanCategory.webUrl:
        return Icons.language_rounded;
      case ScanCategory.textNote:
        return Icons.notes_rounded;
    }
  }

  @override
  Widget build(BuildContext context) {
    final subtitleParts = [
      if (item.brand != null) item.brand!,
      item.categoryLabel,
      DateFormat('dd/MM HH:mm').format(item.scannedAt),
    ].join(' • ');

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withAlpha(7),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        children: [
          if (item.imageUrl != null)
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Image.network(
                item.imageUrl!,
                width: 44,
                height: 44,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => _buildFallbackIcon(),
              ),
            )
          else
            _buildFallbackIcon(),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 14.5,
                    color: AppTheme.textPrimary,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  subtitleParts,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppTheme.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              if (item.amount > 0)
                Text(
                  currencyFormat.format(item.amount),
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 13.5,
                    color: AppTheme.primaryBlue,
                  ),
                ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (item.category == ScanCategory.webUrl)
                    IconButton(
                      icon: const Icon(Icons.open_in_new_rounded, size: 18),
                      color: AppTheme.primaryBlue,
                      visualDensity: VisualDensity.compact,
                      onPressed: onOpenUrl,
                    ),
                  IconButton(
                    icon: const Icon(Icons.copy_rounded, size: 18),
                    color: AppTheme.textSecondary,
                    visualDensity: VisualDensity.compact,
                    onPressed: onCopy,
                  ),
                  IconButton(
                    icon: const Icon(Icons.delete_outline_rounded, size: 18),
                    color: Colors.redAccent,
                    visualDensity: VisualDensity.compact,
                    onPressed: onDelete,
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildFallbackIcon() {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: AppTheme.lightBlueBg,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Icon(_icon, color: AppTheme.primaryBlue, size: 22),
    );
  }
}

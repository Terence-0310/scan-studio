import 'package:flutter/material.dart';

import 'package:scan_studio/core/constants/samples.dart';
import 'package:scan_studio/core/theme/app_theme.dart';
import 'package:scan_studio/widgets/common.dart';

/// Bộ mã mẫu offline: hiển thị toàn màn hình để quét bằng máy khác
/// (hoặc webcam với bản Web), hoặc dùng trực tiếp trong Đề tài 4, 5.
class SamplesScreen extends StatelessWidget {
  const SamplesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final p = context.p;
    return Scaffold(
      appBar: AppBar(title: const Text('Bộ mã mẫu offline')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
        children: [
          const InfoNote(
            text:
                'Chạm vào ảnh để phóng to toàn màn hình rồi quét bằng một '
                'thiết bị khác. Trong Đề tài 4 (ML Kit) các ảnh này có sẵn ở '
                'mục "Thử nhanh với ảnh mẫu".',
          ),
          const SizedBox(height: 14),
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
            childAspectRatio: .78,
            children: [
              for (final s in Samples.all)
                AppCard(
                  radius: Radii.md,
                  padding: const EdgeInsets.all(10),
                  onTap: () =>
                      Navigator.of(context)
                          .push(fadeRoute(_FullImage(sample: s))),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: ColoredBox(
                            color: Colors.white,
                            child: Center(
                              child: Image.asset(s.asset, cacheWidth: 400),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        s.label,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      Text(
                        s.description,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(color: p.textSoft, fontSize: 12),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _FullImage extends StatelessWidget {
  const _FullImage({required this.sample});
  final SampleImage sample;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
        title: Text(sample.label),
      ),
      body: InteractiveViewer(
        maxScale: 4,
        child: Center(child: Image.asset(sample.asset)),
      ),
    );
  }
}

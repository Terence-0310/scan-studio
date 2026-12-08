/// Nội dung "Chế độ báo cáo" cho từng đề tài.
///
/// Phần code mẫu ([CodeRef]) được trích NGUYÊN VĂN từ mã nguồn của app;
/// test `report_content_test.dart` kiểm tra đoạn code vẫn còn tồn tại trong
/// file nguồn, để tài liệu không bị lệch so với code thật.
library;

class CodeRef {
  const CodeRef(this.file, this.code, [this.note = '']);

  /// Đường dẫn file (tính từ thư mục scan_studio/).
  final String file;
  final String code;
  final String note;
}

class QA {
  const QA(this.q, this.a);
  final String q;
  final String a;
}

class TopicReport {
  const TopicReport({
    required this.featureIndex,
    required this.intro,
    required this.purpose,
    required this.install,
    required this.permissions,
    required this.classes,
    required this.principle,
    required this.flow,
    required this.code,
    required this.pros,
    required this.cons,
    required this.applications,
    required this.questions,
  });

  /// Khớp với Feature.index (1..5).
  final int featureIndex;
  final String intro;
  final String purpose;
  final String install;
  final List<String> permissions;

  /// "Tên class/method — vai trò".
  final List<String> classes;
  final String principle;

  /// Các bước của sơ đồ luồng xử lý.
  final List<String> flow;
  final List<CodeRef> code;
  final List<String> pros;
  final List<String> cons;
  final List<String> applications;
  final List<QA> questions;
}

const reports = <TopicReport>[
  // ===================================================================== 1
  TopicReport(
    featureIndex: 1,
    intro:
        'Package camera là plugin chính thức của nhóm Flutter, cho phép '
        'hiển thị khung hình camera trực tiếp trong giao diện Flutter, chụp '
        'ảnh và quay video.',
    purpose:
        'Tự xây dựng màn hình camera theo ý mình: vị trí nút, chế độ '
        'ảnh/video, flash, zoom, hẹn giờ, chạm lấy nét.',
    install: 'flutter pub add camera   # đang dùng ^0.12.2',
    permissions: [
      'android.permission.CAMERA — bắt buộc để mở camera.',
      'android.permission.RECORD_AUDIO — chỉ khi quay video có tiếng. Chế độ '
          'ẢNH tạo CameraController với enableAudio = false nên không bao giờ '
          'hỏi quyền micro; bị từ chối thì quay video không tiếng.',
    ],
    classes: [
      'availableCameras() — liệt kê camera trước/sau của thiết bị.',
      'CameraController — điều khiển 1 camera: initialize(), takePicture(), '
          'startVideoRecording(), stopVideoRecording(), setFlashMode(), '
          'setZoomLevel(), setFocusPoint(), dispose().',
      'CameraPreview — widget hiển thị khung hình trực tiếp.',
      'CameraException — lỗi có mã (CameraAccessDenied, AudioAccessDenied...).',
      'WidgetsBindingObserver.didChangeAppLifecycleState — nhả camera khi '
          'app xuống nền, mở lại khi quay về.',
    ],
    principle:
        'Plugin gọi API camera của hệ điều hành (CameraX trên Android) qua '
        'platform channel. Khung hình được đưa vào một Texture của Flutter '
        'nên CameraPreview hiển thị mượt như một widget bình thường. Mỗi '
        'thao tác (chụp, quay) là một Future trả về XFile.',
    flow: [
      'Mở màn hình → availableCameras()',
      'Chế độ VIDEO có ghi âm: tự xin quyền micro trước (permission_handler)',
      'Tạo CameraController (enableAudio chỉ bật khi đã có quyền micro)',
      'await initialize() → hiển thị CameraPreview',
      'Người dùng chụp: (hẹn giờ) → takePicture() → XFile',
      'Hoặc quay: startVideoRecording() … stopVideoRecording()',
      'App xuống nền: dừng quay, dispose(); quay lại: khởi tạo lại',
      'Thư viện: xem / phát video / lưu máy (gal) / chia sẻ / xoá',
    ],
    code: [
      CodeRef('lib/screens/camera/camera_screen.dart', r'''
var audio = _videoMode && _withAudio;
if (audio) {
  final status = await Permission.microphone.request();
  if (_disposed || !mounted) return;
  if (!status.isGranted) {
    audio = false;''', 'Chỉ xin quyền micro khi quay video có tiếng'),
      CodeRef('lib/screens/camera/camera_screen.dart', '''
final controller = CameraController(
  _cameras[_cameraIndex],
  ResolutionPreset.high,
  enableAudio: audio,
  imageFormatGroup: ImageFormatGroup.jpeg,
);
try {
  await controller.initialize();''', 'Tạo và khởi tạo controller'),
      CodeRef(
        'lib/screens/camera/camera_screen.dart',
        'final file = await c.takePicture();',
        'Chụp ảnh',
      ),
    ],
    pros: [
      'Tuỳ biến giao diện hoàn toàn.',
      'Chụp ảnh và quay video trong cùng một package chính thức.',
      'Điều khiển chi tiết: flash, zoom, lấy nét, phơi sáng.',
    ],
    cons: [
      'Phải tự quản lý vòng đời (initialize/dispose, app xuống nền).',
      'Không có sẵn nhận diện mã — cần kết hợp ML Kit nếu muốn quét.',
      'Mỗi thiết bị hỗ trợ khác nhau (flash, focus point) → phải kiểm tra.',
    ],
    applications: [
      'Chụp ảnh hồ sơ, chứng từ trong app ngân hàng, giao hàng.',
      'Quay video ngắn, điểm danh bằng ảnh.',
    ],
    questions: [
      QA(
        'Tại sao phải dispose CameraController?',
        'Controller giữ camera phần cứng. Không dispose thì camera vẫn bị '
            'chiếm, tốn pin và app khác không mở được camera.',
      ),
      QA(
        'Khi nào app xin quyền micro?',
        'Chỉ khi chuyển sang chế độ VIDEO và bật ghi âm. App tự gọi '
            'Permission.microphone.request() trước khi tạo CameraController; '
            'nếu bị từ chối thì tạo controller với enableAudio = false và '
            'quay video không tiếng. Hộp thoại xin quyền làm app "inactive", '
            'nên trong lúc khởi tạo app bỏ qua sự kiện vòng đời để không hỏi '
            'quyền lặp lại.',
      ),
      QA(
        'Xử lý thế nào khi app xuống nền lúc đang quay?',
        'Trong didChangeAppLifecycleState(inactive): dừng quay để lưu clip, '
            'huỷ đếm ngược rồi dispose controller; khi resumed thì khởi tạo lại.',
      ),
      QA(
        'Làm sao chống bấm chụp liên tục?',
        'Dùng cờ _shooting và kiểm tra value.isTakingPicture; khi đang chụp '
            'hoặc đếm ngược thì bỏ qua lần bấm tiếp theo.',
      ),
      QA(
        'Đổi camera liên tục có lỗi không?',
        'Các lần khởi tạo được xếp hàng qua một Future (_cameraLock) nên '
            'không bao giờ có 2 controller mở camera cùng lúc.',
      ),
      QA(
        'Tại sao phải kiểm tra mounted sau await?',
        'Trong lúc chờ, người dùng có thể đã thoát màn hình; gọi setState '
            'trên State đã bị huỷ sẽ gây lỗi.',
      ),
    ],
  ),
  // ===================================================================== 2
  TopicReport(
    featureIndex: 2,
    intro:
        'simple_barcode_scanner cung cấp màn hình quét hoàn chỉnh chỉ bằng '
        'một lời gọi hàm, trả về chuỗi nội dung của mã.',
    purpose:
        'Thêm chức năng quét mã nhanh nhất có thể, không cần tự thiết kế '
        'giao diện camera.',
    install: 'flutter pub add simple_barcode_scanner   # đang dùng ^0.6.1',
    permissions: [
      'android.permission.CAMERA — package tự xin khi mở màn hình quét.',
      'Trên Android cần Google Play Services + Play Store để tải module '
          'nhận diện (Google Mobile Vision).',
    ],
    classes: [
      'SimpleBarcodeScanner.scanBarcode() — mở màn hình quét, trả về '
          'Future<String?>; "-1" nghĩa là người dùng huỷ.',
      'SimpleBarcodeScanner.streamBarcode() — quét liên tục, trả về '
          'Stream<String>.',
      'ScanType (defaultMode / qr / barcode), CameraFace (back / front).',
      'BarcodeAppBar — tuỳ chỉnh thanh tiêu đề màn hình quét.',
      'RouteAware.didPopNext — app biết khi màn hình quét đóng để kết '
          'thúc phiên.',
    ],
    principle:
        'Package đẩy (push) một route chứa camera và bộ nhận diện native. '
        'Khi đọc được mã, route trả chuỗi về qua Navigator.pop (quét 1 lần) '
        'hoặc thêm vào StreamController (quét liên tục). Package KHÔNG trả về '
        'loại mã nên app ghi định dạng là "KHÔNG RÕ".',
    flow: [
      'Chọn loại mã + camera trước/sau',
      'Kiểm tra không có phiên quét nào đang mở',
      'scanBarcode() → màn hình quét của package',
      'Nhận String: "-1"/rỗng → huỷ, không lưu',
      'Chuỗi hợp lệ → lưu SQLite → trang Kết quả',
      'Liên tục: listen(onData, onError, onDone) cho tới khi đóng',
    ],
    code: [
      CodeRef('lib/screens/simple_scanner/simple_scanner_screen.dart', '''
final res = await SimpleBarcodeScanner.scanBarcode(
  context,
  barcodeAppBar: _appBar,
  lineColor: '#0D9488',
  cancelButtonText: 'Huỷ',
  isShowFlashIcon: true,
  scanType: _scanType,
  cameraFace: _cameraFace,
  delayMillis: 500,
);''', 'Quét 1 lần'),
      CodeRef('lib/screens/simple_scanner/simple_scanner_screen.dart', '''
  onDone: _endSession,
  cancelOnError: false,
);''', 'Kết thúc stream quét liên tục'),
    ],
    pros: [
      'Cực kỳ dễ dùng: 1 hàm là có màn hình quét.',
      'Hỗ trợ Android, iOS, Web, Windows.',
      'Có sẵn quét liên tục bằng Stream.',
    ],
    cons: [
      'Không trả về loại mã, vị trí mã.',
      'Ít tuỳ biến giao diện.',
      'Android phụ thuộc Google Play Services (emulator không có Play Store '
          'sẽ không nhận diện được).',
    ],
    applications: [
      'Quét mã nhanh trong form nhập liệu (mã đơn hàng, mã sinh viên).',
      'Ứng dụng nội bộ cần làm nhanh, ít tuỳ biến.',
    ],
    questions: [
      QA(
        'scanBarcode trả về gì khi người dùng huỷ?',
        'Chuỗi "-1" (hoặc null). App coi đó là huỷ và không lưu vào lịch sử.',
      ),
      QA(
        'Tại sao lịch sử ghi định dạng "KHÔNG RÕ"?',
        'Package chỉ trả về chuỗi, không cho biết QR hay EAN-13; đoán theo '
            'ScanType là không chính xác nên app ghi trung thực.',
      ),
      QA(
        'Làm sao biết người dùng đã đóng màn hình quét liên tục?',
        'Nếu bấm "Xong" thì stream gọi onDone. Nếu bấm Back hệ thống, stream '
            'không đóng nên app dùng RouteObserver: didPopNext được gọi khi '
            'route phía trên bị pop.',
      ),
      QA(
        'Vì sao trên emulator không quét được?',
        'Module nhận diện tải qua Google Play Services; image "Google APIs" '
            'không có Play Store nên không tải được. App kiểm tra bằng '
            'MethodChannel và cảnh báo rõ.',
      ),
      QA(
        'Có được thay bằng Mobile Scanner để demo không?',
        'Có thể mở Mobile Scanner nhưng nút ghi rõ "engine khác"; app không '
            'âm thầm thay engine rồi báo là Simple Scanner.',
      ),
      QA(
        'Chống mở 2 phiên quét cùng lúc thế nào?',
        'Cờ _sessionOpen: đang có phiên thì nút quét bị vô hiệu hoá.',
      ),
    ],
  ),
  // ===================================================================== 3
  TopicReport(
    featureIndex: 3,
    intro:
        'mobile_scanner là package quét mã phổ biến nhất trên pub.dev; cung '
        'cấp widget MobileScanner nhúng thẳng vào giao diện và nhận diện '
        'realtime.',
    purpose:
        'Quét realtime với giao diện tự thiết kế: khung quét, đèn, zoom, '
        'đổi camera, quét ảnh thư viện. Là công cụ của nút "Quét nhanh".',
    install: 'flutter pub add mobile_scanner   # đang dùng ^7.5.0',
    permissions: [
      'android.permission.CAMERA.',
      'Quét ảnh thư viện dùng Photo Picker của hệ thống — không cần quyền '
          'đọc bộ nhớ.',
    ],
    classes: [
      'MobileScannerController — start(), stop(), toggleTorch(), '
          'switchCamera(), setZoomScale(), analyzeImage().',
      'MobileScanner — widget hiển thị camera; onDetect nhận BarcodeCapture.',
      'Barcode — rawValue, format, corners.',
      'scanWindow — chỉ nhận mã nằm trong khung.',
      'DuplicateFilter (của app) — bỏ mã trùng trong 3 giây ở chế độ liên tục.',
    ],
    principle:
        'Trên Android, package dùng CameraX để lấy khung hình và ML Kit '
        'Barcode (gói kèm trong app) để nhận diện ngay trên thiết bị. Mỗi '
        'khung hình có mã sẽ gọi onDetect — có thể nhiều lần mỗi giây, nên '
        'app phải tự lọc.',
    flow: [
      'MobileScanner bật camera (controller.start)',
      'onDetect(BarcodeCapture) — nhiều lần mỗi giây',
      'Một lần: cờ _handling chặn callback trùng → stop() → trang Kết quả',
      'Quay lại → start() quét tiếp',
      'Liên tục: DuplicateFilter → lưu → rung nhẹ → tiếp tục',
      'Ảnh thư viện: analyzeImage() → nhiều mã thì cho chọn',
    ],
    code: [
      CodeRef('lib/screens/mobile_scanner/mobile_scanner_screen.dart', '''
final MobileScannerController _controller = MobileScannerController(
  detectionSpeed: DetectionSpeed.normal,
  formats: const [BarcodeFormat.all],
);''', 'Controller'),
      CodeRef('lib/screens/mobile_scanner/mobile_scanner_screen.dart', '''
MobileScanner(
  controller: _controller,
  scanWindow: scanRect,
  tapToFocus: true,
  // Khi đang xem kết quả thì không tự bật camera lúc app resume.
  useAppLifecycleState: !_paused,
  onDetect: _onDetect,''', 'Widget quét'),
    ],
    pros: [
      'Nhận diện nhanh, chạy offline (model gói kèm).',
      'Trả về định dạng mã, toạ độ góc.',
      'Tuỳ biến giao diện tự do; quét được ảnh thư viện.',
    ],
    cons: [
      'onDetect gọi rất nhiều lần → phải tự chống trùng.',
      'Tăng dung lượng APK (kèm model ML Kit).',
      'Phải tự xử lý trạng thái dừng/chạy khi chuyển màn hình.',
    ],
    applications: ['Thanh toán QR, check-in sự kiện, kiểm kho bằng mã vạch.'],
    questions: [
      QA(
        'Vì sao onDetect bị gọi nhiều lần?',
        'Camera xử lý nhiều khung hình mỗi giây; khung nào thấy mã đều gọi '
            'callback. App dùng cờ _handling và DuplicateFilter để lọc.',
      ),
      QA(
        'scanWindow dùng để làm gì?',
        'Chỉ nhận mã nằm trong khung vuông giữa màn hình, tránh bắt nhầm mã '
            'khác ở rìa.',
      ),
      QA(
        'Tại sao dừng camera khi mở trang kết quả?',
        'Để không quét lặp lại và tiết kiệm pin. useAppLifecycleState = false '
            'khi đang xem kết quả để camera không tự bật khi app resume.',
      ),
      QA(
        'Quét ảnh có nhiều mã thì sao?',
        'analyzeImage trả về danh sách; nếu hơn 1 mã app hiện bảng cho người '
            'dùng chọn.',
      ),
      QA(
        'Mobile Scanner có cần Play Services không?',
        'Không — bản mặc định gói kèm model ML Kit nên chạy được cả trên '
            'emulator không có Play Store.',
      ),
      QA(
        'Format QR_CODE lấy từ đâu?',
        'Từ barcode.format (enum BarcodeFormat), đổi tên qrCode → QR_CODE.',
      ),
    ],
  ),
  // ===================================================================== 4
  TopicReport(
    featureIndex: 4,
    intro:
        'google_mlkit_barcode_scanning gọi trực tiếp API Barcode Scanning '
        'của Google ML Kit để nhận diện TẤT CẢ mã trong một ảnh.',
    purpose:
        'Phân tích ảnh tĩnh: tìm nhiều mã, biết vị trí từng mã (khung bao) '
        'và dữ liệu đã được phân loại (URL, Wi-Fi, danh bạ...).',
    install: 'flutter pub add google_mlkit_barcode_scanning   # ^1.0.3',
    permissions: [
      'Chọn ảnh thư viện: không cần quyền (Photo Picker).',
      'Chụp ảnh qua image_picker: CAMERA (vì app đã khai báo quyền CAMERA).',
    ],
    classes: [
      'BarcodeScanner(formats: [...]) — bộ nhận diện; nhớ gọi close().',
      'InputImage.fromFilePath() — đầu vào là file ảnh.',
      'processImage() — trả về List<Barcode>.',
      'Barcode.boundingBox / cornerPoints — vị trí; Barcode.type / value — '
          'dữ liệu đã tách (BarcodeWifi, BarcodeUrl...).',
      'Stopwatch — đo thời gian xử lý thật.',
      'DocProcessing.normalize() — xoay ảnh theo EXIF trước khi nhận diện.',
    ],
    principle:
        'ML Kit chạy model học máy ngay trên thiết bị (on-device), không gửi '
        'ảnh lên mạng. Toạ độ khung bao tính theo pixel của ảnh đầu vào; app '
        'chuẩn hoá ảnh (xoay EXIF, thu nhỏ) rồi dùng CHÍNH ảnh đó để hiển thị '
        'nên khung vẽ khớp. Khi vẽ, nhân toạ độ với tỉ lệ widget/ảnh.',
    flow: [
      'Chọn ảnh (thư viện / camera / ảnh mẫu)',
      'Chuẩn hoá ảnh trong Isolate (EXIF + ≤ 2000 px)',
      'Stopwatch.start → processImage → stop',
      'Lưu từng mã vào SQLite',
      'Vẽ khung + số thứ tự bằng CustomPainter',
      'Chạm thẻ để làm nổi khung, mở chi tiết',
    ],
    code: [
      CodeRef(
        'lib/screens/mlkit/mlkit_scanner_screen.dart',
        'final _scanner = BarcodeScanner(formats: [BarcodeFormat.all]);',
        'Tạo bộ nhận diện',
      ),
      CodeRef('lib/screens/mlkit/mlkit_scanner_screen.dart', '''
final sw = Stopwatch()..start();
final result = await _scanner.processImage(InputImage.fromFilePath(path));
sw.stop();''', 'Nhận diện + đo thời gian'),
    ],
    pros: [
      'Nhận diện nhiều mã trong 1 ảnh, có vị trí từng mã.',
      'Tự tách dữ liệu có cấu trúc (Wi-Fi, vCard, URL...).',
      'Chạy offline, nhanh (vài chục đến vài trăm ms).',
    ],
    cons: [
      'Chỉ xử lý ảnh — muốn realtime phải tự nối với camera.',
      'Phải tự đổi toạ độ ảnh sang toạ độ màn hình.',
      'Ảnh mờ, tương phản thấp có thể không nhận diện được.',
    ],
    applications: ['Đọc nhiều mã trên phiếu giao hàng, kiểm kê từ ảnh chụp.'],
    questions: [
      QA(
        'Tại sao phải gọi _scanner.close()?',
        'BarcodeScanner giữ tài nguyên native (model); close() trong dispose '
            'để giải phóng.',
      ),
      QA(
        'EXIF orientation ảnh hưởng gì?',
        'Ảnh chụp dọc thường lưu nằm ngang + cờ xoay. Nếu không xoay theo '
            'EXIF, khung bao sẽ lệch so với ảnh hiển thị.',
      ),
      QA(
        'Thời gian xử lý đo thế nào?',
        'Stopwatch bao quanh đúng lời gọi processImage — số ms là thật, '
            'không ghi sẵn.',
      ),
      QA(
        'Vẽ khung bao như thế nào?',
        'CustomPainter nhận boundingBox (pixel ảnh), nhân với tỉ lệ '
            'kích thước widget / kích thước ảnh rồi drawRRect.',
      ),
      QA(
        'Ảnh không có mã thì app làm gì?',
        'processImage trả danh sách rỗng; app hiện "Không tìm thấy mã nào" '
            'và không lưu gì.',
      ),
      QA(
        'Khác gì Mobile Scanner?',
        'Mobile Scanner tối ưu cho camera realtime; ML Kit Barcode trong app '
            'dùng cho ảnh tĩnh, trả đầy đủ vị trí và dữ liệu có cấu trúc.',
      ),
    ],
  ),
  // ===================================================================== 5
  TopicReport(
    featureIndex: 5,
    intro:
        'google_mlkit_document_scanner mở giao diện quét tài liệu của Google; '
        'app có thêm engine tích hợp viết bằng package image để chạy offline.',
    purpose:
        'Biến ảnh chụp tài liệu thành trang phẳng, rõ nét và xuất PDF A4; '
        'quản lý nhiều trang và lưu lâu dài.',
    install: 'flutter pub add google_mlkit_document_scanner image pdf printing',
    permissions: [
      'Engine Google: không cần quyền (giao diện của Google tự xử lý camera) '
          'nhưng cần Play Services + Play Store.',
      'Engine tích hợp: CAMERA khi chụp qua image_picker.',
    ],
    classes: [
      'DocumentScanner + DocumentScannerOptions — mode, pageLimit, '
          'isGalleryImport; scanDocument() trả ảnh + PDF.',
      'DocProcessing.prepare() — xoay EXIF, thu nhỏ, tự dò 4 góc (Otsu).',
      'DocProcessing.warp() — nắn phối cảnh (copyRectify) + bộ lọc.',
      'DocProcessing.buildPdf() — dựng PDF A4 trong Isolate.',
      'DocumentRepository — lưu file + ghi SQLite (documents, '
          'document_pages).',
    ],
    principle:
        'Engine tích hợp: ảnh → xám → ngưỡng Otsu tách vùng giấy sáng → lấy '
        '4 điểm cực trị (x+y nhỏ/lớn nhất, x−y nhỏ/lớn nhất) làm 4 góc → người '
        'dùng chỉnh → nắn phối cảnh về hình chữ nhật → lọc màu → PDF. Mọi bước '
        'nặng chạy bằng Isolate.run để giao diện không giật.',
    flow: [
      'Chọn engine (Google ML Kit / Tích hợp)',
      'Thêm trang: Google UI hoặc ảnh → dò viền → kéo 4 góc → bộ lọc',
      'Phiên quét: sắp xếp, xoay, xoá trang',
      'Đặt tên → chép ảnh vào thư mục app → dựng PDF A4',
      'Ghi documents + document_pages trong 1 transaction',
      'Tab Tài liệu: xem PDF, chia sẻ, sửa trang, xoá',
    ],
    code: [
      CodeRef('lib/screens/document_scanner/document_scanner_screen.dart', '''
final scanner = DocumentScanner(
  options: DocumentScannerOptions(
    // Chỉ lấy ảnh JPEG: app tự dựng PDF A4 từ ảnh các trang khi lưu.
    documentFormats: {DocumentFormat.jpeg},
    mode: _mode,
    pageLimit: _pageLimit.round(),
    isGalleryImport: _galleryImport,
  ),
);
try {
  final result = await scanner.scanDocument();''', 'Engine Google'),
      CodeRef(
        'lib/screens/document_scanner/doc_crop_screen.dart',
        '_results[f] = await DocProcessing.warp(_prepared!.bytes, _corners, f);',
        'Engine tích hợp: nắn phối cảnh + lọc',
      ),
    ],
    pros: [
      'Engine Google: giao diện chuyên nghiệp, tự cắt viền, xoá bóng tay.',
      'Engine tích hợp: chạy offline, không cần Play Services, giải thích '
          'được thuật toán.',
      'Tài liệu lưu lâu dài, sửa trang và dựng lại PDF.',
    ],
    cons: [
      'Engine Google phụ thuộc Play Services, không tuỳ biến giao diện.',
      'Engine tích hợp dò viền đơn giản — nền sáng giống giấy dễ dò sai, '
          'cần kéo góc tay.',
      'Ảnh lớn tốn bộ nhớ → phải thu nhỏ trước khi xử lý.',
    ],
    applications: ['Số hoá hợp đồng, hoá đơn, bài tập, giấy tờ tuỳ thân.'],
    questions: [
      QA(
        'Vì sao cần 2 engine?',
        'Engine Google cần Play Store để tải module; emulator Google APIs '
            'không có. Engine tích hợp chạy offline để luôn demo được.',
      ),
      QA(
        'Thuật toán dò viền hoạt động thế nào?',
        'Ảnh xám → ngưỡng Otsu tách vùng sáng (giấy) → co vùng để bỏ nhiễu → '
            '4 điểm cực trị theo x+y và x−y là 4 góc.',
      ),
      QA(
        'Perspective transform là gì?',
        'Ánh xạ tứ giác 4 góc (giấy chụp nghiêng) thành hình chữ nhật, '
            'giống như nhìn thẳng từ trên xuống.',
      ),
      QA(
        'Vì sao dùng Isolate?',
        'Xử lý ảnh vài triệu pixel mất hàng trăm ms; chạy trên luồng giao '
            'diện sẽ làm app đứng hình.',
      ),
      QA(
        'PDF lưu ở đâu, có mất khi tắt app không?',
        'Trong thư mục documents của app; SQLite lưu đường dẫn tương đối. '
            'Tắt app mở lại vẫn còn.',
      ),
      QA(
        'File PDF bị xoá mất thì sao?',
        'Màn hình chi tiết phát hiện thiếu file và cho "Dựng lại PDF" từ ảnh '
            'các trang.',
      ),
    ],
  ),
];

/// Câu hỏi chung về kiến trúc, dữ liệu, kiểm thử.
const generalQuestions = <QA>[
  QA(
    'Ứng dụng quản lý state bằng gì?',
    'ValueNotifier + ValueListenableBuilder (có sẵn trong Flutter). Controller '
        'giữ ValueNotifier, màn hình lắng nghe để tự vẽ lại.',
  ),
  QA(
    'Vì sao chuyển lịch sử từ SharedPreferences sang SQLite?',
    'SQLite hỗ trợ tìm kiếm, lọc, sắp xếp, chỉ mục, transaction; '
        'SharedPreferences chỉ hợp lưu cài đặt nhỏ.',
  ),
  QA(
    'Migration dữ liệu cũ có tạo bản trùng không?',
    'Không: INSERT OR IGNORE + chỉ mục UNIQUE(raw_value, source, created_at); '
        'chỉ xoá dữ liệu cũ sau khi kiểm tra mọi bản ghi đã có trong DB.',
  ),
  QA(
    'Repository là gì?',
    'Lớp duy nhất viết SQL. Màn hình gọi hàm dễ hiểu (insert, search...), '
        'không biết bên dưới là SQLite → dễ test, dễ thay đổi.',
  ),
  QA(
    'App có gửi dữ liệu ra ngoài không?',
    'Không. Chỉ khi người dùng bấm Chia sẻ, mở liên kết hoặc tra cứu sản phẩm '
        '(có hộp thoại xác nhận).',
  ),
  QA(
    'Kiểm thử những gì?',
    'Unit test (parser, repository, migration, thuật toán ảnh), widget test '
        '(các màn hình Sáng/Tối, 2 cỡ màn hình), integration test chạy trên '
        'emulator. Camera thật và plugin native kiểm thử thủ công.',
  ),
];

/// Bảng so sánh 3 package quét mã.
const comparisonHeader = [
  'Tiêu chí',
  'Simple Barcode Scanner',
  'Mobile Scanner',
  'ML Kit Barcode',
];

const comparisonRows = [
  [
    'Cách dùng',
    '1 hàm, màn hình có sẵn',
    'Widget nhúng vào UI',
    'API xử lý ảnh',
  ],
  ['Realtime camera', 'Có (UI của package)', 'Có', 'Không (ảnh tĩnh)'],
  ['Nhiều mã / ảnh', 'Không', 'Có', 'Có'],
  ['Trả về loại mã', 'Không', 'Có', 'Có'],
  ['Vị trí mã', 'Không', 'Có (corners)', 'Có (boundingBox)'],
  ['Dữ liệu có cấu trúc', 'Không', 'Có', 'Có (Wi-Fi, vCard...)'],
  ['Tuỳ biến giao diện', 'Thấp', 'Cao', 'Tự làm toàn bộ'],
  ['Cần Play Services (Android)', 'Có', 'Không', 'Không'],
  [
    'Nền tảng',
    'Android, iOS, Web, Windows',
    'Android, iOS, Web, macOS',
    'Android, iOS',
  ],
  [
    'Phù hợp',
    'Làm nhanh, ít tuỳ biến',
    'Quét realtime chuyên nghiệp',
    'Phân tích ảnh, nhiều mã',
  ],
];

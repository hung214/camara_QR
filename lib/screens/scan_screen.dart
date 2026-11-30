import 'dart:async';
import 'dart:ui' show ImageFilter;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../models/invoice.dart';
import '../services/history_store.dart';
import '../services/image_qr_scanner.dart';
import '../services/invoice_parser.dart';
import '../services/preview_stabilizer.dart';
import '../widgets/scan_overlay.dart';
import 'result_screen.dart';

/// 掃描畫面：同時讀取發票左右兩個 QR Code 後合併解析。
///
/// iOS PWA 注意事項（黑畫面避坑）：
/// - 相機必須在使用者點擊（手勢）中啟動；
/// - 進入背景（visibilitychange → AppLifecycleState.hidden/paused）時
///   徹底停止串流釋放軌道，回到前景後重新啟動並重新綁定預覽。
class ScanScreen extends StatefulWidget {
  const ScanScreen({super.key});

  static const String route = '/scan';

  @override
  State<ScanScreen> createState() => _ScanScreenState();
}

class _ScanScreenState extends State<ScanScreen>
    with WidgetsBindingObserver, TickerProviderStateMixin {
  late final MobileScannerController _controller;
  late final AnimationController _lineController;

  /// 讀取成功時的向外擴散脈衝。
  late final AnimationController _pulseController;

  String? _leftCode;
  String? _rightCode;

  /// 已透過使用者手勢啟動相機。
  bool _cameraStarted = false;
  bool _starting = false;
  bool _handling = false;
  String? _startError;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _lineController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    )..repeat(reverse: true);
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 650),
    );
    _controller = MobileScannerController(
      autoStart: false,
      facing: CameraFacing.back,
      detectionSpeed: DetectionSpeed.normal,
      formats: const [BarcodeFormat.qrCode],
      cameraResolution: const Size(1920, 1080),
    );
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _lineController.dispose();
    _pulseController.dispose();
    _controller.dispose();
    super.dispose();
  }

  // ── 相機生命週期管理（iOS PWA 黑畫面關鍵）────────────────────────────
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (!_cameraStarted) return;
    switch (state) {
      case AppLifecycleState.resumed:
        _restartCamera();
      case AppLifecycleState.inactive:
      case AppLifecycleState.hidden:
      case AppLifecycleState.paused:
      case AppLifecycleState.detached:
        _stopCamera();
    }
  }

  Future<void> _startCamera() async {
    if (_starting || _cameraStarted) return;
    setState(() {
      _starting = true;
      _startError = null;
    });
    try {
      await _controller.start();
      _cameraStarted = true;
      // iOS Safari：等 video 拿到尺寸並強制重算版面，避免預覽尺寸錯亂。
      unawaited(stabilizeCameraPreview());
    } on MobileScannerException catch (error) {
      _startError = _describeError(error);
    } catch (_) {
      _startError = '相機啟動失敗，請確認權限後重試';
    } finally {
      if (mounted) setState(() => _starting = false);
    }
  }

  Future<void> _stopCamera() async {
    try {
      await _controller.stop();
    } catch (_) {
      // 已停止或軌道已被系統釋放，忽略。
    }
    _cameraStarted = false;
  }

  Future<void> _restartCamera() async {
    await _stopCamera();
    await _startCamera();
  }

  String _describeError(MobileScannerException error) {
    switch (error.errorCode) {
      case MobileScannerErrorCode.permissionDenied:
        return '相機權限被拒絕。\n請至 iOS「設定 → Safari（或主畫面 App）→ 相機」允許存取，再按重新啟動。';
      case MobileScannerErrorCode.controllerUninitialized:
        return '相機控制器尚未初始化，請重試';
      default:
        return '相機啟動失敗：${error.errorDetails ?? error.errorCode.name}';
    }
  }

  // ── 偵測與左右碼合併 ─────────────────────────────────────────────────
  void _onDetect(BarcodeCapture capture) {
    if (_handling) return;

    String? left;
    String? right;
    double leftX = double.infinity;
    double rightX = double.infinity;

    for (final barcode in capture.barcodes) {
      final value = barcode.rawValue?.trim();
      if (value == null || value.isEmpty) continue;

      final x = _barcodeLeftEdge(barcode);
      if (value.startsWith('**')) {
        // 右側 QR Code（以 ** 起始）
        if (x < rightX) {
          rightX = x;
          right = value;
        }
      } else if (value.length >= InvoiceParser.headerLength) {
        // 左側 QR Code（票頭 77 碼以上）
        if (x < leftX) {
          leftX = x;
          left = value;
        }
      }
    }

    var changed = false;
    if (left != null && left != _leftCode) {
      _leftCode = left;
      changed = true;
    }
    if (right != null && right != _rightCode) {
      _rightCode = right;
      changed = true;
    }
    if (changed) {
      HapticFeedback.selectionClick();
      _pulseController.forward(from: 0);
      setState(() {});
    }

    if (_leftCode != null && _rightCode != null && !_handling) {
      _parseAndOpen();
    }
  }

  double _barcodeLeftEdge(Barcode barcode) {
    final corners = barcode.corners;
    if (corners.isEmpty) return 0;
    var minX = double.infinity;
    for (final corner in corners) {
      if (corner.dx < minX) minX = corner.dx;
    }
    return minX;
  }

  /// 開啟解析結果。
  ///
  /// 使用全螢幕 Dialog（非 opaque route）而非 Navigator.push：
  /// 底層相機的 platform view 不會被頁面轉場平移變換，
  /// 避免 iOS Safari 在返回掃描畫面後預覽尺寸錯亂。
  void _openResult(InvoiceParseResult result) {
    HistoryStore.add(result.invoice!).catchError((_) {});

    showGeneralDialog(
      context: context,
      barrierDismissible: false,
      barrierLabel: '解析結果',
      barrierColor: Colors.black.withValues(alpha: 0.92),
      transitionDuration: const Duration(milliseconds: 260),
      pageBuilder: (dialogContext, _, _) =>
          ResultScreen(result: result, allowRescan: true),
      transitionBuilder: (dialogContext, animation, _, child) {
        final curve = CurvedAnimation(
          parent: animation,
          curve: Curves.easeOutCubic,
        );
        return FadeTransition(
          opacity: curve,
          child: ScaleTransition(
            scale: Tween<double>(begin: 0.97, end: 1).animate(curve),
            child: child,
          ),
        );
      },
    ).whenComplete(() {
      if (!mounted) return;
      // 保險起見：若 Safari 曾暫停影片或版面有殘留狀態，穩定一次。
      unawaited(stabilizeCameraPreview());
      setState(() {
        _leftCode = null;
        _rightCode = null;
        _handling = false;
      });
    });
  }

  void _parseAndOpen() {
    _handling = true;
    HapticFeedback.mediumImpact();

    final result = InvoiceParser.parse(left: _leftCode!, right: _rightCode);
    if (!result.isSuccess) {
      _handling = false;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(result.error ?? '解析失敗')),
      );
      setState(() {
        _leftCode = null;
        _rightCode = null;
      });
      return;
    }

    _openResult(result);
  }

  void _openLeftOnly() {
    if (_leftCode == null || _handling) return;
    _handling = true;
    HapticFeedback.mediumImpact();

    final result = InvoiceParser.parse(left: _leftCode!);
    if (!result.isSuccess) {
      _handling = false;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(result.error ?? '解析失敗')));
      return;
    }

    _openResult(result);
  }

  /// 從照片解碼 QR Code：直接拍照（系統後置鏡頭）或從相簿選取。
  Future<void> _scanFromImage(ImagePickSource source) async {
    if (_handling) return;
    final picked = await pickAndDecodeInvoiceImage(source: source);
    if (picked == null || !mounted) return; // 取消拍攝／選擇

    final (left, right) = InvoiceParser.pickLeftRight(picked.qrValues);
    if (left == null && right == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('照片中未偵測到 QR Code，請拍攝含左右兩碼的清晰照片')),
      );
      return;
    }
    if (left == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('只讀到右碼（明細），請拍攝包含左碼（票頭）的照片')),
      );
      return;
    }

    _handling = true;
    final result = InvoiceParser.parse(left: left, right: right);
    if (!result.isSuccess) {
      _handling = false;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(result.error ?? '解析失敗')));
      return;
    }
    _openResult(result);
  }

  /// 拍照辨識：直接開啟系統後置鏡頭拍照（capture=environment）。
  Widget _cameraPhotoButton() {
    return IconButton(
      tooltip: '直接拍照辨識',
      style: IconButton.styleFrom(
        backgroundColor: Colors.white.withValues(alpha: 0.12),
        foregroundColor: Colors.white,
        minimumSize: const Size(48, 48),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      icon: const Icon(Icons.photo_camera_rounded),
      onPressed: () => _scanFromImage(ImagePickSource.camera),
    );
  }

  /// 從相簿選取照片解碼。
  Widget _photoButton() {
    return IconButton(
      tooltip: '從相簿選擇照片',
      style: IconButton.styleFrom(
        backgroundColor: Colors.white.withValues(alpha: 0.12),
        foregroundColor: Colors.white,
        minimumSize: const Size(48, 48),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      icon: const Icon(Icons.photo_library_rounded),
      onPressed: () => _scanFromImage(ImagePickSource.gallery),
    );
  }

  void _resetBuffer() {
    setState(() {
      _leftCode = null;
      _rightCode = null;
    });
  }

  // ── UI ────────────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        fit: StackFit.expand,
        children: [
          MobileScanner(
            controller: _controller,
            onDetect: _onDetect,
            fit: BoxFit.cover,
            placeholderBuilder: (_) => _buildPlaceholder(),
            errorBuilder: (context, error) =>
                _buildError(context, _describeError(error)),
          ),
          // 取景框動畫
          AnimatedBuilder(
            animation: Listenable.merge([_lineController, _pulseController]),
            builder: (context, _) {
              final bothFound = _leftCode != null && _rightCode != null;
              return CustomPaint(
                painter: ScanOverlayPainter(
                  progress: _lineController.value,
                  leftFound: _leftCode != null,
                  rightFound: _rightCode != null,
                  pulse: bothFound || _pulseController.isAnimating
                      ? _pulseController.value
                      : 0,
                  showScanLine: !bothFound,
                ),
              );
            },
          ),
          // 頂部列
          SafeArea(
            child: Align(
              alignment: Alignment.topLeft,
              child: Padding(
                padding: const EdgeInsets.all(8),
                child: Row(
                  children: [
                    IconButton(
                      style: IconButton.styleFrom(
                        backgroundColor: Colors.black38,
                        foregroundColor: Colors.white,
                      ),
                      icon: const Icon(Icons.close),
                      onPressed: () => Navigator.of(context).maybePop(),
                    ),
                    const Spacer(),
                    if (!kIsWeb)
                      IconButton(
                        style: IconButton.styleFrom(
                          backgroundColor: Colors.black38,
                          foregroundColor: Colors.white,
                        ),
                        icon: const Icon(Icons.flash_on),
                        onPressed: () => _controller.toggleTorch(),
                      ),
                  ],
                ),
              ),
            ),
          ),
          // 底部狀態與操作
          SafeArea(
            child: Align(
              alignment: Alignment.bottomCenter,
              child: _buildBottomPanel(context),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPlaceholder() {
    return Container(
      color: Colors.black,
      alignment: Alignment.center,
      child: const Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          CircularProgressIndicator(color: Colors.white),
          SizedBox(height: 16),
          Text('正在準備相機…', style: TextStyle(color: Colors.white70)),
        ],
      ),
    );
  }

  Widget _buildError(BuildContext context, String message) {
    return Container(
      color: Colors.black,
      alignment: Alignment.center,
      padding: const EdgeInsets.all(32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.no_photography, color: Colors.white54, size: 56),
          const SizedBox(height: 16),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.white70, height: 1.5),
          ),
          const SizedBox(height: 24),
          FilledButton.icon(
            icon: const Icon(Icons.refresh),
            label: const Text('重新啟動相機'),
            onPressed: _startCamera,
          ),
        ],
      ),
    );
  }

  Widget _buildBottomPanel(BuildContext context) {
    final hasAny = _leftCode != null || _rightCode != null;
    return ClipRRect(
      borderRadius: BorderRadius.circular(24),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
        child: Container(
          margin: const EdgeInsets.all(16),
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
          decoration: BoxDecoration(
            color: Colors.black.withValues(alpha: 0.42),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: Colors.white.withValues(alpha: 0.14)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Expanded(
                    child: _statusChip('左碼 · 票頭', _leftCode != null, _leftCode?.length),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _statusChip('右碼 · 明細', _rightCode != null, _rightCode?.length),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                _statusText(),
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Colors.white70,
                  fontSize: 13,
                  height: 1.45,
                  letterSpacing: 0.2,
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  if (!_cameraStarted)
                    Expanded(
                      child: FilledButton.icon(
                        style: FilledButton.styleFrom(
                          minimumSize: const Size(0, 48),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(15),
                          ),
                        ),
                        onPressed: _starting ? null : _startCamera,
                        icon: _starting
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(strokeWidth: 2),
                              )
                            : const Icon(Icons.photo_camera_rounded),
                        label: Text(_starting ? '啟動中…' : '啟動相機'),
                      ),
                    )
                  else ...[
                    if (_leftCode != null && _rightCode == null)
                      Expanded(
                        child: OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: Colors.white,
                            minimumSize: const Size(0, 44),
                            side: BorderSide(
                              color: Colors.white.withValues(alpha: 0.3),
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          onPressed: _openLeftOnly,
                          icon: const Icon(Icons.info_outline, size: 18),
                          label: const Text('僅用左碼'),
                        ),
                      ),
                    if (hasAny) ...[
                      const SizedBox(width: 10),
                      OutlinedButton(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.white,
                          minimumSize: const Size(0, 44),
                          side: BorderSide(
                            color: Colors.white.withValues(alpha: 0.3),
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        onPressed: _resetBuffer,
                        child: const Text('重置'),
                      ),
                    ],
                  ],
                  const SizedBox(width: 10),
                  _cameraPhotoButton(),
                  const SizedBox(width: 8),
                  _photoButton(),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _statusChip(String label, bool found, int? length) {
    const accent = Color(0xFF34D399);
    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeOutCubic,
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
      decoration: BoxDecoration(
        color: found
            ? accent.withValues(alpha: 0.16)
            : Colors.white.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: found
              ? accent.withValues(alpha: 0.8)
              : Colors.white.withValues(alpha: 0.16),
          width: 1.1,
        ),
      ),
      child: Row(
        children: [
          found
              ? const Icon(Icons.check_circle_rounded, size: 18, color: accent)
              : AnimatedBuilder(
                  animation: _lineController,
                  builder: (_, _) => _waitingDot(_lineController.value),
                ),
          const SizedBox(width: 8),
          Text(
            found ? '$label ✓' : label,
            style: TextStyle(
              color: found ? Colors.white : Colors.white60,
              fontWeight: FontWeight.w600,
              fontSize: 12.5,
              letterSpacing: 0.2,
            ),
          ),
          const Spacer(),
          AnimatedOpacity(
            opacity: length != null ? 1 : 0,
            duration: const Duration(milliseconds: 200),
            child: Text(
              '${length ?? 0} 碼',
              style: const TextStyle(color: Colors.white38, fontSize: 11),
            ),
          ),
        ],
      ),
    );
  }

  /// 等待中的呼吸光點。
  Widget _waitingDot(double t) {
    final opacity = 0.35 + 0.55 * t;
    return Container(
      width: 9,
      height: 9,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: Colors.white.withValues(alpha: opacity),
        boxShadow: [
          BoxShadow(
            color: Colors.white.withValues(alpha: opacity * 0.5),
            blurRadius: 7,
          ),
        ],
      ),
    );
  }

  String _statusText() {
    if (!_cameraStarted) {
      return _startError ?? '點擊「啟動相機」開始掃描（HTTPS 環境必備）';
    }
    if (_leftCode != null && _rightCode == null) {
      return '已讀到左碼，請將右側（** 開頭）QR Code 也對準右框\n或點「僅用左碼」先查看基本資訊';
    }
    if (_leftCode == null && _rightCode != null) {
      return '已讀到右碼，請將左側 QR Code 對準左框';
    }
    if (_leftCode != null && _rightCode != null) {
      return '讀取完成，解析中…';
    }
    return '請將發票左右兩個 QR Code 同時對準取景框\n發票距離鏡頭約 10~15 公分';
  }
}

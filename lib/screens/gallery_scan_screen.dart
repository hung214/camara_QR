import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../services/history_store.dart';
import '../services/image_qr_scanner.dart';
import '../services/invoice_parser.dart';
import 'result_screen.dart';

/// 從相簿照片或直接拍照掃描發票：取得圖片 → 解碼 QR → 分類左右碼 → 解析。
class GalleryScanScreen extends StatefulWidget {
  const GalleryScanScreen({super.key});

  static const String route = '/gallery';

  @override
  State<GalleryScanScreen> createState() => _GalleryScanScreenState();
}

class _GalleryScanScreenState extends State<GalleryScanScreen> {
  Uint8List? _previewBytes;
  String? _leftCode;
  String? _rightCode;
  bool _loading = false;
  String? _error;

  Future<void> _pickAndDecode(ImagePickSource source) async {
    setState(() {
      _loading = true;
      _error = null;
      _leftCode = null;
      _rightCode = null;
    });

    try {
      final picked = await pickAndDecodeInvoiceImage(source: source);
      if (picked == null) {
        // 使用者取消選擇。
        if (mounted) setState(() => _loading = false);
        return;
      }

      final (left, right) = InvoiceParser.pickLeftRight(picked.qrValues);
      if (!mounted) return;
      setState(() {
        _previewBytes = picked.bytes;
        _leftCode = left;
        _rightCode = right;
        _loading = false;
      });

      if (left == null && right == null) {
        _showMessage('照片中未偵測到 QR Code，請拍攝含左右兩碼的清晰照片');
        return;
      }
      if (left == null) {
        _showMessage('只讀到右碼（明細），請重新拍攝包含左碼（票頭）的照片');
        return;
      }

      final result = InvoiceParser.parse(left: left, right: right);
      if (!result.isSuccess) {
        _showMessage(result.error ?? '解析失敗');
        return;
      }

      HistoryStore.add(result.invoice!).catchError((_) {});
      if (!mounted) return;
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => ResultScreen(result: result),
        ),
      );
    } catch (error) {
      if (!mounted) return;
      setState(() => _loading = false);
      _showMessage('圖片解碼失敗，請換一張清晰的照片再試。');
      debugPrint('GalleryScan error: $error');
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final foundAny = _leftCode != null || _rightCode != null;

    return Scaffold(
      appBar: AppBar(title: const Text('從相簿掃描')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.tips_and_updates_outlined,
                      size: 20, color: scheme.primary),
                  const SizedBox(width: 10),
                  const Expanded(
                    child: Text(
                      '直接拍照或從相簿選取一張包含電子發票左右兩個 QR Code 的照片'
                      '（距離越近、光線越均勻，辨識率越高；對焦清楚後再按快門）。'
                      '此功能不需相機權限，也可用來驗證之前拍下的發票照片。',
                      style: TextStyle(fontSize: 13, height: 1.5),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),
          if (_previewBytes != null) ...[
            ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: Image.memory(
                _previewBytes!,
                fit: BoxFit.contain,
                height: 260,
                gaplessPlayback: true,
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _resultChip(context, '左碼 · 票頭', _leftCode != null,
                      _leftCode?.length),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _resultChip(context, '右碼 · 明細', _rightCode != null,
                      _rightCode?.length),
                ),
              ],
            ),
            const SizedBox(height: 12),
          ],
          if (_loading)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 24),
              child: Column(
                children: [
                  CircularProgressIndicator(),
                  SizedBox(height: 12),
                  Text('正在解碼圖片中的 QR Code…',
                      style: TextStyle(color: Colors.black54, fontSize: 13)),
                ],
              ),
            )
          else ...[
            FilledButton.icon(
              style: FilledButton.styleFrom(
                minimumSize: Size(0, foundAny ? 48 : 56),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              icon: Icon(
                Icons.photo_camera_rounded,
                size: foundAny ? 20 : 24,
              ),
              label: Text(
                foundAny ? '再拍一張' : '直接拍照辨識',
                style: TextStyle(
                  fontSize: foundAny ? 15 : 16.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
              onPressed: () => _pickAndDecode(ImagePickSource.camera),
            ),
            const SizedBox(height: 10),
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                minimumSize: Size(0, foundAny ? 44 : 48),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(15),
                ),
              ),
              icon: const Icon(Icons.photo_library_rounded, size: 20),
              label: Text(foundAny ? '再從相簿選一張' : '從相簿選擇'),
              onPressed: () => _pickAndDecode(ImagePickSource.gallery),
            ),
          ],
          if (_error != null) ...[
            const SizedBox(height: 12),
            Text(
              _error!,
              style: TextStyle(color: scheme.error, fontSize: 13),
            ),
          ],
        ],
      ),
    );
  }

  Widget _resultChip(
    BuildContext context,
    String label,
    bool found,
    int? length,
  ) {
    const accent = Color(0xFF2E7D32);
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
      decoration: BoxDecoration(
        color: found
            ? accent.withValues(alpha: 0.10)
            : scheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: found ? accent : scheme.outlineVariant,
          width: 1.1,
        ),
      ),
      child: Row(
        children: [
          Icon(
            found ? Icons.check_circle_rounded : Icons.radio_button_unchecked,
            size: 18,
            color: found ? accent : scheme.outline,
          ),
          const SizedBox(width: 8),
          Text(
            found ? '$label ✓' : label,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              color: found ? accent : scheme.onSurfaceVariant,
            ),
          ),
          const Spacer(),
          if (length != null)
            Text('$length 碼',
                style: const TextStyle(fontSize: 11, color: Colors.black38)),
        ],
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../data/sample_invoice.dart';

/// 雙機示範模式：本機螢幕顯示示範發票的左右 QR Code，
/// 另一台裝置用「掃描發票」功能對準即可測試完整流程。
class DemoScreen extends StatelessWidget {
  const DemoScreen({super.key});

  static const String route = '/demo';

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(
        title: const Text('雙機示範模式'),
        actions: [
          IconButton(
            tooltip: '顯示原始字串',
            icon: const Icon(Icons.data_object),
            onPressed: () => _showRawStrings(context),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: scheme.secondaryContainer,
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Text(
              '① 把這台裝置的螢幕亮度調高\n'
              '② 另一台裝置開啟「掃描發票」\n'
              '③ 對準下面兩個 QR Code（模擬發票左右兩碼）',
              style: TextStyle(fontSize: 13.5, height: 1.6),
            ),
          ),
          const SizedBox(height: 24),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: _qrPanel(
                  context,
                  label: '左碼（票頭 + 明細前半）',
                  data: SampleInvoice.left,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: _qrPanel(
                  context,
                  label: '右碼（明細接續）',
                  data: SampleInvoice.right,
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    '示範發票內容（財政部規格書 Ver 1.9 官方範例）',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13.5),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    '發票號碼 AB11223344（2013/05/23）\n'
                    '乾電池 1 × 105\n'
                    '口罩 1 × 210\n'
                    '牛奶 1 × 25\n'
                    '未稅銷售額 324 元，含稅總計 340 元',
                    style: TextStyle(fontSize: 13, height: 1.6),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _qrPanel(BuildContext context, {required String label, required String data}) {
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.black12),
          ),
          child: QrImageView(
            data: data,
            version: QrVersions.auto,
            errorCorrectionLevel: QrErrorCorrectLevel.L,
            backgroundColor: Colors.white,
            size: 160,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          label,
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
        ),
      ],
    );
  }

  void _showRawStrings(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('QR Code 原始字串'),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('左碼', style: TextStyle(fontWeight: FontWeight.bold)),
              SelectableText(SampleInvoice.left, style: const TextStyle(fontSize: 12)),
              const SizedBox(height: 12),
              const Text('右碼', style: TextStyle(fontWeight: FontWeight.bold)),
              SelectableText(SampleInvoice.right, style: const TextStyle(fontSize: 12)),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('關閉'),
          ),
        ],
      ),
    );
  }
}

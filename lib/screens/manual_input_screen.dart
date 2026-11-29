import 'package:flutter/material.dart';

import '../data/sample_invoice.dart';
import '../services/history_store.dart';
import '../services/invoice_parser.dart';
import 'result_screen.dart';

/// 手動輸入解析：貼上左右碼字串測試解析邏輯（免相機，開發除錯用）。
class ManualInputScreen extends StatefulWidget {
  const ManualInputScreen({super.key});

  static const String route = '/manual';

  @override
  State<ManualInputScreen> createState() => _ManualInputScreenState();
}

class _ManualInputScreenState extends State<ManualInputScreen> {
  final _leftController = TextEditingController();
  final _rightController = TextEditingController();

  @override
  void dispose() {
    _leftController.dispose();
    _rightController.dispose();
    super.dispose();
  }

  void _loadSample() {
    setState(() {
      _leftController.text = SampleInvoice.left;
      _rightController.text = SampleInvoice.right;
    });
  }

  void _parse() {
    final left = _leftController.text.trim();
    if (left.isEmpty) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('請貼上左側 QR Code 內容')));
      return;
    }
    final result = InvoiceParser.parse(
      left: left,
      right: _rightController.text.trim().isEmpty ? null : _rightController.text.trim(),
    );
    if (!result.isSuccess) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(result.error ?? '解析失敗')));
      return;
    }
    HistoryStore.add(result.invoice!).catchError((_) {});
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => ResultScreen(result: result)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('手動輸入解析')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.science_outlined,
                      size: 20, color: Theme.of(context).colorScheme.primary),
                  const SizedBox(width: 10),
                  const Expanded(
                    child: Text(
                      '貼上左右兩個 QR Code 的原始字串（可只貼左碼測試票頭解析）。'
                      '點「載入官方範例」可快速填入財政部規格書的示範資料。',
                      style: TextStyle(fontSize: 13, height: 1.5),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          _field('左側 QR Code（≥ 77 碼）', _leftController, maxLines: 4),
          const SizedBox(height: 12),
          _field('右側 QR Code（** 開頭，可留空）', _rightController, maxLines: 3),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  icon: const Icon(Icons.auto_awesome, size: 18),
                  label: const Text('載入官方範例'),
                  onPressed: _loadSample,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: FilledButton.icon(
                  icon: const Icon(Icons.play_arrow),
                  label: const Text('開始解析'),
                  onPressed: _parse,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _field(String label, TextEditingController controller,
      {int maxLines = 1}) {
    return TextField(
      controller: controller,
      maxLines: maxLines,
      style: const TextStyle(fontSize: 13, fontFamily: 'monospace'),
      decoration: InputDecoration(
        labelText: label,
        alignLabelWithHint: true,
        counterText: '',
      ),
    );
  }
}

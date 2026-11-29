import 'package:flutter/material.dart';

import '../models/invoice.dart';
import '../services/history_store.dart';
import 'result_screen.dart';

/// 掃描紀錄列表（依時間新→舊）。
class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  static const String route = '/history';

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  List<Invoice>? _entries;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _reload();
  }

  Future<void> _reload() async {
    final entries = await HistoryStore.load();
    if (!mounted) return;
    setState(() {
      _entries = entries;
      _loading = false;
    });
  }

  Future<void> _removeAt(int index) async {
    await HistoryStore.removeAt(index);
    await _reload();
  }

  Future<void> _confirmClear() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('清空所有紀錄？'),
        content: const Text('此操作無法復原。'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('清空'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await HistoryStore.clear();
      await _reload();
    }
  }

  @override
  Widget build(BuildContext context) {
    final entries = _entries;
    return Scaffold(
      appBar: AppBar(
        title: const Text('掃描紀錄'),
        actions: [
          if (entries != null && entries.isNotEmpty)
            IconButton(
              tooltip: '清空紀錄',
              icon: const Icon(Icons.delete_sweep),
              onPressed: _confirmClear,
            ),
        ],
      ),
      body: _buildBody(entries),
    );
  }

  Widget _buildBody(List<Invoice>? entries) {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (entries == null || entries.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.receipt_long, size: 64, color: Colors.black26),
            const SizedBox(height: 12),
            const Text('還沒有掃描紀錄', style: TextStyle(color: Colors.black45)),
          ],
        ),
      );
    }
    return ListView.builder(
      padding: const EdgeInsets.all(12),
      itemCount: entries.length,
      itemBuilder: (context, index) {
        final invoice = entries[index];
        return Dismissible(
          key: ValueKey('${invoice.invoiceNumber}_${invoice.scannedAt.millisecondsSinceEpoch}_$index'),
          direction: DismissDirection.endToStart,
          background: Container(
            alignment: Alignment.centerRight,
            padding: const EdgeInsets.only(right: 20),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.errorContainer,
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Icon(Icons.delete, color: Colors.white),
          ),
          onDismissed: (_) => _removeAt(index),
          child: Card(
            margin: const EdgeInsets.only(bottom: 10),
            child: ListTile(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              title: Text(
                invoice.invoiceNumber,
                style: const TextStyle(fontWeight: FontWeight.bold, letterSpacing: 1),
              ),
              subtitle: Text(
                '${invoice.invoiceDateFormatted}　${invoice.items.length} 筆品目\n${_formatTime(invoice.scannedAt)}'
                '${invoice.isComplete ? '' : '　（僅左碼）'}',
                style: const TextStyle(height: 1.4),
              ),
              trailing: Text(
                'NT\$ ${invoice.totalAmount}',
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
              ),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => ResultScreen(result: InvoiceParseResult.success(invoice)),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  String _formatTime(DateTime time) {
    final h = time.hour.toString().padLeft(2, '0');
    final m = time.minute.toString().padLeft(2, '0');
    return '${time.month}/${time.day} $h:$m';
  }
}

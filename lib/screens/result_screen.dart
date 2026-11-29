import 'package:flutter/material.dart';

import '../models/invoice.dart';

/// 解析結果畫面：顯示發票票頭資訊與消費明細。
class ResultScreen extends StatelessWidget {
  const ResultScreen({
    super.key,
    required this.result,
    this.allowRescan = false,
  });

  final InvoiceParseResult result;

  /// 是否顯示「掃描下一張」按鈕（由掃描流程進入時）。
  final bool allowRescan;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    if (!result.isSuccess) {
      return Scaffold(
        appBar: AppBar(title: const Text('解析失敗')),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.error_outline, size: 64, color: scheme.error),
                const SizedBox(height: 16),
                Text(
                  result.error ?? '無法解析',
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 15, height: 1.5),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final invoice = result.invoice!;

    return Scaffold(
      appBar: AppBar(
        title: const Text('解析結果'),
        actions: [
          if (allowRescan)
            IconButton(
              tooltip: '掃描下一張',
              icon: const Icon(Icons.photo_camera),
              onPressed: () => Navigator.of(context).pop(),
            ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _headerCard(context, invoice),
          if (invoice.warnings.isNotEmpty) ..._warningCards(context, invoice),
          _infoCard(context, invoice),
          _itemsCard(context, invoice),
          const SizedBox(height: 8),
          Text(
            '掃描時間：${_formatTime(invoice.scannedAt)}',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
          ),
        ],
      ),
    );
  }

  Widget _headerCard(BuildContext context, Invoice invoice) {
    final scheme = Theme.of(context).colorScheme;
    return Card(
      color: scheme.primaryContainer,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(
                  invoice.invoiceNumber,
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                        letterSpacing: 2,
                      ),
                ),
                const Spacer(),
                _completeBadge(invoice),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              '開立日期 ${invoice.invoiceDateFormatted}　隨機碼 ${invoice.randomCode.isEmpty ? '-' : invoice.randomCode}',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const SizedBox(height: 16),
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  '總計 NT\$',
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
                const Spacer(),
                Text(
                  _money(invoice.totalAmount),
                  style: Theme.of(context).textTheme.displaySmall?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _completeBadge(Invoice invoice) {
    final (color, label) = invoice.isComplete
        ? (const Color(0xFF2E7D32), '左右碼完整')
        : (const Color(0xFFF9A825), '僅左碼');
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color),
      ),
      child: Text(
        label,
        style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: color),
      ),
    );
  }

  Iterable<Widget> _warningCards(BuildContext context, Invoice invoice) sync* {
    final scheme = Theme.of(context).colorScheme;
    for (final warning in invoice.warnings) {
      yield Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: scheme.errorContainer.withValues(alpha: 0.5),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(Icons.info_outline, size: 18, color: scheme.onErrorContainer),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                warning,
                style: TextStyle(
                  fontSize: 12.5,
                  height: 1.4,
                  color: scheme.onErrorContainer,
                ),
              ),
            ),
          ],
        ),
      );
    }
  }

  Widget _infoCard(BuildContext context, Invoice invoice) {
    final rows = <(String, String)>[
      ('未稅銷售額', 'NT\$ ${_money(invoice.salesAmount)}'),
      ('稅額（推估）', 'NT\$ ${_money(invoice.taxAmount)}'),
      ('買方統編', invoice.buyerTaxId == '00000000' ? '一般消費者' : invoice.buyerTaxId),
      ('賣方統編', invoice.sellerTaxId),
      ('中文編碼', invoice.encodingLabel),
      (
        '品目筆數',
        invoice.itemTotalCount == null
            ? '-'
            : '${invoice.items.length} / ${invoice.itemTotalCount} 筆'
      ),
      if (invoice.selfUseArea.isNotEmpty && invoice.selfUseArea != '**********')
        ('營業人自用區', invoice.selfUseArea),
    ];

    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: Column(
          children: [
            for (final (label, value) in rows)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 7),
                child: Row(
                  children: [
                    Text(
                      label,
                      style: const TextStyle(
                        fontSize: 13.5,
                        color: Colors.black54,
                      ),
                    ),
                    const Spacer(),
                    Text(
                      value,
                      style: const TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _itemsCard(BuildContext context, Invoice invoice) {
    final scheme = Theme.of(context).colorScheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '消費明細（${invoice.items.length} 筆）',
              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 8),
            if (invoice.items.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Text(
                  invoice.isComplete ? '此發票 QR Code 未記載明細' : '讀到右碼後將顯示完整明細',
                  style: const TextStyle(fontSize: 13, color: Colors.black45),
                ),
              )
            else
              for (var i = 0; i < invoice.items.length; i++) _itemRow(invoice.items[i], i),
            const Divider(height: 20),
            Row(
              children: [
                Text(
                  '明細加總',
                  style: TextStyle(fontSize: 13, color: scheme.onSurfaceVariant),
                ),
                const Spacer(),
                Text(
                  'NT\$ ${_money(invoice.itemsSum)}',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _itemRow(InvoiceItem item, int index) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        children: [
          Text(
            '${index + 1}. ',
            style: const TextStyle(fontSize: 13.5, color: Colors.black38),
          ),
          Expanded(
            child: Text(
              item.name.isEmpty ? '（無品名）' : item.name,
              style: const TextStyle(fontSize: 14),
            ),
          ),
          Text(
            '${_num(item.quantity)} × ${_num(item.unitPrice)} = ${_num(item.amount)}',
            style: const TextStyle(
              fontSize: 13,
              color: Colors.black54,
              fontFeatures: [],
            ),
          ),
        ],
      ),
    );
  }

  String _formatTime(DateTime time) {
    final h = time.hour.toString().padLeft(2, '0');
    final m = time.minute.toString().padLeft(2, '0');
    final s = time.second.toString().padLeft(2, '0');
    return '${time.year}/${time.month.toString().padLeft(2, '0')}/${time.day.toString().padLeft(2, '0')} $h:$m:$s';
  }

  String _money(int value) =>
      value.toString().replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (m) => ',');

  String _num(double value) =>
      value == value.roundToDouble() ? value.toInt().toString() : value.toString();
}

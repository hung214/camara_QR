/// 掃描紀錄儲存（Web 上透過 localStorage 持久化）。
library;

import 'dart:convert';

import 'package:camara_qr/models/invoice.dart';
import 'package:shared_preferences/shared_preferences.dart';

class HistoryStore {
  HistoryStore._();

  static const String _storageKey = 'invoice_history_v1';

  /// 最多保存筆數，避免 localStorage 無限成長。
  static const int maxEntries = 100;

  static Future<List<Invoice>> load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_storageKey);
    if (raw == null || raw.isEmpty) return <Invoice>[];
    try {
      final decoded = jsonDecode(raw) as List<Object?>;
      return decoded
          .whereType<Map<String, dynamic>>()
          .map(Invoice.fromJson)
          .toList();
    } catch (_) {
      return <Invoice>[];
    }
  }

  static Future<void> add(Invoice invoice) async {
    final entries = await load();
    entries.insert(0, invoice);
    if (entries.length > maxEntries) {
      entries.removeRange(maxEntries, entries.length);
    }
    await _save(entries);
  }

  static Future<void> removeAt(int index) async {
    final entries = await load();
    if (index < 0 || index >= entries.length) return;
    entries.removeAt(index);
    await _save(entries);
  }

  static Future<void> clear() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_storageKey);
  }

  static Future<void> _save(List<Invoice> entries) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _storageKey,
      jsonEncode(entries.map((entry) => entry.toJson()).toList()),
    );
  }
}

/// 圖片 QR 掃描的共用型別。
library;

import 'dart:typed_data';

/// 圖片來源：相簿挑選或直接開啟相機拍照。
enum ImagePickSource {
  /// 開啟系統相簿／檔案選擇器（iOS 會提供「拍照 / 照片圖庫」選單）。
  gallery,

  /// 直接開啟後置鏡頭拍照（`capture="environment"`）。
  camera,
}

/// 解碼後的圖片與 QR 值清單。
class PickedInvoiceImage {
  const PickedInvoiceImage({required this.bytes, required this.qrValues});

  /// 原圖位元組（供 UI 預覽）。
  final Uint8List bytes;

  /// 圖片中所有 QR Code 的原始字串。
  final List<String> qrValues;
}

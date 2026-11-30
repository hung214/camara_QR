/// 非 Web 平台的 stub：原生 App 可改接 image_picker 實作。
library;

import 'dart:typed_data';

class PickedInvoiceImage {
  const PickedInvoiceImage({required this.bytes, required this.qrValues});

  final Uint8List bytes;
  final List<String> qrValues;
}

Future<PickedInvoiceImage?> pickAndDecodeInvoiceImage() async => null;

/// 非 Web 平台的 stub：原生 App 可改接 image_picker 實作。
library;

import 'image_qr_scanner_types.dart';

Future<PickedInvoiceImage?> pickAndDecodeInvoiceImage({
  ImagePickSource source = ImagePickSource.gallery,
}) async => null;

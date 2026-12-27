import 'dart:js_interop';

import 'package:web/web.dart' as web;

import 'csv_exporter.dart';

Future<CsvExportResult> saveCsvFile({
  required String fileName,
  required String csvContent,
  required int rowCount,
}) async {
  final blob = web.Blob(
    [csvContent.toJS].toJS,
    web.BlobPropertyBag(type: 'text/csv;charset=utf-8'),
  );
  final url = web.URL.createObjectURL(blob);
  final anchor = web.document.createElement('a') as web.HTMLAnchorElement
    ..href = url
    ..download = fileName
    ..style.display = 'none';
  web.document.body?.appendChild(anchor);
  anchor.click();
  anchor.remove();
  web.URL.revokeObjectURL(url);

  return CsvExportResult(
    fileName: fileName,
    rowCount: rowCount,
    message: 'Downloaded $fileName ($rowCount transactions).',
  );
}

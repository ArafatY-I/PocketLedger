import 'dart:io';

import 'csv_exporter.dart';

Future<CsvExportResult> saveCsvFile({
  required String fileName,
  required String csvContent,
  required int rowCount,
}) async {
  final Directory baseDir = _resolveExportDirectory();
  if (!await baseDir.exists()) {
    await baseDir.create(recursive: true);
  }
  final file = File('${baseDir.path}${Platform.pathSeparator}$fileName');
  await file.writeAsString(csvContent, flush: true);
  return CsvExportResult(
    fileName: fileName,
    rowCount: rowCount,
    savedPath: file.path,
    message: 'Saved $rowCount transactions to ${file.path}',
  );
}

Directory _resolveExportDirectory() {
  if (Platform.isAndroid) {
    final downloads = Directory('/storage/emulated/0/Download');
    if (downloads.existsSync()) return downloads;
  }
  final home = Platform.environment['USERPROFILE'] ?? Platform.environment['HOME'];
  if (home != null && home.isNotEmpty) {
    final downloads = Directory('$home${Platform.pathSeparator}Downloads');
    if (downloads.existsSync()) return downloads;
  }
  return Directory.systemTemp;
}

import 'csv_exporter.dart';

Future<CsvExportResult> saveCsvFile({
  required String fileName,
  required String csvContent,
  required int rowCount,
}) async {
  throw UnsupportedError('CSV export is not supported on this platform.');
}

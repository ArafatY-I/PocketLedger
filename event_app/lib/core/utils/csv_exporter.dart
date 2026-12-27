import '../../models/transaction_model.dart';
import 'csv_exporter_stub.dart'
    if (dart.library.js_interop) 'csv_exporter_web.dart'
    if (dart.library.io) 'csv_exporter_io.dart' as platform;
import 'date_utils.dart';

class CsvExportResult {
  const CsvExportResult({
    required this.fileName,
    required this.rowCount,
    required this.message,
    this.savedPath,
  });

  final String fileName;
  final int rowCount;
  final String message;
  final String? savedPath;
}

/// Generates RFC-4180 CSV content and exports it per platform without extra
/// cloud writes or deletions.
class CsvExporter {
  CsvExporter._();

  static String encodeTransactions(
    List<TransactionModel> transactions, {
    required String currencyCode,
  }) {
    final buffer = StringBuffer();
    buffer.writeln(
      'Date,Title,Category,Type,Amount ($currencyCode),Payment Method,Description',
    );
    final sorted = [...transactions]..sort((a, b) => b.date.compareTo(a.date));
    for (final tx in sorted) {
      final fields = [
        AppDateUtils.formatIso(tx.date),
        tx.title,
        tx.categoryName,
        tx.type == TransactionType.income ? 'Income' : 'Expense',
        tx.amount.toStringAsFixed(2),
        tx.paymentMethod,
        tx.description,
      ];
      buffer.writeln(fields.map(_escape).join(','));
    }
    return buffer.toString();
  }

  static Future<CsvExportResult> exportTransactions({
    required List<TransactionModel> transactions,
    required DateTime startDate,
    required DateTime endDate,
    required String currencyCode,
  }) async {
    final csv = encodeTransactions(transactions, currencyCode: currencyCode);
    final fileName =
        'pocketledger_${AppDateUtils.formatIso(startDate)}_to_${AppDateUtils.formatIso(endDate)}.csv';
    return platform.saveCsvFile(
      fileName: fileName,
      csvContent: csv,
      rowCount: transactions.length,
    );
  }

  static String _escape(String value) {
    final sanitized = value.replaceAll('\r\n', ' ').replaceAll('\n', ' ');
    final needsQuotes =
        sanitized.contains(',') ||
        sanitized.contains('"') ||
        sanitized.contains('\n');
    // Mitigate spreadsheet formula injection for untrusted text fields.
    final safeValue =
        sanitized.isNotEmpty && '=+-@'.contains(sanitized[0])
            ? "'$sanitized"
            : sanitized;
    if (!needsQuotes) return safeValue;
    return '"${safeValue.replaceAll('"', '""')}"';
  }
}

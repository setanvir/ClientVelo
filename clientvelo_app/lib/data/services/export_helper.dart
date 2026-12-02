import '../models/lead_model.dart';

/// Generates RFC 4180 CSV content for lead exports.
class ExportHelper {
  static String toCsv(List<Lead> leads) {
    final buffer = StringBuffer();
    buffer.writeln(
      'businessName,category,city,email,phone,website,status,score',
    );
    for (final lead in leads) {
      final row = [
        _csvCell(lead.businessName),
        _csvCell(lead.category),
        _csvCell(lead.city),
        _csvCell(lead.email ?? ''),
        _csvCell(lead.phone ?? ''),
        _csvCell(lead.website ?? ''),
        _csvCell(lead.status.label),
        _csvCell(lead.qualificationScore?.toStringAsFixed(0) ?? ''),
      ].join(',');
      buffer.writeln(row);
    }
    return buffer.toString();
  }

  static String _csvCell(String raw) {
    final escaped = raw.replaceAll('"', '""');
    return '"$escaped"';
  }
}

import 'datatable_exporter.dart';
import 'datatable_models.dart';
import 'datatable_row.dart';
import 'datatable_settings.dart';

/// Handles built-in and custom datatable export flows.
class DatatableExportController {
  /// Exports rows to XLSX using a custom callback when provided.
  Future<void> exportXlsx({
    required DatatableSettings settings,
    required List<DatatableRow> rows,
    required String title,
    required DatatableExportXlsxCallback? onExportXlsx,
    bool english = false,
  }) async {
    if (onExportXlsx != null) {
      await onExportXlsx(rows, settings.exportColumns);
      return;
    }

    DatatableExporter.exportXlsx(
      settings: settings,
      rows: rows,
      title: title,
      english: english,
    );
  }

  /// Exports rows to PDF using a custom callback when provided.
  Future<void> exportPdf({
    required DatatableSettings settings,
    required List<DatatableRow> rows,
    required String title,
    required DatatableExportPdfCallback? onExportPdf,
    bool english = false,
    bool isPrint = false,
    bool isDownload = true,
  }) async {
    if (onExportPdf != null) {
      await onExportPdf(rows, settings.visibleExportColumns);
      return;
    }

    await DatatableExporter.exportPdf(
      settings: settings,
      rows: rows,
      title: title,
      english: english,
      isPrint: isPrint,
      isDownload: isDownload,
    );
  }
}

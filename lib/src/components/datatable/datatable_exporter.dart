//datatable_exporter.dart
import 'dart:async';
import 'dart:html';
import 'dart:js_util' as js_util;
import 'dart:math' as math;

import 'package:intl/intl.dart';

import '../../core/lite_xlsx.dart';
import '../../core/tine_pdf.dart' as tine_pdf;
import 'datatable_col.dart';
import 'datatable_row.dart';
import 'datatable_settings.dart';

class _PreparedPdfRow {
  final bool isGroupTitle;
  final List<List<String>> cellLines;
  final double height;

  const _PreparedPdfRow({
    required this.isGroupTitle,
    required this.cellLines,
    required this.height,
  });

  factory _PreparedPdfRow.groupTitle({
    required List<String> lines,
    required double height,
  }) {
    return _PreparedPdfRow(
      isGroupTitle: true,
      cellLines: <List<String>>[lines],
      height: height,
    );
  }

  factory _PreparedPdfRow.normal({
    required List<List<String>> cellLines,
    required double height,
  }) {
    return _PreparedPdfRow(
      isGroupTitle: false,
      cellLines: cellLines,
      height: height,
    );
  }
}

class DatatableExporter {
  /// Exports every exportable column to an XLSX file.
  ///
  /// [title] names the downloaded file and the worksheet; it comes resolved
  /// from `LiDatatableComponent.resolvedExportFileName`. [english] picks the
  /// fallback name used when [title] has nothing left after sanitizing.
  static void exportXlsx({
    required DatatableSettings settings,
    required List<DatatableRow> rows,
    required String title,
    bool english = false,
  }) {
    // Always export all exportable columns regardless of visibility.
    final allColumns = settings.exportColumns;
    if (allColumns.isEmpty) {
      return;
    }

    final workbook = <String, dynamic>{
      'sheets': <Map<String, dynamic>>[
        <String, dynamic>{
          'name': sheetName(title, english: english),
          'data': <List<dynamic>>[
            allColumns.map((col) => col.title).toList(),
            ..._buildExportRows(rows, allColumns),
          ],
        },
      ],
    };

    final bytes = LiteXlsx.create(workbook);
    _downloadBytes(
      bytes,
      'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
      '${fileBaseName(title, english: english)}.xlsx',
    );
  }

  /// Exports the visible exportable columns to a PDF document.
  ///
  /// [title] is printed in the page header and names the downloaded file.
  /// [english] localizes the issue line and the fallback name.
  static Future<void> exportPdf({
    required DatatableSettings settings,
    required List<DatatableRow> rows,
    required String title,
    bool english = false,
    bool isPrint = false,
    bool isDownload = true,
  }) async {
    final visibleColumns = _visibleExportColumns(settings);
    if (visibleColumns.isEmpty) {
      return;
    }

    final rowsData = _buildExportRows(rows, visibleColumns);
    final doc = tine_pdf.TinePDF();

    final useA3Landscape = visibleColumns.length > 8;
    final pageWidth = useA3Landscape ? 1191.0 : 842.0;
    final pageHeight = useA3Landscape ? 842.0 : 595.0;

    const margin = 32.0;
    const titleSize = 16.0;
    const metaSize = 9.0;
    final textSize = visibleColumns.length >= 10 ? 8.0 : 9.0;
    const cellPaddingX = 4.0;
    const cellPaddingY = 5.0;
    const lineSpacing = 2.0;

    final tableWidth = pageWidth - (margin * 2);
    final colWidths = _buildPdfColumnWidths(
      visibleColumns: visibleColumns,
      rowsData: rowsData,
      tableWidth: tableWidth,
      fontSize: textSize,
      horizontalPadding: cellPaddingX * 2,
    );

    final headerTitle = title.trim().isNotEmpty
        ? title.trim()
        : fileBaseName(title, english: english);
    final issuedAt = DateTime.now();

    final headerLines = <List<String>>[
      for (var i = 0; i < visibleColumns.length; i++)
        _wrapTextForPdf(
          visibleColumns[i].title,
          math.max(12.0, colWidths[i] - (cellPaddingX * 2)),
          textSize,
        ),
    ];

    final headerMaxLines = headerLines.fold<int>(
      1,
      (acc, lines) => math.max(acc, lines.length),
    );

    final headerHeight = _rowHeightForLines(
      headerMaxLines,
      fontSize: textSize,
      paddingY: cellPaddingY,
      lineSpacing: lineSpacing,
    );

    final preparedRows = <_PreparedPdfRow>[];
    for (final row in rowsData) {
      if (row.length == 1 && visibleColumns.length > 1) {
        final lines = _wrapTextForPdf(
          row.first,
          math.max(12.0, tableWidth - (cellPaddingX * 2)),
          textSize,
        );
        preparedRows.add(
          _PreparedPdfRow.groupTitle(
            lines: lines,
            height: _rowHeightForLines(
              lines.length,
              fontSize: textSize,
              paddingY: cellPaddingY,
              lineSpacing: lineSpacing,
            ),
          ),
        );
        continue;
      }

      final cellLines = <List<String>>[];
      var maxLines = 1;

      for (var i = 0; i < visibleColumns.length; i++) {
        final value = i < row.length ? row[i] : '';
        final lines = _wrapTextForPdf(
          value,
          math.max(12.0, colWidths[i] - (cellPaddingX * 2)),
          textSize,
        );
        cellLines.add(lines);
        maxLines = math.max(maxLines, lines.length);
      }

      preparedRows.add(
        _PreparedPdfRow.normal(
          cellLines: cellLines,
          height: _rowHeightForLines(
            maxLines,
            fontSize: textSize,
            paddingY: cellPaddingY,
            lineSpacing: lineSpacing,
          ),
        ),
      );
    }

    final titleBlockHeight = titleSize + 6 + metaSize + 13;
    final firstPageAvailableHeight =
        pageHeight - (margin * 2) - titleBlockHeight - headerHeight;

    final pages = <List<_PreparedPdfRow>>[];
    var currentPageRows = <_PreparedPdfRow>[];
    var remainingHeight = firstPageAvailableHeight;

    for (final row in preparedRows) {
      final rowHeight = row.height;

      if (currentPageRows.isNotEmpty && rowHeight > remainingHeight) {
        pages.add(currentPageRows);
        currentPageRows = <_PreparedPdfRow>[];
        remainingHeight = firstPageAvailableHeight;
      }

      currentPageRows.add(row);
      remainingHeight -= rowHeight;
    }

    if (currentPageRows.isNotEmpty) {
      pages.add(currentPageRows);
    }

    if (pages.isEmpty) {
      pages.add(const <_PreparedPdfRow>[]);
    }

    for (var pageIndex = 0; pageIndex < pages.length; pageIndex++) {
      final pageRows = pages[pageIndex];

      doc.page(
        width: pageWidth,
        height: pageHeight,
        build: (ctx) {
          var cursorTop = pageHeight - margin;

          ctx.text(
            headerTitle,
            margin,
            cursorTop - titleSize,
            titleSize,
            color: '#1f2937',
          );
          cursorTop -= titleSize + 6;

          ctx.text(
            pdfIssueLine(issuedAt, pageIndex + 1, english: english),
            margin,
            cursorTop - metaSize,
            metaSize,
            color: '#6b7280',
          );
          cursorTop -= metaSize + 13;

          final headerBottom = cursorTop - headerHeight;
          ctx.rect(margin, headerBottom, tableWidth, headerHeight, '#e9ecef');

          var x = margin;
          for (var i = 0; i < visibleColumns.length; i++) {
            _drawWrappedText(
              ctx: ctx,
              lines: headerLines[i],
              x: x,
              top: cursorTop,
              width: colWidths[i],
              fontSize: textSize,
              paddingX: cellPaddingX,
              paddingY: cellPaddingY,
              lineSpacing: lineSpacing,
              color: '#111827',
            );

            if (i > 0) {
              ctx.line(x, headerBottom, x, cursorTop, '#d1d5db', 0.5);
            }

            x += colWidths[i];
          }

          ctx.line(
            margin,
            headerBottom,
            margin + tableWidth,
            headerBottom,
            '#cbd5e1',
            0.75,
          );

          cursorTop = headerBottom;

          for (final row in pageRows) {
            final rowBottom = cursorTop - row.height;

            if (row.isGroupTitle) {
              ctx.rect(margin, rowBottom, tableWidth, row.height, '#f8f9fa');
              _drawWrappedText(
                ctx: ctx,
                lines: row.cellLines.first,
                x: margin,
                top: cursorTop,
                width: tableWidth,
                fontSize: textSize,
                paddingX: cellPaddingX,
                paddingY: cellPaddingY,
                lineSpacing: lineSpacing,
                color: '#374151',
              );
            } else {
              var cellX = margin;
              for (var i = 0; i < visibleColumns.length; i++) {
                _drawWrappedText(
                  ctx: ctx,
                  lines: row.cellLines[i],
                  x: cellX,
                  top: cursorTop,
                  width: colWidths[i],
                  fontSize: textSize,
                  paddingX: cellPaddingX,
                  paddingY: cellPaddingY,
                  lineSpacing: lineSpacing,
                  color: '#111827',
                );

                if (i > 0) {
                  ctx.line(cellX, rowBottom, cellX, cursorTop, '#e5e7eb', 0.5);
                }

                cellX += colWidths[i];
              }
            }

            ctx.line(
              margin,
              rowBottom,
              margin + tableWidth,
              rowBottom,
              '#e5e7eb',
              0.5,
            );

            cursorTop = rowBottom;
          }
        },
      );
    }

    final bytes = doc.build();
    if (isDownload) {
      _downloadBytes(
        bytes,
        'application/pdf',
        '${fileBaseName(title, english: english)}.pdf',
      );
    }
    if (isPrint) {
      _openForPrint(bytes, 'application/pdf');
    }
  }

  static List<DatatableCol> _visibleExportColumns(DatatableSettings settings) {
    return settings.visibleExportColumns;
  }

  static List<List<String>> _buildExportRows(
    List<DatatableRow> rows,
    List<DatatableCol> visibleColumns,
  ) {
    final exportRows = <List<String>>[];
    for (final row in rows) {
      if (row.type == DatatableRowType.groupTitle) {
        final label = row.columns
            .map(_plainTextFromColumn)
            .where((value) => value.isNotEmpty)
            .join(' / ');
        if (label.isNotEmpty) {
          exportRows.add(<String>[label]);
        }
        continue;
      }

      exportRows.add(<String>[
        for (final visibleColumn in visibleColumns)
          _plainTextFromColumn(
            row.columns.firstWhere(
              (column) => column.key == visibleColumn.key,
              orElse: () => DatatableCol(
                key: visibleColumn.key,
                title: visibleColumn.title,
              ),
            ),
          ),
      ]);
    }
    return exportRows;
  }

  static String _plainTextFromColumn(DatatableCol col) {
    if (col.htmlElement != null) {
      return col.htmlElement!.text?.trim() ?? '';
    }
    return plainTextFromHtml(col.value);
  }

  /// Extracts the visible text of a cell value that may contain HTML.
  ///
  /// The markup is parsed into an inert document created by [DomParser]:
  /// it has no browsing context, so scripts never run, event handlers such
  /// as `onerror` never fire and images or other resources are never
  /// fetched. Parsing the value into an element of the live document (even
  /// a detached one) would load `<img src=x onerror=...>` and execute the
  /// handler, which turns exporting a table into running data as code.
  static String plainTextFromHtml(String value) {
    final raw = value.trim();
    if (raw.isEmpty) {
      return '';
    }

    final parsed = DomParser().parseFromString(raw, 'text/html');
    final root = parsed.querySelector('body') ?? parsed.documentElement;
    final normalized = root?.text?.replaceAll(RegExp(r'\s+'), ' ').trim() ?? '';

    return normalized.isNotEmpty ? normalized : raw;
  }

  /// Default export name when the table does not provide one.
  static String defaultTitle({bool english = false}) =>
      english ? 'Report' : 'Relatório';

  /// Worksheet name for [title]: XLSX forbids `[]:*?/\`, an apostrophe at
  /// either end and names longer than 31 characters.
  static String sheetName(String title, {bool english = false}) {
    var base = title
        .replaceAll(RegExp(r'[\[\]\*:/\\?\x00-\x1F]'), ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    if (base.length > 31) {
      base = base.substring(0, 31);
    }
    base = base.replaceAll(RegExp(r"^[\s']+|[\s']+$"), '');
    return base.isNotEmpty ? base : defaultTitle(english: english);
  }

  /// File name (without extension) for [title], free of the characters
  /// that file systems reject (`\/:*?"<>|` and control characters).
  static String fileBaseName(String title, {bool english = false}) {
    final base = title
        .replaceAll(RegExp(r'[\\/:*?"<>|\x00-\x1F]'), ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    return base.isNotEmpty ? base : defaultTitle(english: english);
  }

  /// "Issued on ... | Page N" line of the PDF header, in the locale picked
  /// by [english].
  static String pdfIssueLine(DateTime issuedAt, int page,
      {bool english = false}) {
    if (english) {
      final when = DateFormat("MM/dd/yyyy 'at' HH:mm").format(issuedAt);
      return 'Issued on $when | Page $page';
    }
    final when = DateFormat("dd/MM/yyyy 'às' HH:mm").format(issuedAt);
    return 'Emitido em $when | Página $page';
  }

  static List<double> _buildPdfColumnWidths({
    required List<DatatableCol> visibleColumns,
    required List<List<String>> rowsData,
    required double tableWidth,
    required double fontSize,
    required double horizontalPadding,
  }) {
    if (visibleColumns.isEmpty) {
      return const <double>[];
    }

    final sampleRows = rowsData.take(200).toList(growable: false);
    final rawWidths = <double>[];

    for (var i = 0; i < visibleColumns.length; i++) {
      var preferredWidth = tine_pdf.TinePDF.measureText(
            visibleColumns[i].title,
            fontSize,
          ) +
          horizontalPadding;

      for (final row in sampleRows) {
        if (row.length == 1 && visibleColumns.length > 1) {
          continue;
        }

        final value = i < row.length ? row[i] : '';
        if (value.isEmpty) {
          continue;
        }

        preferredWidth = math.max(
          preferredWidth,
          tine_pdf.TinePDF.measureText(value, fontSize) + horizontalPadding,
        );
      }

      preferredWidth = preferredWidth.clamp(72.0, tableWidth * 0.35).toDouble();
      rawWidths.add(preferredWidth);
    }

    final totalPreferred = rawWidths.fold<double>(0.0, (a, b) => a + b);
    if (totalPreferred <= 0) {
      return List<double>.filled(
        visibleColumns.length,
        tableWidth / visibleColumns.length,
      );
    }

    return rawWidths
        .map((width) => (width / totalPreferred) * tableWidth)
        .toList(growable: false);
  }

  static List<String> _wrapTextForPdf(
    String value,
    double width,
    double fontSize,
  ) {
    final normalized = value.replaceAll(RegExp(r'\s+'), ' ').trim();
    if (normalized.isEmpty) {
      return const <String>[''];
    }

    if (tine_pdf.TinePDF.measureText(normalized, fontSize) <= width) {
      return <String>[normalized];
    }

    final words = normalized.split(' ');
    final lines = <String>[];
    var current = '';

    for (final word in words) {
      if (current.isEmpty) {
        if (tine_pdf.TinePDF.measureText(word, fontSize) <= width) {
          current = word;
        } else {
          lines.addAll(_breakLongToken(word, width, fontSize));
        }
        continue;
      }

      final candidate = '$current $word';
      if (tine_pdf.TinePDF.measureText(candidate, fontSize) <= width) {
        current = candidate;
        continue;
      }

      lines.add(current);

      if (tine_pdf.TinePDF.measureText(word, fontSize) <= width) {
        current = word;
      } else {
        lines.addAll(_breakLongToken(word, width, fontSize));
        current = '';
      }
    }

    if (current.isNotEmpty) {
      lines.add(current);
    }

    return lines.isEmpty ? const <String>[''] : lines;
  }

  static List<String> _breakLongToken(
    String token,
    double width,
    double fontSize,
  ) {
    final parts = <String>[];
    var remaining = token;

    while (remaining.isNotEmpty) {
      var end = 1;

      while (end <= remaining.length &&
          tine_pdf.TinePDF.measureText(
                remaining.substring(0, end),
                fontSize,
              ) <=
              width) {
        end++;
      }

      var safeEnd = end - 1;
      if (safeEnd <= 0) {
        safeEnd = 1;
      }
      // Never split a surrogate pair: each half would become its own "?".
      if (safeEnd < remaining.length &&
          _isHighSurrogate(remaining.codeUnitAt(safeEnd - 1))) {
        safeEnd = safeEnd > 1 ? safeEnd - 1 : safeEnd + 1;
      }

      parts.add(remaining.substring(0, safeEnd));
      remaining = remaining.substring(safeEnd);
    }

    return parts;
  }

  static bool _isHighSurrogate(int codeUnit) =>
      codeUnit >= 0xD800 && codeUnit <= 0xDBFF;

  static double _rowHeightForLines(
    int lineCount, {
    required double fontSize,
    required double paddingY,
    required double lineSpacing,
  }) {
    final safeLineCount = math.max(1, lineCount);
    return (paddingY * 2) +
        (safeLineCount * fontSize) +
        ((safeLineCount - 1) * lineSpacing);
  }

  static void _drawWrappedText({
    required dynamic ctx,
    required List<String> lines,
    required double x,
    required double top,
    required double width,
    required double fontSize,
    required double paddingX,
    required double paddingY,
    required double lineSpacing,
    required String color,
  }) {
    var baseline = top - paddingY - fontSize;
    for (final line in lines) {
      ctx.text(
        line,
        x + paddingX,
        baseline,
        fontSize,
        color: color,
      );
      baseline -= fontSize + lineSpacing;
    }
  }

  static void _downloadBytes(
      List<int> bytes, String mimeType, String fileName) {
    final blob = Blob(<Object>[bytes], mimeType);
    final url = Url.createObjectUrlFromBlob(blob);

    final anchor = AnchorElement(href: url)
      ..download = fileName
      ..style.display = 'none';

    document.body?.append(anchor);
    anchor.click();
    anchor.remove();
    Url.revokeObjectUrl(url);
  }

  static void _openForPrint(List<int> bytes, String mimeType) {
    final blob = Blob(<Object>[bytes], mimeType);
    final url = Url.createObjectUrlFromBlob(blob);
    final win = window.open(url, '_blank');

    Timer(const Duration(milliseconds: 300), () {
      js_util.callMethod(win, 'focus', const <Object>[]);
      js_util.callMethod(win, 'print', const <Object>[]);
      Url.revokeObjectUrl(url);
    });
  }
}

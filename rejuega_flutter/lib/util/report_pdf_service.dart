// (fix) Compatible con pdf 3.13.1:
// (fix) - crossAxisAlignment (no "cross")
// (fix) - paths dibujados directo en el canvas con curveTo()
// (fix) - barras con Stack de ancho fijo (no existe FractionallySizedBox)
// (fix) - sin TextOverflow.ellipsis (no existe en pdf)
// (fix) - normalización _safe() para caracteres Unicode no soportados por Helvetica (Latin-1)
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

class ReportMeta {
  final String titulo;
  final String periodo;
  final String generadoPor;
  final String filtros;
  const ReportMeta({
    required this.titulo,
    required this.periodo,
    required this.generadoPor,
    required this.filtros,
  });
}

class KpiPdf {
  final String valor;
  final String etiqueta;
  const KpiPdf(this.valor, this.etiqueta);
}

class BarraPdf {
  final String etiqueta;
  final double valor;
  final String suffix;
  const BarraPdf(this.etiqueta, this.valor, [this.suffix = '']);
}

class ReportPdfService {
  static const _verde = PdfColor.fromInt(0xFF388E3C);
  static const _verdeClaro = PdfColor.fromInt(0xFFE8F5E9);

  // (fix) Normaliza texto para las fuentes estándar del PDF.
  // (fix) Helvetica soporta Latin-1, pero no subíndices Unicode ni flechas.
  static String _safe(String? s) {
    if (s == null) return '';
    return s
        .replaceAll('₂', '²')       // CO₂  → CO²  (superíndice sí está en Helvetica)
        .replaceAll('→', ' a ')     // 30/10 → 30/11  (palabra en vez de flecha)
        .replaceAll('✓', '(ok)')
        .replaceAll('✗', '(x)')
        .replaceAll('•', '-')
        .replaceAll('—', '-')
        .replaceAll('–', '-')
        .replaceAll('€', 'EUR')
        .replaceAll('£', 'GBP');
  }

  // (nuevo) Exportación genérica con vista previa / imprimir / compartir.
  static Future<void> exportar({
    required ReportMeta meta,
    required List<KpiPdf> kpis,
    List<BarraPdf> barras = const [],
    String? tituloBarras,
    List<String> headers = const [],
    List<List<String>> tabla = const [],
    String? tituloTabla,
  }) async {
    // (fix) Normaliza todos los textos antes de dibujar. Las pantallas siguen mostrando
    // (fix) CO₂ y →, pero el PDF los convierte automáticamente.
    final safeMeta = ReportMeta(
      titulo: _safe(meta.titulo),
      periodo: _safe(meta.periodo),
      generadoPor: _safe(meta.generadoPor),
      filtros: _safe(meta.filtros),
    );
    final safeKpis = kpis
        .map((k) => KpiPdf(_safe(k.valor), _safe(k.etiqueta)))
        .toList();
    final safeBarras = barras
        .map((b) => BarraPdf(_safe(b.etiqueta), b.valor, _safe(b.suffix)))
        .toList();
    final safeHeaders = headers.map(_safe).toList();
    final safeTabla = tabla.map((row) => row.map(_safe).toList()).toList();
    final safeTituloBarras = tituloBarras == null ? null : _safe(tituloBarras);
    final safeTituloTabla = tituloTabla == null ? null : _safe(tituloTabla);

    final doc = pw.Document();
    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.fromLTRB(24, 16, 24, 28),
        header: (ctx) => _header(safeMeta),
        footer: (ctx) => _footer(ctx),
        build: (ctx) => [
          _kpis(safeKpis),
          if (safeBarras.isNotEmpty) ...[
            pw.SizedBox(height: 14),
            _section(safeTituloBarras ?? 'Distribución'),
            _barras(safeBarras),
          ],
          if (safeTabla.isNotEmpty) ...[
            pw.SizedBox(height: 14),
            _section(safeTituloTabla ?? 'Detalle'),
            _tabla(safeHeaders, safeTabla),
          ],
        ],
      ),
    );
    await Printing.layoutPdf(onLayout: (format) async => doc.save());
  }

  // ---------- ENCABEZADO ----------
  static pw.Widget _header(ReportMeta meta) => pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Container(
            padding: const pw.EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: pw.BoxDecoration(
              color: _verde,
              borderRadius: pw.BorderRadius.circular(8),
            ),
            child: pw.Row(
              crossAxisAlignment: pw.CrossAxisAlignment.center,
              children: [
                pw.CustomPaint(size: const PdfPoint(26, 26), painter: _hoja),
                pw.SizedBox(width: 10),
                pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text('ReJuega',
                        style: pw.TextStyle(
                            color: PdfColors.white,
                            fontSize: 15,
                            fontWeight: pw.FontWeight.bold)),
                    pw.Text(meta.titulo,
                        style: const pw.TextStyle(color: PdfColors.white, fontSize: 10)),
                  ],
                ),
                pw.Spacer(),
                pw.Text(meta.periodo,
                    style: const pw.TextStyle(color: PdfColors.white, fontSize: 9)),
              ],
            ),
          ),
          pw.SizedBox(height: 6),
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Text('Generado por: ${meta.generadoPor}',
                  style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey700)),
              pw.Text('Filtros: ${meta.filtros}',
                  style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey700)),
            ],
          ),
          pw.Divider(),
          pw.SizedBox(height: 8),
        ],
      );

  // (fix) Hoja dibujada con el metodo curveTo de PdfGraphics.
  static void _hoja(PdfGraphics canvas, PdfPoint size) {
    final w = size.x;
    final h = size.y;
    canvas
      ..moveTo(w * 0.5, 0)
      ..curveTo(w * 0.05, h * 0.38, w * 0.12, h * 0.92, w * 0.5, h)
      ..curveTo(w * 0.88, h * 0.92, w * 0.95, h * 0.38, w * 0.5, 0)
      ..closePath()
      ..setFillColor(PdfColors.white)
      ..fillPath();
    canvas
      ..moveTo(w * 0.5, h * 0.18)
      ..lineTo(w * 0.5, h * 0.82)
      ..setStrokeColor(_verde)
      ..setLineWidth(1.2)
      ..strokePath();
  }

  static pw.Widget _section(String t) => pw.Padding(
        padding: const pw.EdgeInsets.only(bottom: 6),
        child: pw.Text(t,
            style: pw.TextStyle(
                fontSize: 11, fontWeight: pw.FontWeight.bold, color: _verde)),
      );

  // ---------- KPIs ----------
  static pw.Widget _kpis(List<KpiPdf> kpis) => pw.Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final k in kpis)
            pw.Container(
              width: 122,
              padding: const pw.EdgeInsets.all(8),
              decoration: pw.BoxDecoration(
                color: _verdeClaro,
                borderRadius: pw.BorderRadius.circular(6),
              ),
              child: pw.Column(
                children: [
                  pw.Text(k.valor,
                      style: pw.TextStyle(
                          fontSize: 14,
                          fontWeight: pw.FontWeight.bold,
                          color: _verde)),
                  pw.Text(k.etiqueta,
                      style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey800),
                      textAlign: pw.TextAlign.center),
                ],
              ),
            ),
        ],
      );

  // (fix) Barras con Stack de ancho fijo (240 pts) en lugar de FractionallySizedBox.
  static pw.Widget _barras(List<BarraPdf> barras) {
    final max = barras.fold<double>(0, (a, b) => b.valor > a ? b.valor : a);
    const double track = 240;
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        for (final b in barras)
          pw.Padding(
            padding: const pw.EdgeInsets.only(bottom: 5),
            child: pw.Row(
              crossAxisAlignment: pw.CrossAxisAlignment.center,
              children: [
                pw.SizedBox(
                  width: 110,
                  child: pw.Text(b.etiqueta,
                      style: const pw.TextStyle(fontSize: 8), maxLines: 1),
                ),
                pw.SizedBox(
                  width: track,
                  height: 10,
                  child: pw.Stack(
                    alignment: pw.Alignment.centerLeft,
                    children: [
                      pw.Container(
                        width: track,
                        height: 10,
                        decoration: pw.BoxDecoration(
                          color: PdfColors.grey300,
                          borderRadius: pw.BorderRadius.circular(3),
                        ),
                      ),
                      pw.Container(
                        width: max == 0
                            ? 0
                            : (track * (b.valor / max)).clamp(4.0, track),
                        height: 10,
                        decoration: pw.BoxDecoration(
                          color: _verde,
                          borderRadius: pw.BorderRadius.circular(3),
                        ),
                      ),
                    ],
                  ),
                ),
                pw.SizedBox(width: 6),
                pw.Text('${b.valor.toStringAsFixed(1)}${b.suffix}',
                    style: const pw.TextStyle(fontSize: 8)),
              ],
            ),
          ),
      ],
    );
  }

  // ---------- TABLA ZEBRA ----------
  static pw.Widget _tabla(List<String> headers, List<List<String>> rows) =>
      pw.Table(
        border: pw.TableBorder.all(color: PdfColors.grey300, width: 0.5),
        children: [
          pw.TableRow(
            decoration: const pw.BoxDecoration(color: _verde),
            children: [
              for (final h in headers)
                pw.Padding(
                  padding: const pw.EdgeInsets.all(4),
                  child: pw.Text(h,
                      style: pw.TextStyle(
                          color: PdfColors.white,
                          fontSize: 8,
                          fontWeight: pw.FontWeight.bold)),
                ),
            ],
          ),
          for (var i = 0; i < rows.length; i++)
            pw.TableRow(
              decoration: pw.BoxDecoration(
                  color: i.isOdd ? _verdeClaro : PdfColors.white),
              children: [
                for (final c in rows[i])
                  pw.Padding(
                    padding: const pw.EdgeInsets.all(4),
                    child: pw.Text(c, style: const pw.TextStyle(fontSize: 8)),
                  ),
              ],
            ),
        ],
      );

  // ---------- PIE DE PÁGINA ----------
  static pw.Widget _footer(pw.Context ctx) => pw.Padding(
        padding: const pw.EdgeInsets.only(top: 8),
        child: pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
          children: [
            pw.Text('Documento interno - ReJuega',
                style: const pw.TextStyle(fontSize: 7, color: PdfColors.grey600)),
            pw.Text('Pagina ${ctx.pageNumber} de ${ctx.pagesCount}',
                style: const pw.TextStyle(fontSize: 7, color: PdfColors.grey600)),
          ],
        ),
      );
}

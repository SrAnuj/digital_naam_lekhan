import 'dart:ui' as ui;

import 'package:flutter/services.dart';
import 'package:flutter/painting.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

class _RenderedText {
  final Uint8List bytes;
  final double width;
  final double height;

  const _RenderedText({
    required this.bytes,
    required this.width,
    required this.height,
  });

  pw.Widget toPdfWidget() {
    return pw.SizedBox(
      width: width,
      height: height,
      child: pw.Image(
        pw.MemoryImage(bytes),
        width: width,
        height: height,
        fit: pw.BoxFit.fill,
      ),
    );
  }
}

class DigitalPustikaPdfService {
  static const String _fontPath = 'assets/fonts/NotoSansDevanagari-Regular.ttf';

  static const String _fontFamily = 'NotoSansDevanagari';

  static bool _fontLoaded = false;

  // App theme colours
  static const PdfColor _cream = PdfColor(1.0, 0.957, 0.863);
  static const PdfColor _creamLight = PdfColor(1.0, 0.976, 0.925);
  static const PdfColor _gold = PdfColor(0.788, 0.588, 0.169);
  static const PdfColor _maroon = PdfColor(0.482, 0.067, 0.075);
  static const PdfColor _muted = PdfColor(0.541, 0.427, 0.345);

  static const int _naamPerPage = 36;

  static const double _pageContentWidth = 480;

  // -------------------------------------------------
  // LOAD HINDI FONT
  // -------------------------------------------------

  static Future<void> _loadHindiFont() async {
    if (_fontLoaded) return;

    final fontData = await rootBundle.load(_fontPath);

    final loader = FontLoader(_fontFamily)..addFont(Future.value(fontData));

    await loader.load();

    _fontLoaded = true;
  }

  // -------------------------------------------------
  // RENDER TEXT USING FLUTTER TEXT ENGINE
  // Hindi: NotoSansDevanagari
  // English: Roboto fallback
  // All text: CENTER ALIGNED
  // -------------------------------------------------

  static Future<_RenderedText> _renderText({
    required String text,
    required double fontSize,
    required int color,
    double width = _pageContentWidth,
    TextAlign textAlign = TextAlign.center,
  }) async {
    final painter = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          fontFamily: _fontFamily,
          fontFamilyFallback: const [
            'Roboto',
          ],
          fontSize: fontSize,
          color: ui.Color(color),
        ),
      ),
      textDirection: ui.TextDirection.ltr,
      textAlign: textAlign,
    );

    painter.layout(
      minWidth: width,
      maxWidth: width,
    );

    const double verticalPadding = 6;
    const double pixelRatio = 3;

    final height = painter.height + verticalPadding * 2;

    final recorder = ui.PictureRecorder();
    final canvas = ui.Canvas(recorder);

    canvas.scale(pixelRatio);

    painter.paint(
      canvas,
      const ui.Offset(0, verticalPadding),
    );

    final picture = recorder.endRecording();

    final image = await picture.toImage(
      (width * pixelRatio).ceil(),
      (height * pixelRatio).ceil(),
    );

    final byteData = await image.toByteData(
      format: ui.ImageByteFormat.png,
    );

    image.dispose();
    picture.dispose();
    painter.dispose();

    if (byteData == null) {
      throw Exception('Unable to render PDF text.');
    }

    return _RenderedText(
      bytes: byteData.buffer.asUint8List(),
      width: width,
      height: height,
    );
  }

  // -------------------------------------------------
  // INDIAN NUMBER FORMAT
  // -------------------------------------------------

  static String _formatNumber(int number) {
    final value = number.toString();

    if (value.length <= 3) return value;

    final lastThree = value.substring(value.length - 3);
    final remaining = value.substring(0, value.length - 3);

    final buffer = StringBuffer();

    for (var i = 0; i < remaining.length; i++) {
      if (i > 0 && (remaining.length - i) % 2 == 0) {
        buffer.write(',');
      }

      buffer.write(remaining[i]);
    }

    return '${buffer.toString()},$lastThree';
  }

  // -------------------------------------------------
  // ORNATE FRAME
  // -------------------------------------------------

  static pw.Widget _ornateFrame({
    required pw.Widget child,
    PdfColor fill = _creamLight,
  }) {
    return pw.Container(
      width: double.infinity,
      height: double.infinity,
      padding: const pw.EdgeInsets.all(5),
      decoration: pw.BoxDecoration(
        color: _maroon,
        borderRadius: pw.BorderRadius.circular(10),
      ),
      child: pw.Container(
        width: double.infinity,
        height: double.infinity,
        padding: const pw.EdgeInsets.all(4),
        decoration: pw.BoxDecoration(
          color: _gold,
          borderRadius: pw.BorderRadius.circular(7),
        ),
        child: pw.Container(
          width: double.infinity,
          height: double.infinity,
          decoration: pw.BoxDecoration(
            color: fill,
            borderRadius: pw.BorderRadius.circular(5),
            border: pw.Border.all(
              color: _maroon,
              width: 1.2,
            ),
          ),
          child: child,
        ),
      ),
    );
  }

  // -------------------------------------------------
  // GENERATE PDF
  // -------------------------------------------------

  static Future<Uint8List> generatePdf({
    required String deityName,
    required String recipient,
    required int target,
    String userName = '',
  }) async {
    if (target <= 0) {
      throw ArgumentError(
        'Naam target must be greater than zero.',
      );
    }

    await _loadHindiFont();

    final pdf = pw.Document();

    final totalWritingPages = (target + _naamPerPage - 1) ~/ _naamPerPage;

    // -------------------------------------------------
    // PRE-RENDER TEXT
    // -------------------------------------------------

    final omSmall = await _renderText(
      text: 'ॐ',
      fontSize: 28,
      color: 0xFFC9962B,
    );

    final omLarge = await _renderText(
      text: 'ॐ',
      fontSize: 65,
      color: 0xFFC9962B,
    );

    final coverDeity = await _renderText(
      text: 'श्री $deityName',
      fontSize: 30,
      color: 0xFF7B1113,
    );

    final coverTitle = await _renderText(
      text: '$deityName नाम लेखन पुस्तिका',
      fontSize: 18,
      color: 0xFF7B1113,
    );

    final createdFor = await _renderText(
      text: 'Created for',
      fontSize: 11,
      color: 0xFF8A6D58,
    );

    final renderedUserName = userName.isNotEmpty
        ? await _renderText(
            text: userName,
            fontSize: 20,
            color: 0xFF7B1113,
          )
        : null;

    final sankalpText = await _renderText(
      text: 'Sankalp',
      fontSize: 11,
      color: 0xFF8A6D58,
    );

    final targetText = await _renderText(
      text: '${_formatNumber(target)} Naam',
      fontSize: 20,
      color: 0xFF7B1113,
    );

    final dedicationTitle = await _renderText(
      text: 'सप्रेम भेंट',
      fontSize: 28,
      color: 0xFF7B1113,
    );

    final dedicationRecipient = await _renderText(
      text: recipient,
      fontSize: 22,
      color: 0xFF3A1E12,
    );

    final dedicationFooter = await _renderText(
      text: 'प्रेम सहित — $userName',
      fontSize: 18,
      color: 0xFF7B1113,
    );

    final writingHeading = await _renderText(
      text: 'श्री $deityName',
      fontSize: 20,
      color: 0xFF7B1113,
    );

    final writingNaam = await _renderText(
      text: deityName,
      fontSize: 14,
      color: 0xFF3A1E12,
      width: 110,
    );

    final completionTitle = await _renderText(
      text: 'Completion Certificate',
      fontSize: 28,
      color: 0xFF7B1113,
    );

    final completionNaam = await _renderText(
      text: '${_formatNumber(target)} $deityName Naam',
      fontSize: 23,
      color: 0xFF3A1E12,
    );

    final completedBy = await _renderText(
      text: 'Completed by $userName',
      fontSize: 17,
      color: 0xFF8A6D58,
    );

    final congratulations = await _renderText(
      text: 'शुभकामनाएँ',
      fontSize: 25,
      color: 0xFF7B1113,
    );

    // -------------------------------------------------
    // 1. FRONT COVER
    // -------------------------------------------------

    pdf.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(28),
        build: (context) {
          return _ornateFrame(
            child: pw.Container(
              width: double.infinity,
              height: double.infinity,
              padding: const pw.EdgeInsets.symmetric(
                horizontal: 15,
                vertical: 35,
              ),
              alignment: pw.Alignment.center,
              decoration: const pw.BoxDecoration(
                color: _cream,
              ),
              child: pw.Column(
                mainAxisAlignment: pw.MainAxisAlignment.center,
                crossAxisAlignment: pw.CrossAxisAlignment.center,
                children: [
                  omSmall.toPdfWidget(),
                  pw.SizedBox(height: 18),
                  coverDeity.toPdfWidget(),
                  pw.SizedBox(height: 8),
                  coverTitle.toPdfWidget(),
                  pw.SizedBox(height: 28),
                  pw.Container(
                    width: 90,
                    height: 2,
                    color: _gold,
                  ),
                  pw.SizedBox(height: 28),
                  omLarge.toPdfWidget(),
                  pw.SizedBox(height: 35),
                  createdFor.toPdfWidget(),
                  pw.SizedBox(height: 7),
                  if (renderedUserName != null) ...[
                    renderedUserName.toPdfWidget(),
                    pw.SizedBox(height: 20),
                  ],
                  sankalpText.toPdfWidget(),
                  pw.SizedBox(height: 7),
                  targetText.toPdfWidget(),
                  pw.SizedBox(height: 30),
                  omSmall.toPdfWidget(),
                ],
              ),
            ),
          );
        },
      ),
    );

    // -------------------------------------------------
    // 2. DEDICATION PAGE
    // -------------------------------------------------

    pdf.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(28),
        build: (context) {
          return _ornateFrame(
            child: pw.Container(
              width: double.infinity,
              height: double.infinity,
              padding: const pw.EdgeInsets.all(25),
              alignment: pw.Alignment.center,
              child: pw.Center(
                child: pw.Column(
                  mainAxisAlignment: pw.MainAxisAlignment.center,
                  crossAxisAlignment: pw.CrossAxisAlignment.center,
                  children: [
                    dedicationTitle.toPdfWidget(),
                    pw.SizedBox(height: 25),
                    dedicationRecipient.toPdfWidget(),
                    pw.SizedBox(height: 30),
                    omLarge.toPdfWidget(),
                    pw.SizedBox(height: 30),
                    dedicationFooter.toPdfWidget(),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );

    // -------------------------------------------------
    // 3. WRITING PAGES
    // 36 NAAM PER PAGE
    // -------------------------------------------------

    for (var page = 0; page < totalWritingPages; page++) {
      final startIndex = page * _naamPerPage;

      final remaining = target - startIndex;

      final naamOnPage = remaining.clamp(
        0,
        _naamPerPage,
      );

      pdf.addPage(
        pw.Page(
          pageFormat: PdfPageFormat.a4,
          margin: const pw.EdgeInsets.all(28),
          build: (context) {
            return _ornateFrame(
              child: pw.Padding(
                padding: const pw.EdgeInsets.fromLTRB(
                  12,
                  12,
                  12,
                  8,
                ),
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.center,
                  children: [
                    writingHeading.toPdfWidget(),
                    pw.SizedBox(height: 10),
                    pw.Expanded(
                      child: pw.Table(
                        columnWidths: {
                          0: const pw.FlexColumnWidth(),
                          1: const pw.FlexColumnWidth(),
                          2: const pw.FlexColumnWidth(),
                          3: const pw.FlexColumnWidth(),
                        },
                        children: List.generate(
                          9,
                          (row) {
                            return pw.TableRow(
                              verticalAlignment:
                                  pw.TableCellVerticalAlignment.middle,
                              children: List.generate(
                                4,
                                (column) {
                                  final index = row * 4 + column;

                                  final showNaam = index < naamOnPage;

                                  return pw.Container(
                                    height: 68,
                                    alignment: pw.Alignment.center,
                                    child: showNaam
                                        ? writingNaam.toPdfWidget()
                                        : pw.SizedBox(),
                                  );
                                },
                              ),
                            );
                          },
                        ),
                      ),
                    ),
                    pw.SizedBox(height: 8),
                    pw.Text(
                      'Page ${page + 1} / $totalWritingPages',
                      style: const pw.TextStyle(
                        fontSize: 10,
                        color: _muted,
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      );
    }

    // -------------------------------------------------
    // 4. COMPLETION CERTIFICATE
    // -------------------------------------------------

    pdf.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(28),
        build: (context) {
          return _ornateFrame(
            child: pw.Container(
              width: double.infinity,
              height: double.infinity,
              padding: const pw.EdgeInsets.all(25),
              alignment: pw.Alignment.center,
              child: pw.Center(
                child: pw.Column(
                  mainAxisAlignment: pw.MainAxisAlignment.center,
                  crossAxisAlignment: pw.CrossAxisAlignment.center,
                  children: [
                    omLarge.toPdfWidget(),
                    pw.SizedBox(height: 25),
                    completionTitle.toPdfWidget(),
                    pw.SizedBox(height: 30),
                    pw.Container(
                      width: 100,
                      height: 2,
                      color: _gold,
                    ),
                    pw.SizedBox(height: 30),
                    completionNaam.toPdfWidget(),
                    pw.SizedBox(height: 15),
                    completedBy.toPdfWidget(),
                    pw.SizedBox(height: 35),
                    congratulations.toPdfWidget(),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );

    return pdf.save();
  }

  // -------------------------------------------------
  // PDF PREVIEW
  // -------------------------------------------------

  static Future<void> previewPdf({
    required String deityName,
    required String recipient,
    required int target,
    String userName = '',
  }) async {
    await Printing.layoutPdf(
      onLayout: (format) => generatePdf(
        deityName: deityName,
        recipient: recipient,
        target: target,
        userName: userName,
      ),
    );
  }
}

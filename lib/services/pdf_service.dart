import 'dart:io';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:path_provider/path_provider.dart';
import 'package:intl/intl.dart';
import 'package:printing/printing.dart';
import '../models/audit.dart';
import '../models/checklist.dart';
import '../models/user.dart';

/// Service for generating PDF reports
class PdfService {
  /// Generate PDF report for an audit
  Future<File> generateReport({
    required Audit audit,
    required User user,
    required Checklist checklist,
  }) async {
    // Load fonts for Turkish character support
    final font = await PdfGoogleFonts.robotoRegular();
    final boldFont = await PdfGoogleFonts.robotoBold();

    final pdf = pw.Document(
      theme: pw.ThemeData.withFont(base: font, bold: boldFont),
    );
    final dateFormat = DateFormat('dd.MM.yyyy HH:mm');

    // Count results
    int uygunCount = 0;
    int uygunDegilCount = 0;
    int ilgiliDegilCount = 0;

    for (final answer in audit.answers) {
      switch (answer.result) {
        case 'UYGUN':
          uygunCount++;
          break;
        case 'U.DEGIL':
          uygunDegilCount++;
          break;
        case 'ILGILI_DEGIL':
          ilgiliDegilCount++;
          break;
      }
    }

    // Build non-compliant section with photos (async)
    List<pw.Widget> nonCompliantWidgets = [];
    if (uygunDegilCount > 0) {
      nonCompliantWidgets = await _buildNonCompliantSection(checklist, audit);
    }

    // Build photo gallery section for all answers with photos
    List<pw.Widget> photoGalleryWidgets = await _buildPhotoGallerySection(
      checklist,
      audit,
    );

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(32),
        header: (context) => _buildHeader(checklist.title),
        footer: (context) => _buildFooter(context),
        build: (context) => [
          // Audit info
          _buildInfoSection(user, audit, dateFormat),
          pw.SizedBox(height: 20),

          // Summary
          _buildSummarySection(
            uygunCount,
            uygunDegilCount,
            ilgiliDegilCount,
            checklist.questions.length,
          ),
          pw.SizedBox(height: 20),

          // Questions and answers
          _buildQuestionsSection(checklist, audit),
          pw.SizedBox(height: 20),

          // Non-compliant items detail with photos
          ...nonCompliantWidgets,

          // Photo gallery section
          ...photoGalleryWidgets,

          // Signature section
          pw.SizedBox(height: 40),
          _buildSignatureSection(user),
        ],
      ),
    );

    // Save PDF
    final dir = await getApplicationDocumentsDirectory();
    final fileName =
        'denetim_raporu_${DateFormat('yyyyMMdd_HHmmss').format(audit.auditDate)}.pdf';
    final file = File('${dir.path}/$fileName');
    await file.writeAsBytes(await pdf.save());

    return file;
  }

  pw.Widget _buildHeader(String title) {
    return pw.Container(
      padding: const pw.EdgeInsets.only(bottom: 10),
      decoration: const pw.BoxDecoration(
        border: pw.Border(
          bottom: pw.BorderSide(width: 2, color: PdfColors.blue),
        ),
      ),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Text(
            title,
            style: pw.TextStyle(
              fontSize: 18,
              fontWeight: pw.FontWeight.bold,
              color: PdfColors.blue800,
            ),
          ),
          pw.Text(
            'DENETİM RAPORU',
            style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold),
          ),
        ],
      ),
    );
  }

  pw.Widget _buildFooter(pw.Context context) {
    return pw.Container(
      alignment: pw.Alignment.centerRight,
      margin: const pw.EdgeInsets.only(top: 10),
      child: pw.Text(
        'Sayfa ${context.pageNumber} / ${context.pagesCount}',
        style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey),
      ),
    );
  }

  pw.Widget _buildInfoSection(User user, Audit audit, DateFormat dateFormat) {
    return pw.Container(
      padding: const pw.EdgeInsets.all(10),
      decoration: pw.BoxDecoration(
        color: PdfColors.grey100,
        borderRadius: pw.BorderRadius.circular(5),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Row(
            children: [
              pw.Expanded(
                child: pw.Text(
                  'Denetçi: ${user.name}',
                  style: const pw.TextStyle(fontSize: 11),
                ),
              ),
              pw.Expanded(
                child: pw.Text(
                  'Sicil No: ${user.sicilNo}',
                  style: const pw.TextStyle(fontSize: 11),
                ),
              ),
            ],
          ),
          pw.SizedBox(height: 5),
          pw.Row(
            children: [
              pw.Expanded(
                child: pw.Text(
                  'İş Merkezi: ${audit.isMerkezi}',
                  style: const pw.TextStyle(fontSize: 11),
                ),
              ),
              pw.Expanded(
                child: pw.Text(
                  'Tarih: ${dateFormat.format(audit.auditDate)}',
                  style: const pw.TextStyle(fontSize: 11),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  pw.Widget _buildSummarySection(
    int uygun,
    int uygunDegil,
    int ilgiliDegil,
    int total,
  ) {
    return pw.Container(
      padding: const pw.EdgeInsets.all(10),
      decoration: pw.BoxDecoration(
        border: pw.Border.all(color: PdfColors.grey400),
        borderRadius: pw.BorderRadius.circular(5),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(
            'ÖZET',
            style: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold),
          ),
          pw.SizedBox(height: 10),
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceAround,
            children: [
              _buildSummaryItem('UYGUN', uygun, PdfColors.green),
              _buildSummaryItem('UYGUN DEĞİL', uygunDegil, PdfColors.red),
              _buildSummaryItem('İLGİLİ DEĞİL', ilgiliDegil, PdfColors.grey),
              _buildSummaryItem('TOPLAM', total, PdfColors.blue),
            ],
          ),
        ],
      ),
    );
  }

  pw.Widget _buildSummaryItem(String label, int count, PdfColor color) {
    return pw.Column(
      children: [
        pw.Container(
          padding: const pw.EdgeInsets.all(8),
          decoration: pw.BoxDecoration(
            color: color,
            borderRadius: pw.BorderRadius.circular(5),
          ),
          child: pw.Text(
            count.toString(),
            style: pw.TextStyle(
              fontSize: 18,
              fontWeight: pw.FontWeight.bold,
              color: PdfColors.white,
            ),
          ),
        ),
        pw.SizedBox(height: 5),
        pw.Text(label, style: const pw.TextStyle(fontSize: 9)),
      ],
    );
  }

  pw.Widget _buildQuestionsSection(Checklist checklist, Audit audit) {
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Text(
          'DEĞERLENDİRME DETAYI',
          style: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold),
        ),
        pw.SizedBox(height: 10),
        pw.Table(
          border: pw.TableBorder.all(color: PdfColors.grey400),
          columnWidths: {
            0: const pw.FixedColumnWidth(30),
            1: const pw.FlexColumnWidth(4),
            2: const pw.FixedColumnWidth(70),
          },
          children: [
            // Header
            pw.TableRow(
              decoration: const pw.BoxDecoration(color: PdfColors.blue100),
              children: [
                pw.Padding(
                  padding: const pw.EdgeInsets.all(5),
                  child: pw.Text(
                    'No',
                    style: pw.TextStyle(
                      fontWeight: pw.FontWeight.bold,
                      fontSize: 9,
                    ),
                  ),
                ),
                pw.Padding(
                  padding: const pw.EdgeInsets.all(5),
                  child: pw.Text(
                    'Soru',
                    style: pw.TextStyle(
                      fontWeight: pw.FontWeight.bold,
                      fontSize: 9,
                    ),
                  ),
                ),
                pw.Padding(
                  padding: const pw.EdgeInsets.all(5),
                  child: pw.Text(
                    'Sonuç',
                    style: pw.TextStyle(
                      fontWeight: pw.FontWeight.bold,
                      fontSize: 9,
                    ),
                  ),
                ),
              ],
            ),
            // Data rows
            ...checklist.questions.map((q) {
              final answer = audit.answers.firstWhere(
                (a) => a.questionNo == q.orderNo,
                orElse: () => Answer(
                  auditId: audit.id!,
                  questionNo: q.orderNo,
                  result: '-',
                ),
              );
              return pw.TableRow(
                children: [
                  pw.Padding(
                    padding: const pw.EdgeInsets.all(5),
                    child: pw.Text(
                      q.orderNo.toString(),
                      style: const pw.TextStyle(fontSize: 8),
                    ),
                  ),
                  pw.Padding(
                    padding: const pw.EdgeInsets.all(5),
                    child: pw.Text(
                      q.text,
                      style: const pw.TextStyle(fontSize: 8),
                    ),
                  ),
                  pw.Padding(
                    padding: const pw.EdgeInsets.all(5),
                    child: pw.Text(
                      _formatResult(answer.result),
                      style: pw.TextStyle(
                        fontSize: 8,
                        color: _getResultColor(answer.result),
                        fontWeight: pw.FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              );
            }),
          ],
        ),
      ],
    );
  }

  Future<List<pw.Widget>> _buildNonCompliantSection(
    Checklist checklist,
    Audit audit,
  ) async {
    final nonCompliantAnswers = audit.answers
        .where((a) => a.result == 'U.DEGIL')
        .toList();

    List<pw.Widget> widgets = [
      pw.Text(
        'UYGUN OLMAYAN MADDELER - AKSİYON PLANI',
        style: pw.TextStyle(
          fontSize: 12,
          fontWeight: pw.FontWeight.bold,
          color: PdfColors.red,
        ),
      ),
      pw.SizedBox(height: 10),
    ];

    for (final answer in nonCompliantAnswers) {
      final question = checklist.questions.firstWhere(
        (q) => q.orderNo == answer.questionNo,
      );

      // Load photo if exists
      pw.Widget? photoWidget;
      if (answer.photoPath != null && answer.photoPath!.isNotEmpty) {
        try {
          final file = File(answer.photoPath!);
          if (await file.exists()) {
            final bytes = await file.readAsBytes();
            final image = pw.MemoryImage(bytes);
            photoWidget = pw.Container(
              margin: const pw.EdgeInsets.only(top: 8),
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text(
                    'Fotoğraf:',
                    style: pw.TextStyle(
                      fontSize: 9,
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),
                  pw.SizedBox(height: 4),
                  pw.Image(image, height: 150, fit: pw.BoxFit.contain),
                ],
              ),
            );
          }
        } catch (e) {
          // Ignore photo loading errors
        }
      }

      widgets.add(
        pw.Container(
          margin: const pw.EdgeInsets.only(bottom: 10),
          padding: const pw.EdgeInsets.all(8),
          decoration: pw.BoxDecoration(
            border: pw.Border.all(color: PdfColors.red200),
            borderRadius: pw.BorderRadius.circular(5),
          ),
          child: pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Text(
                '${answer.questionNo}. ${question.text}',
                style: pw.TextStyle(
                  fontSize: 9,
                  fontWeight: pw.FontWeight.bold,
                ),
              ),
              pw.SizedBox(height: 5),
              if (answer.explanation != null && answer.explanation!.isNotEmpty)
                pw.Text(
                  'Açıklama: ${answer.explanation}',
                  style: const pw.TextStyle(fontSize: 9),
                ),
              if (answer.action != null && answer.action!.isNotEmpty)
                pw.Text(
                  'Aksiyon: ${answer.action}',
                  style: const pw.TextStyle(fontSize: 9),
                ),
              if (answer.responsible != null && answer.responsible!.isNotEmpty)
                pw.Text(
                  'Sorumlu: ${answer.responsible}',
                  style: const pw.TextStyle(fontSize: 9),
                ),
              if (answer.deadline != null)
                pw.Text(
                  'Termin: ${DateFormat('dd.MM.yyyy').format(answer.deadline!)}',
                  style: const pw.TextStyle(fontSize: 9),
                ),
              if (photoWidget != null) photoWidget,
            ],
          ),
        ),
      );
    }

    return widgets;
  }

  /// Build photo gallery section for all answers with photos
  Future<List<pw.Widget>> _buildPhotoGallerySection(
    Checklist checklist,
    Audit audit,
  ) async {
    // Get all answers with photos (excluding non-compliant which already shows photos)
    final answersWithPhotos = audit.answers
        .where(
          (a) =>
              a.photoPath != null &&
              a.photoPath!.isNotEmpty &&
              a.result != 'U.DEGIL',
        ) // Non-compliant already shows photos
        .toList();

    if (answersWithPhotos.isEmpty) {
      return [];
    }

    List<pw.Widget> widgets = [
      pw.SizedBox(height: 20),
      pw.Text(
        'FOTOĞRAF GALERİSİ',
        style: pw.TextStyle(
          fontSize: 12,
          fontWeight: pw.FontWeight.bold,
          color: PdfColors.blue800,
        ),
      ),
      pw.SizedBox(height: 10),
    ];

    for (final answer in answersWithPhotos) {
      final question = checklist.questions.firstWhere(
        (q) => q.orderNo == answer.questionNo,
        orElse: () => Question(
          orderNo: answer.questionNo,
          text: 'Soru #${answer.questionNo}',
          category: '',
        ),
      );

      try {
        final file = File(answer.photoPath!);
        if (await file.exists()) {
          final bytes = await file.readAsBytes();
          final image = pw.MemoryImage(bytes);

          widgets.add(
            pw.Container(
              margin: const pw.EdgeInsets.only(bottom: 15),
              padding: const pw.EdgeInsets.all(8),
              decoration: pw.BoxDecoration(
                border: pw.Border.all(color: PdfColors.grey300),
                borderRadius: pw.BorderRadius.circular(5),
              ),
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Row(
                    children: [
                      pw.Container(
                        padding: const pw.EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        decoration: pw.BoxDecoration(
                          color: _getResultColor(answer.result),
                          borderRadius: pw.BorderRadius.circular(3),
                        ),
                        child: pw.Text(
                          _formatResult(answer.result),
                          style: const pw.TextStyle(
                            fontSize: 8,
                            color: PdfColors.white,
                          ),
                        ),
                      ),
                      pw.SizedBox(width: 8),
                      pw.Expanded(
                        child: pw.Text(
                          '${answer.questionNo}. ${question.text}',
                          style: pw.TextStyle(
                            fontSize: 9,
                            fontWeight: pw.FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                  pw.SizedBox(height: 8),
                  pw.Center(
                    child: pw.Image(image, height: 180, fit: pw.BoxFit.contain),
                  ),
                ],
              ),
            ),
          );
        }
      } catch (e) {
        // Ignore photo loading errors
      }
    }

    return widgets;
  }

  pw.Widget _buildSignatureSection(User user) {
    return pw.Row(
      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
      children: [
        pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Text(
              'Denetçi',
              style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 10),
            ),
            pw.SizedBox(height: 30),
            pw.Container(
              width: 150,
              decoration: const pw.BoxDecoration(
                border: pw.Border(top: pw.BorderSide(width: 1)),
              ),
              child: pw.Padding(
                padding: const pw.EdgeInsets.only(top: 5),
                child: pw.Text(
                  user.name,
                  style: const pw.TextStyle(fontSize: 10),
                ),
              ),
            ),
          ],
        ),
        pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Text(
              'Denetlenen Bölüm Sorumlusu',
              style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 10),
            ),
            pw.SizedBox(height: 30),
            pw.Container(
              width: 150,
              decoration: const pw.BoxDecoration(
                border: pw.Border(top: pw.BorderSide(width: 1)),
              ),
              child: pw.Padding(
                padding: const pw.EdgeInsets.only(top: 5),
                child: pw.Text(
                  'Ad Soyad / İmza',
                  style: const pw.TextStyle(fontSize: 10),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  String _formatResult(String result) {
    switch (result) {
      case 'UYGUN':
        return 'UYGUN';
      case 'U.DEGIL':
        return 'UYGUN DEĞİL';
      case 'ILGILI_DEGIL':
        return 'İLGİLİ DEĞİL';
      default:
        return '-';
    }
  }

  PdfColor _getResultColor(String result) {
    switch (result) {
      case 'UYGUN':
        return PdfColors.green;
      case 'U.DEGIL':
        return PdfColors.red;
      case 'ILGILI_DEGIL':
        return PdfColors.grey;
      default:
        return PdfColors.black;
    }
  }
}

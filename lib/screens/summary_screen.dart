import 'package:flutter/material.dart';
import 'package:printing/printing.dart';
import 'package:share_plus/share_plus.dart';
import '../models/audit.dart';
import '../models/checklist.dart';
import '../models/user.dart';
import '../services/pdf_service.dart';
import 'home_screen.dart';

/// Summary screen showing audit results and PDF/email options
class SummaryScreen extends StatefulWidget {
  final Audit audit;
  final Checklist checklist;
  final User user;

  const SummaryScreen({
    super.key,
    required this.audit,
    required this.checklist,
    required this.user,
  });

  @override
  State<SummaryScreen> createState() => _SummaryScreenState();
}

class _SummaryScreenState extends State<SummaryScreen> {
  final _pdfService = PdfService();
  bool _isGeneratingPdf = false;

  int get _uygunCount =>
      widget.audit.answers.where((a) => a.result == 'UYGUN').length;
  int get _uygunDegilCount =>
      widget.audit.answers.where((a) => a.result == 'U.DEGIL').length;
  int get _ilgiliDegilCount =>
      widget.audit.answers.where((a) => a.result == 'ILGILI_DEGIL').length;

  Future<void> _generateAndSharePdf() async {
    setState(() => _isGeneratingPdf = true);

    try {
      final pdfFile = await _pdfService.generateReport(
        audit: widget.audit,
        user: widget.user,
        checklist: widget.checklist,
      );

      if (mounted) {
        // Share via email
        await Share.shareXFiles(
          [XFile(pdfFile.path)],
          subject: 'Dijital Denetim Raporu - ${widget.audit.isMerkezi}',
          text: 'Ekte denetim raporu bulunmaktadır.',
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('PDF oluşturma hatası: $e')));
      }
    } finally {
      if (mounted) {
        setState(() => _isGeneratingPdf = false);
      }
    }
  }

  Future<void> _previewPdf() async {
    setState(() => _isGeneratingPdf = true);

    try {
      final pdfFile = await _pdfService.generateReport(
        audit: widget.audit,
        user: widget.user,
        checklist: widget.checklist,
      );

      if (mounted) {
        await Printing.layoutPdf(
          onLayout: (format) => pdfFile.readAsBytes(),
          name: 'denetim_raporu.pdf',
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('PDF önizleme hatası: $e')));
      }
    } finally {
      if (mounted) {
        setState(() => _isGeneratingPdf = false);
      }
    }
  }

  void _goHome() {
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (context) => HomeScreen(user: widget.user)),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Denetim Özeti'),
        backgroundColor: Colors.green.shade700,
        foregroundColor: Colors.white,
        automaticallyImplyLeading: false,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Success header
            _buildSuccessHeader(),
            const SizedBox(height: 24),

            // Audit info
            _buildAuditInfo(),
            const SizedBox(height: 24),

            // Summary stats
            _buildSummaryStats(),
            const SizedBox(height: 24),

            // Non-compliant items
            if (_uygunDegilCount > 0) ...[
              _buildNonCompliantList(),
              const SizedBox(height: 24),
            ],

            // Action buttons
            _buildActionButtons(),
          ],
        ),
      ),
    );
  }

  Widget _buildSuccessHeader() {
    return Card(
      color: Colors.green.shade50,
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.green.shade700,
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.check, color: Colors.white, size: 32),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Denetim Tamamlandı!',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: Colors.green.shade800,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Tüm sorular değerlendirildi.',
                    style: TextStyle(color: Colors.green.shade600),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAuditInfo() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            _InfoRow(
              icon: Icons.location_on,
              label: 'İş Merkezi',
              value: widget.audit.isMerkezi,
            ),
            const Divider(),
            _InfoRow(
              icon: Icons.person,
              label: 'Denetçi',
              value: widget.user.name,
            ),
            const Divider(),
            _InfoRow(
              icon: Icons.calendar_today,
              label: 'Tarih',
              value:
                  '${widget.audit.auditDate.day}.${widget.audit.auditDate.month}.${widget.audit.auditDate.year}',
            ),
            const Divider(),
            _InfoRow(
              icon: Icons.checklist,
              label: 'Checklist',
              value: widget.checklist.title,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSummaryStats() {
    return Row(
      children: [
        Expanded(
          child: _StatCard(
            label: 'UYGUN',
            count: _uygunCount,
            color: Colors.green,
            icon: Icons.check_circle,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _StatCard(
            label: 'UYGUN DEĞİL',
            count: _uygunDegilCount,
            color: Colors.red,
            icon: Icons.cancel,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _StatCard(
            label: 'İLGİLİ DEĞİL',
            count: _ilgiliDegilCount,
            color: Colors.grey,
            icon: Icons.remove_circle,
          ),
        ),
      ],
    );
  }

  Widget _buildNonCompliantList() {
    final nonCompliant = widget.audit.answers
        .where((a) => a.result == 'U.DEGIL')
        .toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Uygun Olmayan Maddeler',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: Colors.red.shade800,
          ),
        ),
        const SizedBox(height: 12),
        ...nonCompliant.map((answer) {
          final question = widget.checklist.questions.firstWhere(
            (q) => q.orderNo == answer.questionNo,
          );
          return Card(
            color: Colors.red.shade50,
            margin: const EdgeInsets.only(bottom: 8),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${answer.questionNo}. ${question.text}',
                    style: const TextStyle(fontWeight: FontWeight.w500),
                  ),
                  if (answer.explanation?.isNotEmpty == true) ...[
                    const SizedBox(height: 8),
                    Text(
                      'Açıklama: ${answer.explanation}',
                      style: TextStyle(color: Colors.grey.shade700),
                    ),
                  ],
                  if (answer.action?.isNotEmpty == true) ...[
                    const SizedBox(height: 4),
                    Text(
                      'Aksiyon: ${answer.action}',
                      style: TextStyle(color: Colors.grey.shade700),
                    ),
                  ],
                  if (answer.responsible?.isNotEmpty == true) ...[
                    const SizedBox(height: 4),
                    Text(
                      'Sorumlu: ${answer.responsible}',
                      style: TextStyle(color: Colors.grey.shade700),
                    ),
                  ],
                ],
              ),
            ),
          );
        }),
      ],
    );
  }

  Widget _buildActionButtons() {
    return Column(
      children: [
        SizedBox(
          width: double.infinity,
          child: ElevatedButton.icon(
            onPressed: _isGeneratingPdf ? null : _previewPdf,
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.blue.shade700,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 16),
            ),
            icon: _isGeneratingPdf
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      color: Colors.white,
                      strokeWidth: 2,
                    ),
                  )
                : const Icon(Icons.picture_as_pdf),
            label: const Text('PDF Önizle / Yazdır'),
          ),
        ),
        const SizedBox(height: 12),
        SizedBox(
          width: double.infinity,
          child: ElevatedButton.icon(
            onPressed: _isGeneratingPdf ? null : _generateAndSharePdf,
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.green.shade700,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 16),
            ),
            icon: const Icon(Icons.email),
            label: const Text('E-posta ile Gönder'),
          ),
        ),
        const SizedBox(height: 12),
        SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            onPressed: _goHome,
            style: OutlinedButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 16),
            ),
            icon: const Icon(Icons.home),
            label: const Text('Ana Sayfaya Dön'),
          ),
        ),
      ],
    );
  }
}

class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Icon(icon, size: 20, color: Colors.grey.shade600),
          const SizedBox(width: 12),
          Text(label, style: TextStyle(color: Colors.grey.shade600)),
          const Spacer(),
          Text(value, style: const TextStyle(fontWeight: FontWeight.w500)),
        ],
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final String label;
  final int count;
  final Color color;
  final IconData icon;

  const _StatCard({
    required this.label,
    required this.count,
    required this.color,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Icon(icon, color: color, size: 32),
            const SizedBox(height: 8),
            Text(
              count.toString(),
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              label,
              style: TextStyle(fontSize: 10, color: Colors.grey.shade600),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

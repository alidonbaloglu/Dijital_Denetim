import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import '../models/audit.dart';
import '../models/checklist.dart';
import '../models/user.dart';
import '../services/database_service.dart';
import 'summary_screen.dart';

/// Audit screen - step by step question answering
class AuditScreen extends StatefulWidget {
  final Audit audit;
  final Checklist checklist;
  final User user;

  const AuditScreen({
    super.key,
    required this.audit,
    required this.checklist,
    required this.user,
  });

  @override
  State<AuditScreen> createState() => _AuditScreenState();
}

class _AuditScreenState extends State<AuditScreen> {
  final _dbService = DatabaseService();
  final _imagePicker = ImagePicker();

  int _currentIndex = 0;
  Map<int, Answer> _answers = {};
  bool _isSaving = false;

  // Form controllers for current question
  final _explanationController = TextEditingController();
  final _actionController = TextEditingController();
  final _responsibleController = TextEditingController();
  DateTime? _selectedDeadline;
  String? _selectedResult;
  String? _photoPath;

  Question get _currentQuestion => widget.checklist.questions[_currentIndex];
  int get _totalQuestions => widget.checklist.questions.length;
  bool get _isLastQuestion => _currentIndex == _totalQuestions - 1;

  @override
  void initState() {
    super.initState();
    _loadExistingAnswers();
  }

  @override
  void dispose() {
    _explanationController.dispose();
    _actionController.dispose();
    _responsibleController.dispose();
    super.dispose();
  }

  Future<void> _loadExistingAnswers() async {
    try {
      final answers = await _dbService.getAnswersForAudit(widget.audit.id!);
      setState(() {
        _answers = {for (var a in answers) a.questionNo: a};
      });
      _loadAnswerForCurrentQuestion();
    } catch (e) {
      debugPrint('Error loading answers: $e');
    }
  }

  void _loadAnswerForCurrentQuestion() {
    final answer = _answers[_currentQuestion.orderNo];
    if (answer != null) {
      _selectedResult = answer.result;
      _explanationController.text = answer.explanation ?? '';
      _actionController.text = answer.action ?? '';
      _responsibleController.text = answer.responsible ?? '';
      _selectedDeadline = answer.deadline;
      _photoPath = answer.photoPath;
    } else {
      _clearForm();
    }
    setState(() {});
  }

  void _clearForm() {
    _selectedResult = null;
    _explanationController.clear();
    _actionController.clear();
    _responsibleController.clear();
    _selectedDeadline = null;
    _photoPath = null;
  }

  Future<void> _saveCurrentAnswer() async {
    if (_selectedResult == null) return;

    setState(() => _isSaving = true);

    try {
      final answer = Answer(
        auditId: widget.audit.id!,
        questionNo: _currentQuestion.orderNo,
        result: _selectedResult!,
        explanation: _explanationController.text.isNotEmpty
            ? _explanationController.text
            : null,
        action: _actionController.text.isNotEmpty
            ? _actionController.text
            : null,
        responsible: _responsibleController.text.isNotEmpty
            ? _responsibleController.text
            : null,
        deadline: _selectedDeadline,
        photoPath: _photoPath,
      );

      final savedAnswer = await _dbService.saveAnswer(answer);
      _answers[_currentQuestion.orderNo] = savedAnswer;
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Kaydetme hatası: $e')));
      }
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  Future<void> _goToNext() async {
    await _saveCurrentAnswer();

    if (_isLastQuestion) {
      _finishAudit();
    } else {
      setState(() {
        _currentIndex++;
      });
      _loadAnswerForCurrentQuestion();
    }
  }

  void _goToPrevious() {
    if (_currentIndex > 0) {
      _saveCurrentAnswer();
      setState(() {
        _currentIndex--;
      });
      _loadAnswerForCurrentQuestion();
    }
  }

  Future<void> _finishAudit() async {
    // Check if all questions are answered
    final unanswered = widget.checklist.questions
        .where((q) => !_answers.containsKey(q.orderNo))
        .toList();

    if (unanswered.isNotEmpty) {
      final proceed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Eksik Sorular'),
          content: Text(
            '${unanswered.length} soru henüz cevaplanmadı. Yine de tamamlamak istiyor musunuz?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Hayır'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Evet, Tamamla'),
            ),
          ],
        ),
      );

      if (proceed != true) return;
    }

    // Update audit status
    await _dbService.updateAuditStatus(widget.audit.id!, 'tamamlandi');

    // Get updated audit with all answers
    final completedAudit = await _dbService.getAuditWithAnswers(
      widget.audit.id!,
    );

    if (mounted) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (context) => SummaryScreen(
            audit: completedAudit!,
            checklist: widget.checklist,
            user: widget.user,
          ),
        ),
      );
    }
  }

  Future<void> _pickPhoto() async {
    final source = await showDialog<ImageSource>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Fotoğraf Ekle'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.camera_alt),
              title: const Text('Kamera'),
              onTap: () => Navigator.pop(context, ImageSource.camera),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library),
              title: const Text('Galeri'),
              onTap: () => Navigator.pop(context, ImageSource.gallery),
            ),
          ],
        ),
      ),
    );

    if (source == null) return;

    try {
      final XFile? image = await _imagePicker.pickImage(
        source: source,
        maxWidth: 1920,
        maxHeight: 1080,
        imageQuality: 85,
      );

      if (image != null) {
        setState(() {
          _photoPath = image.path;
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Fotoğraf seçme hatası: $e')));
      }
    }
  }

  Future<void> _selectDeadline() async {
    final date = await showDatePicker(
      context: context,
      initialDate:
          _selectedDeadline ?? DateTime.now().add(const Duration(days: 7)),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );

    if (date != null) {
      setState(() {
        _selectedDeadline = date;
      });
    }
  }

  Future<bool> _onWillPop() async {
    final result = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Denetimden Çık'),
        content: const Text(
          'Denetimden çıkmak istediğinize emin misiniz? İlerlemeniz kaydedilecektir.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('İptal'),
          ),
          ElevatedButton(
            onPressed: () async {
              await _saveCurrentAnswer();
              if (context.mounted) Navigator.pop(context, true);
            },
            child: const Text('Çık'),
          ),
        ],
      ),
    );

    return result ?? false;
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) async {
        if (didPop) return;
        final shouldPop = await _onWillPop();
        if (shouldPop && context.mounted) {
          Navigator.of(context).pop();
        }
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(widget.checklist.title),
          backgroundColor: Colors.blue.shade700,
          foregroundColor: Colors.white,
        ),
        body: Column(
          children: [
            // Progress indicator
            _buildProgressIndicator(),

            // Question content
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Question card
                    _buildQuestionCard(),

                    const SizedBox(height: 20),

                    // Answer buttons
                    _buildAnswerButtons(),

                    // Additional fields (shown when U.DEGIL selected)
                    if (_selectedResult == 'U.DEGIL') ...[
                      const SizedBox(height: 20),
                      _buildAdditionalFields(),
                    ],

                    // Photo section
                    const SizedBox(height: 20),
                    _buildPhotoSection(),
                  ],
                ),
              ),
            ),

            // Navigation buttons
            _buildNavigationButtons(),
          ],
        ),
      ),
    );
  }

  Widget _buildProgressIndicator() {
    return Container(
      color: Colors.blue.shade50,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Soru ${_currentIndex + 1} / $_totalQuestions',
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              Text(
                '${((_currentIndex + 1) / _totalQuestions * 100).toInt()}%',
                style: TextStyle(color: Colors.blue.shade700),
              ),
            ],
          ),
          const SizedBox(height: 8),
          LinearProgressIndicator(
            value: (_currentIndex + 1) / _totalQuestions,
            backgroundColor: Colors.blue.shade100,
            valueColor: AlwaysStoppedAnimation<Color>(Colors.blue.shade700),
          ),
        ],
      ),
    );
  }

  Widget _buildQuestionCard() {
    return Card(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.blue.shade100,
                borderRadius: BorderRadius.circular(4),
              ),
              child: Text(
                _currentQuestion.category,
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.blue.shade800,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              _currentQuestion.text,
              style: const TextStyle(fontSize: 16, height: 1.5),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAnswerButtons() {
    return Row(
      children: [
        Expanded(
          child: _AnswerButton(
            label: 'UYGUN',
            icon: Icons.check_circle,
            color: Colors.green,
            isSelected: _selectedResult == 'UYGUN',
            onTap: () => setState(() => _selectedResult = 'UYGUN'),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _AnswerButton(
            label: 'U.DEĞİL',
            icon: Icons.cancel,
            color: Colors.red,
            isSelected: _selectedResult == 'U.DEGIL',
            onTap: () => setState(() => _selectedResult = 'U.DEGIL'),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _AnswerButton(
            label: 'İLGİLİ DEĞİL',
            icon: Icons.remove_circle,
            color: Colors.grey,
            isSelected: _selectedResult == 'ILGILI_DEGIL',
            onTap: () => setState(() => _selectedResult = 'ILGILI_DEGIL'),
          ),
        ),
      ],
    );
  }

  Widget _buildAdditionalFields() {
    return Card(
      color: Colors.red.shade50,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Uygunsuzluk Detayları',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: Colors.red.shade800,
              ),
            ),
            const SizedBox(height: 16),

            // Explanation
            TextField(
              controller: _explanationController,
              decoration: const InputDecoration(
                labelText: 'Açıklama',
                hintText: 'Ne eksik/yanlış?',
                border: OutlineInputBorder(),
              ),
              maxLines: 2,
            ),
            const SizedBox(height: 12),

            // Action
            TextField(
              controller: _actionController,
              decoration: const InputDecoration(
                labelText: 'Aksiyon Tanımı',
                hintText: 'Ne yapılmalı?',
                border: OutlineInputBorder(),
              ),
              maxLines: 2,
            ),
            const SizedBox(height: 12),

            // Responsible
            TextField(
              controller: _responsibleController,
              decoration: const InputDecoration(
                labelText: 'Sorumlu',
                hintText: 'Kim düzeltecek?',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),

            // Deadline
            InkWell(
              onTap: _selectDeadline,
              child: InputDecorator(
                decoration: const InputDecoration(
                  labelText: 'Termin',
                  border: OutlineInputBorder(),
                  suffixIcon: Icon(Icons.calendar_today),
                ),
                child: Text(
                  _selectedDeadline != null
                      ? DateFormat('dd.MM.yyyy').format(_selectedDeadline!)
                      : 'Tarih seçin',
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPhotoSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Text(
              'Fotoğraf',
              style: TextStyle(fontWeight: FontWeight.w500),
            ),
            const Spacer(),
            TextButton.icon(
              onPressed: _pickPhoto,
              icon: const Icon(Icons.add_a_photo),
              label: Text(_photoPath != null ? 'Değiştir' : 'Ekle'),
            ),
          ],
        ),
        if (_photoPath != null) ...[
          const SizedBox(height: 8),
          Stack(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: Image.file(
                  File(_photoPath!),
                  height: 150,
                  width: double.infinity,
                  fit: BoxFit.cover,
                ),
              ),
              Positioned(
                top: 8,
                right: 8,
                child: IconButton(
                  onPressed: () => setState(() => _photoPath = null),
                  icon: const Icon(Icons.delete, color: Colors.white),
                  style: IconButton.styleFrom(backgroundColor: Colors.red),
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }

  Widget _buildNavigationButtons() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.grey.shade300,
            blurRadius: 4,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: Row(
        children: [
          if (_currentIndex > 0)
            Expanded(
              child: OutlinedButton.icon(
                onPressed: _goToPrevious,
                icon: const Icon(Icons.arrow_back),
                label: const Text('Önceki'),
              ),
            ),
          if (_currentIndex > 0) const SizedBox(width: 16),
          Expanded(
            flex: 2,
            child: ElevatedButton.icon(
              onPressed: _selectedResult != null && !_isSaving
                  ? _goToNext
                  : null,
              style: ElevatedButton.styleFrom(
                backgroundColor: _isLastQuestion
                    ? Colors.green
                    : Colors.blue.shade700,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 12),
              ),
              icon: _isSaving
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        color: Colors.white,
                        strokeWidth: 2,
                      ),
                    )
                  : Icon(_isLastQuestion ? Icons.check : Icons.arrow_forward),
              label: Text(_isLastQuestion ? 'Tamamla' : 'Sonraki'),
            ),
          ),
        ],
      ),
    );
  }
}

/// Answer button widget
class _AnswerButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color color;
  final bool isSelected;
  final VoidCallback onTap;

  const _AnswerButton({
    required this.label,
    required this.icon,
    required this.color,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: BoxDecoration(
          color: isSelected
              ? color.withValues(alpha: 0.15)
              : Colors.grey.shade100,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected ? color : Colors.grey.shade300,
            width: isSelected ? 2 : 1,
          ),
        ),
        child: Column(
          children: [
            Icon(icon, color: isSelected ? color : Colors.grey, size: 28),
            const SizedBox(height: 4),
            Text(
              label,
              style: TextStyle(
                fontSize: 11,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                color: isSelected ? color : Colors.grey.shade600,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';
import '../models/user.dart';
import '../models/checklist.dart';
import '../models/audit.dart';
import '../services/database_service.dart';
import '../services/excel_service.dart';
import 'audit_screen.dart';
import 'summary_screen.dart';
import 'role_selection_screen.dart';

/// Home screen showing available checklists and past audits
class HomeScreen extends StatefulWidget {
  final User user;

  const HomeScreen({super.key, required this.user});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _dbService = DatabaseService();
  final _excelService = ExcelService();
  List<Checklist> _checklists = [];
  List<Audit> _pendingAudits = []; // Bekleyen denetimler
  List<Audit> _inProgressAudits = []; // Devam eden denetimler
  List<Audit> _completedAudits = []; // Tamamlanan denetimler
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);

    try {
      final checklists = await _excelService.getAllChecklists();
      final audits = await _dbService.getAuditsForUser(widget.user.id!);

      setState(() {
        _checklists = checklists;
        // Kategorilere ayır
        _pendingAudits = audits.where((a) => a.status == 'bekleyen').toList();
        _inProgressAudits = audits
            .where((a) => a.status == 'devam_ediyor')
            .toList();
        _completedAudits = audits
            .where((a) => a.status == 'tamamlandi')
            .toList();
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Veri yükleme hatası: $e')));
      }
    }
  }

  Future<void> _importChecklist() async {
    try {
      final checklist = await _excelService.importFromExcel();
      if (checklist != null) {
        setState(() {
          _checklists.add(checklist);
        });
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('${checklist.title} başarıyla içe aktarıldı'),
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('İçe aktarma hatası: $e')));
      }
    }
  }

  /// Bekleyen denetime başla
  Future<void> _startPendingAudit(Audit audit) async {
    // Durumu devam_ediyor olarak güncelle
    await _dbService.updateAuditStatus(audit.id!, 'devam_ediyor');

    // Checklist'i bul
    Checklist? checklist;
    try {
      checklist = _checklists.firstWhere((c) => c.id == audit.checklistId);
    } catch (e) {
      // Checklist bulunamadı, yeniden yükle
      final allChecklists = await _excelService.getAllChecklists();
      try {
        checklist = allChecklists.firstWhere((c) => c.id == audit.checklistId);
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Checklist bulunamadı!')),
          );
        }
        return;
      }
    }

    // Güncel audit'i veritabanından al
    final updatedAudit = await _dbService.getAuditWithAnswers(audit.id!);
    if (updatedAudit == null) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Denetim bulunamadı!')));
      }
      return;
    }

    // Denetim ekranına git
    if (mounted) {
      final completed = await Navigator.of(context).push<bool>(
        MaterialPageRoute(
          builder: (context) => AuditScreen(
            audit: updatedAudit,
            checklist: checklist!,
            user: widget.user,
          ),
        ),
      );

      if (completed == true) {
        _loadData();
      }
    }
  }

  /// Audit section builder widget
  Widget _buildAuditSection({
    required String title,
    required IconData icon,
    required Color iconColor,
    required List<Audit> audits,
    required String emptyMessage,
    required Function(Audit) onAuditTap,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, color: iconColor, size: 24),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                title,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: iconColor,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: iconColor.withOpacity(0.2),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                '${audits.length}',
                style: TextStyle(
                  color: iconColor,
                  fontWeight: FontWeight.bold,
                  fontSize: 12,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        if (audits.isEmpty)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Icon(Icons.info_outline, color: Colors.grey.shade400),
                  const SizedBox(width: 8),
                  Text(
                    emptyMessage,
                    style: TextStyle(color: Colors.grey.shade600),
                  ),
                ],
              ),
            ),
          )
        else
          ...audits.map((audit) {
            final checklist = _checklists.firstWhere(
              (c) => c.id == audit.checklistId,
              orElse: () => Checklist(
                id: audit.checklistId,
                title: 'Bilinmeyen',
                description: '',
                questions: [],
              ),
            );
            return Card(
              margin: const EdgeInsets.only(bottom: 8),
              child: ListTile(
                leading: CircleAvatar(
                  backgroundColor: iconColor.withOpacity(0.2),
                  child: Icon(icon, color: iconColor, size: 20),
                ),
                title: Text(audit.isMerkezi, overflow: TextOverflow.ellipsis),
                subtitle: Text(
                  '${checklist.title} • ${audit.auditDate.day}.${audit.auditDate.month}.${audit.auditDate.year}',
                  overflow: TextOverflow.ellipsis,
                ),
                trailing: Icon(
                  Icons.arrow_forward_ios,
                  size: 16,
                  color: Colors.grey.shade400,
                ),
                onTap: () => onAuditTap(audit),
              ),
            );
          }),
      ],
    );
  }

  void _logout() {
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (context) => const RoleSelectionScreen()),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Dijital Denetim'),
        backgroundColor: Colors.blue.shade700,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.upload_file),
            tooltip: 'Excel İçe Aktar',
            onPressed: _importChecklist,
          ),
          IconButton(
            icon: const Icon(Icons.logout),
            tooltip: 'Çıkış',
            onPressed: _logout,
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _loadData,
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Welcome section
                    Card(
                      color: Colors.blue.shade50,
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Row(
                          children: [
                            CircleAvatar(
                              backgroundColor: Colors.blue.shade700,
                              foregroundColor: Colors.white,
                              child: Text(
                                widget.user.name.isNotEmpty
                                    ? widget.user.name[0].toUpperCase()
                                    : 'D',
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Hoş geldiniz,',
                                    style: TextStyle(
                                      color: Colors.grey.shade600,
                                    ),
                                  ),
                                  Text(
                                    widget.user.name,
                                    style: const TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),

                    // Bekleyen Denetimler (Pending)
                    _buildAuditSection(
                      title: 'Yapılması Beklenen Denetimler',
                      icon: Icons.assignment,
                      iconColor: Colors.blue,
                      audits: _pendingAudits,
                      emptyMessage: 'Bekleyen denetim yok',
                      onAuditTap: _startPendingAudit,
                    ),

                    const SizedBox(height: 16),

                    // Devam Eden Denetimler (In Progress)
                    _buildAuditSection(
                      title: 'Devam Eden Denetimler',
                      icon: Icons.pending_actions,
                      iconColor: Colors.orange,
                      audits: _inProgressAudits,
                      emptyMessage: 'Devam eden denetim yok',
                      onAuditTap: _openAuditDetails,
                    ),

                    const SizedBox(height: 16),

                    // Tamamlanan Denetimler (Completed)
                    _buildAuditSection(
                      title: 'Tamamlanan Denetimler',
                      icon: Icons.check_circle,
                      iconColor: Colors.green,
                      audits: _completedAudits,
                      emptyMessage: 'Tamamlanan denetim yok',
                      onAuditTap: _openAuditDetails,
                    ),
                  ],
                ),
              ),
            ),
    );
  }

  Future<void> _openAuditDetails(Audit audit) async {
    // Find checklist for this audit
    Checklist? checklist;
    try {
      checklist = _checklists.firstWhere((c) => c.id == audit.checklistId);
    } catch (e) {
      // Checklist bulunamadı, yeniden yükle
      final allChecklists = await _excelService.getAllChecklists();
      try {
        checklist = allChecklists.firstWhere((c) => c.id == audit.checklistId);
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Checklist bulunamadı!')),
          );
        }
        return;
      }
    }

    // Get full audit details including answers
    final fullAudit = await _dbService.getAuditWithAnswers(audit.id!);

    if (!mounted || fullAudit == null) return;

    if (audit.status == 'tamamlandi') {
      // Go to summary
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (context) => SummaryScreen(
            audit: fullAudit,
            checklist: checklist!,
            user: widget.user,
          ),
        ),
      );
    } else {
      // Resume audit
      final completed = await Navigator.of(context).push<bool>(
        MaterialPageRoute(
          builder: (context) => AuditScreen(
            audit: fullAudit,
            checklist: checklist!,
            user: widget.user,
          ),
        ),
      );

      if (completed == true) {
        _loadData(); // Refresh data
      }
    }
  }
}

/// Dialog for starting a new audit
class _StartAuditDialog extends StatefulWidget {
  @override
  State<_StartAuditDialog> createState() => _StartAuditDialogState();
}

class _StartAuditDialogState extends State<_StartAuditDialog> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Yeni Denetim'),
      content: TextField(
        controller: _controller,
        decoration: const InputDecoration(
          labelText: 'İş Merkezi / Proje Adı',
          hintText: 'Örn: Montaj Hattı 1',
          border: OutlineInputBorder(),
        ),
        autofocus: true,
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('İptal'),
        ),
        ElevatedButton(
          onPressed: () {
            if (_controller.text.trim().isNotEmpty) {
              Navigator.pop(context, {'isMerkezi': _controller.text.trim()});
            }
          },
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.blue.shade700,
            foregroundColor: Colors.white,
          ),
          child: const Text('Başla'),
        ),
      ],
    );
  }
}

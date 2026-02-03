import 'package:flutter/material.dart';
import '../models/user.dart';
import '../models/checklist.dart';
import '../services/database_service.dart';
import '../services/excel_service.dart';
import '../services/email_service.dart';
import 'role_selection_screen.dart';
import 'summary_screen.dart';

/// Admin home screen for managing users and audits
class AdminHomeScreen extends StatefulWidget {
  const AdminHomeScreen({super.key});

  @override
  State<AdminHomeScreen> createState() => _AdminHomeScreenState();
}

class _AdminHomeScreenState extends State<AdminHomeScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final _dbService = DatabaseService();
  final _excelService = ExcelService();
  final _emailService = EmailService();

  List<User> _users = [];
  List<Map<String, dynamic>> _audits = [];
  List<Checklist> _checklists = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
    _loadData();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    try {
      final users = await _dbService.getAllUsers();
      final audits = await _dbService.getAllAuditsWithUserInfo();
      final checklists = await _excelService.getAllChecklists();
      setState(() {
        _users = users;
        _audits = audits;
        _checklists = checklists;
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Veri yüklenirken hata: $e')));
      }
    }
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
        title: const Text('Admin Paneli'),
        backgroundColor: Colors.orange.shade600,
        foregroundColor: Colors.white,
        automaticallyImplyLeading: false,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Yenile',
            onPressed: _loadData,
          ),
          IconButton(
            icon: const Icon(Icons.logout),
            tooltip: 'Çıkış',
            onPressed: _logout,
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: Colors.white,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white70,
          tabs: const [
            Tab(icon: Icon(Icons.people), text: 'Kullanıcılar'),
            Tab(icon: Icon(Icons.assignment), text: 'Denetimler'),
            Tab(icon: Icon(Icons.add_task), text: 'Denetim Ata'),
            Tab(icon: Icon(Icons.settings), text: 'Ayarlar'),
          ],
        ),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : TabBarView(
              controller: _tabController,
              children: [
                _buildUsersTab(),
                _buildAuditsTab(),
                _buildAssignAuditTab(),
                _SettingsTab(emailService: _emailService),
              ],
            ),
    );
  }

  // ==================== USERS TAB ====================
  Widget _buildUsersTab() {
    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _showCreateUserDialog,
        backgroundColor: Colors.orange.shade600,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.person_add),
        label: const Text('Yeni Kullanıcı'),
      ),
      body: _users.isEmpty
          ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.people_outline,
                    size: 72,
                    color: Colors.grey.shade400,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Henüz kullanıcı yok',
                    style: TextStyle(fontSize: 18, color: Colors.grey.shade600),
                  ),
                ],
              ),
            )
          : RefreshIndicator(
              onRefresh: _loadData,
              child: ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: _users.length,
                itemBuilder: (context, index) {
                  final user = _users[index];
                  return Card(
                    margin: const EdgeInsets.only(bottom: 12),
                    child: ListTile(
                      leading: CircleAvatar(
                        backgroundColor: Colors.blue.shade100,
                        foregroundColor: Colors.blue.shade700,
                        child: Text(
                          user.name.isNotEmpty
                              ? user.name[0].toUpperCase()
                              : 'U',
                        ),
                      ),
                      title: Text(
                        user.name,
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      subtitle: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Sicil No: ${user.sicilNo}'),
                          if (user.email != null && user.email!.isNotEmpty)
                            Text(
                              user.email!,
                              style: TextStyle(
                                color: Colors.grey.shade600,
                                fontSize: 12,
                              ),
                            ),
                        ],
                      ),
                      trailing: IconButton(
                        icon: const Icon(Icons.delete, color: Colors.red),
                        onPressed: () => _deleteUser(user),
                      ),
                      isThreeLine: user.email != null && user.email!.isNotEmpty,
                    ),
                  );
                },
              ),
            ),
    );
  }

  // ==================== AUDITS TAB ====================
  Widget _buildAuditsTab() {
    return _audits.isEmpty
        ? Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.assignment_outlined,
                  size: 72,
                  color: Colors.grey.shade400,
                ),
                const SizedBox(height: 16),
                Text(
                  'Henüz denetim yok',
                  style: TextStyle(fontSize: 18, color: Colors.grey.shade600),
                ),
              ],
            ),
          )
        : RefreshIndicator(
            onRefresh: _loadData,
            child: ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: _audits.length,
              itemBuilder: (context, index) {
                final audit = _audits[index];
                final isCompleted = audit['status'] == 'tamamlandi';
                final auditDate = DateTime.parse(audit['audit_date']);

                return Card(
                  margin: const EdgeInsets.only(bottom: 12),
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor: isCompleted
                          ? Colors.green.shade100
                          : Colors.orange.shade100,
                      child: Icon(
                        isCompleted ? Icons.check : Icons.pending,
                        color: isCompleted ? Colors.green : Colors.orange,
                      ),
                    ),
                    title: Text(
                      audit['is_merkezi'] ?? 'Bilinmeyen',
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    subtitle: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Denetçi: ${audit['user_name'] ?? 'Bilinmeyen'}'),
                        Text(
                          'Tarih: ${auditDate.day}.${auditDate.month}.${auditDate.year}',
                        ),
                      ],
                    ),
                    trailing: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: isCompleted
                            ? Colors.green.shade50
                            : Colors.orange.shade50,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        isCompleted ? 'Tamamlandı' : 'Devam Ediyor',
                        style: TextStyle(
                          color: isCompleted ? Colors.green : Colors.orange,
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                    onTap: () => _viewAuditDetails(audit),
                    isThreeLine: true,
                  ),
                );
              },
            ),
          );
  }

  // ==================== ASSIGN AUDIT TAB ====================
  Widget _buildAssignAuditTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: _AssignAuditForm(
        users: _users,
        checklists: _checklists,
        onAssign: _assignAudit,
      ),
    );
  }

  // ==================== ACTIONS ====================

  Future<void> _showCreateUserDialog() async {
    final result = await showDialog<Map<String, String>>(
      context: context,
      builder: (context) => const _CreateUserDialog(),
    );

    if (result != null) {
      try {
        await _dbService.createUser(
          result['name']!,
          result['sicilNo']!,
          result['password']!,
          email: result['email'],
        );
        _loadData();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('${result['name']} başarıyla oluşturuldu'),
              backgroundColor: Colors.green,
            ),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Kullanıcı oluşturma hatası: $e'),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    }
  }

  Future<void> _deleteUser(User user) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Kullanıcı Sil'),
        content: Text(
          '${user.name} kullanıcısını silmek istediğinizden emin misiniz?\n\n'
          'Bu işlem kullanıcının tüm denetim kayıtlarını da silecektir.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('İptal'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            child: const Text('Sil'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      try {
        await _dbService.deleteUser(user.id!);
        _loadData();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('${user.name} silindi'),
              backgroundColor: Colors.green,
            ),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Silme hatası: $e'),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    }
  }

  Future<void> _viewAuditDetails(Map<String, dynamic> auditData) async {
    final auditId = auditData['audit_id'];
    final audit = await _dbService.getAuditWithAnswers(auditId);

    if (audit == null || !mounted) return;

    // Find checklist
    final checklist = _checklists.firstWhere(
      (c) => c.id == audit.checklistId,
      orElse: () => Checklist(
        id: audit.checklistId,
        title: 'Bilinmeyen Checklist',
        description: '',
        questions: [],
      ),
    );

    // Create a dummy user for display
    final user = User(
      id: audit.userId,
      name: auditData['user_name'] ?? 'Bilinmeyen',
      sicilNo: auditData['user_sicil'] ?? '',
    );

    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) =>
            SummaryScreen(audit: audit, checklist: checklist, user: user),
      ),
    );
  }

  Future<void> _assignAudit(
    int userId,
    String checklistId,
    String isMerkezi,
  ) async {
    try {
      await _dbService.assignAuditToUser(
        userId: userId,
        checklistId: checklistId,
        isMerkezi: isMerkezi,
      );

      // Find user and checklist for email
      final user = _users.firstWhere((u) => u.id == userId);
      final checklist = _checklists.firstWhere((c) => c.id == checklistId);

      // Send email notification if user has email
      if (user.email != null && user.email!.isNotEmpty) {
        final emailSent = await _emailService.sendAuditAssignmentEmail(
          recipientEmail: user.email!,
          recipientName: user.name,
          checklistName: checklist.title,
          isMerkezi: isMerkezi,
        );

        if (mounted && emailSent) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('${user.email} adresine bildirim gönderildi'),
              backgroundColor: Colors.blue,
            ),
          );
        }
      }

      _loadData();
      _tabController.animateTo(1); // Switch to audits tab
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Denetim başarıyla atandı'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Atama hatası: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }
}

// ==================== SETTINGS TAB ====================
class _SettingsTab extends StatefulWidget {
  final EmailService emailService;

  const _SettingsTab({required this.emailService});

  @override
  State<_SettingsTab> createState() => _SettingsTabState();
}

class _SettingsTabState extends State<_SettingsTab> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _emailEnabled = false;
  bool _isLoading = true;
  bool _obscurePassword = true;
  bool _isTesting = false;

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _loadSettings() async {
    setState(() => _isLoading = true);
    final settings = await widget.emailService.getSettings();
    setState(() {
      _emailController.text = settings['email'] ?? '';
      _passwordController.text = settings['password'] ?? '';
      _emailEnabled = settings['enabled'] ?? false;
      _isLoading = false;
    });
  }

  Future<void> _saveSettings() async {
    await widget.emailService.saveSettings(
      email: _emailController.text.trim(),
      password: _passwordController.text,
      enabled: _emailEnabled,
    );
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Ayarlar kaydedildi'),
          backgroundColor: Colors.green,
        ),
      );
    }
  }

  Future<void> _testConnection() async {
    setState(() => _isTesting = true);

    // First save settings
    await widget.emailService.saveSettings(
      email: _emailController.text.trim(),
      password: _passwordController.text,
      enabled: true,
    );

    final success = await widget.emailService.testConnection();

    setState(() => _isTesting = false);

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            success
                ? 'Bağlantı başarılı!'
                : 'Bağlantı başarısız. Bilgileri kontrol edin.',
          ),
          backgroundColor: success ? Colors.green : Colors.red,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Card(
        elevation: 4,
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Icon(Icons.email, color: Colors.orange.shade600, size: 32),
                  const SizedBox(width: 12),
                  const Flexible(
                    child: Text(
                      'E-posta Ayarları',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                'Denetim ataması yapıldığında kullanıcılara otomatik e-posta gönderilir.',
                style: TextStyle(color: Colors.grey.shade600),
              ),
              const SizedBox(height: 24),

              // Enable/Disable switch
              SwitchListTile(
                title: const Text('E-posta Bildirimleri'),
                subtitle: Text(_emailEnabled ? 'Aktif' : 'Pasif'),
                value: _emailEnabled,
                activeColor: Colors.orange.shade600,
                onChanged: (value) => setState(() => _emailEnabled = value),
              ),
              const Divider(),
              const SizedBox(height: 16),

              // Email field
              TextFormField(
                controller: _emailController,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(
                  labelText: 'Gönderen E-posta',
                  prefixIcon: Icon(Icons.email),
                  border: OutlineInputBorder(),
                  helperText: 'Gmail hesabı',
                ),
              ),
              const SizedBox(height: 16),

              // App password field
              TextFormField(
                controller: _passwordController,
                obscureText: _obscurePassword,
                decoration: InputDecoration(
                  labelText: 'Uygulama Şifresi',
                  prefixIcon: const Icon(Icons.key),
                  suffixIcon: IconButton(
                    icon: Icon(
                      _obscurePassword
                          ? Icons.visibility
                          : Icons.visibility_off,
                    ),
                    onPressed: () {
                      setState(() => _obscurePassword = !_obscurePassword);
                    },
                  ),
                  border: const OutlineInputBorder(),
                  helperText: 'Gmail uygulama şifresi (2FA aktif olmalı)',
                ),
              ),
              const SizedBox(height: 24),

              // Info box
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.blue.shade50,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.blue.shade200),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.info, color: Colors.blue.shade700, size: 20),
                        const SizedBox(width: 8),
                        Flexible(
                          child: Text(
                            'Gmail Uygulama Şifresi Nasıl Alınır?',
                            style: TextStyle(
                              color: Colors.blue.shade700,
                              fontWeight: FontWeight.bold,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '1. Google Hesap ayarlarına gidin\n'
                      '2. Güvenlik > 2 Adımlı Doğrulama\'yı açın\n'
                      '3. Uygulama şifreleri > Yeni şifre oluştur\n'
                      '4. 16 haneli şifreyi buraya girin',
                      style: TextStyle(
                        color: Colors.blue.shade800,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              // Buttons
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _isTesting ? null : _testConnection,
                      icon: _isTesting
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.send),
                      label: Text(
                        _isTesting ? 'Test Ediliyor...' : 'Bağlantıyı Test Et',
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: _saveSettings,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.orange.shade600,
                        foregroundColor: Colors.white,
                      ),
                      icon: const Icon(Icons.save),
                      label: const Text('Kaydet'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ==================== ASSIGN AUDIT FORM ====================
class _AssignAuditForm extends StatefulWidget {
  final List<User> users;
  final List<Checklist> checklists;
  final Function(int userId, String checklistId, String isMerkezi) onAssign;

  const _AssignAuditForm({
    required this.users,
    required this.checklists,
    required this.onAssign,
  });

  @override
  State<_AssignAuditForm> createState() => _AssignAuditFormState();
}

class _AssignAuditFormState extends State<_AssignAuditForm> {
  final _formKey = GlobalKey<FormState>();
  final _isMerkeziController = TextEditingController();
  User? _selectedUser;
  Checklist? _selectedChecklist;

  @override
  void dispose() {
    _isMerkeziController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 4,
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Icon(Icons.add_task, color: Colors.orange.shade600, size: 32),
                  const SizedBox(width: 12),
                  const Flexible(
                    child: Text(
                      'Yeni Denetim Ata',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),

              // User dropdown
              DropdownButtonFormField<User>(
                value: _selectedUser,
                decoration: const InputDecoration(
                  labelText: 'Kullanıcı Seç',
                  prefixIcon: Icon(Icons.person),
                  border: OutlineInputBorder(),
                ),
                items: widget.users.map((user) {
                  return DropdownMenuItem(
                    value: user,
                    child: Text('${user.name} (${user.sicilNo})'),
                  );
                }).toList(),
                onChanged: (value) => setState(() => _selectedUser = value),
                validator: (value) =>
                    value == null ? 'Kullanıcı seçiniz' : null,
              ),
              const SizedBox(height: 16),

              // Checklist dropdown
              DropdownButtonFormField<Checklist>(
                value: _selectedChecklist,
                isExpanded: true,
                decoration: const InputDecoration(
                  labelText: 'Checklist Seç',
                  prefixIcon: Icon(Icons.checklist),
                  border: OutlineInputBorder(),
                ),
                items: widget.checklists.map((checklist) {
                  return DropdownMenuItem(
                    value: checklist,
                    child: Text(
                      checklist.title,
                      overflow: TextOverflow.ellipsis,
                    ),
                  );
                }).toList(),
                onChanged: (value) =>
                    setState(() => _selectedChecklist = value),
                validator: (value) =>
                    value == null ? 'Checklist seçiniz' : null,
              ),
              const SizedBox(height: 16),

              // Work center field
              TextFormField(
                controller: _isMerkeziController,
                decoration: const InputDecoration(
                  labelText: 'İş Merkezi / Proje Adı',
                  prefixIcon: Icon(Icons.business),
                  hintText: 'Örn: Montaj Hattı 1',
                  border: OutlineInputBorder(),
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'İş merkezi gerekli';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 24),

              // Submit button
              SizedBox(
                height: 48,
                child: ElevatedButton.icon(
                  onPressed: _submit,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.orange.shade600,
                    foregroundColor: Colors.white,
                  ),
                  icon: const Icon(Icons.assignment_add),
                  label: const Text(
                    'Denetim Ata',
                    style: TextStyle(fontSize: 16),
                  ),
                ),
              ),

              if (widget.users.isEmpty || widget.checklists.isEmpty) ...[
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.amber.shade50,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.warning, color: Colors.amber.shade700),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          widget.users.isEmpty
                              ? 'Önce bir kullanıcı oluşturun'
                              : 'Önce bir checklist içe aktarın',
                          style: TextStyle(color: Colors.amber.shade800),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  void _submit() {
    if (_formKey.currentState!.validate()) {
      widget.onAssign(
        _selectedUser!.id!,
        _selectedChecklist!.id,
        _isMerkeziController.text.trim(),
      );
      // Reset form
      setState(() {
        _selectedUser = null;
        _selectedChecklist = null;
        _isMerkeziController.clear();
      });
    }
  }
}

// ==================== CREATE USER DIALOG ====================
class _CreateUserDialog extends StatefulWidget {
  const _CreateUserDialog();

  @override
  State<_CreateUserDialog> createState() => _CreateUserDialogState();
}

class _CreateUserDialogState extends State<_CreateUserDialog> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _sicilController = TextEditingController();
  final _passwordController = TextEditingController();
  final _emailController = TextEditingController();
  bool _obscurePassword = true;

  @override
  void dispose() {
    _nameController.dispose();
    _sicilController.dispose();
    _passwordController.dispose();
    _emailController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Row(
        children: [
          Icon(Icons.person_add, color: Colors.orange.shade600),
          const SizedBox(width: 8),
          const Text('Yeni Kullanıcı'),
        ],
      ),
      content: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: _nameController,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(
                  labelText: 'Ad Soyad',
                  prefixIcon: Icon(Icons.person),
                  border: OutlineInputBorder(),
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Ad soyad gerekli';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _sicilController,
                decoration: const InputDecoration(
                  labelText: 'Sicil Numarası',
                  prefixIcon: Icon(Icons.badge),
                  border: OutlineInputBorder(),
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Sicil numarası gerekli';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _emailController,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(
                  labelText: 'E-posta Adresi',
                  prefixIcon: Icon(Icons.email),
                  border: OutlineInputBorder(),
                  hintText: 'ornek@email.com',
                ),
                validator: (value) {
                  if (value != null && value.isNotEmpty) {
                    if (!value.contains('@') || !value.contains('.')) {
                      return 'Geçerli e-posta adresi girin';
                    }
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _passwordController,
                obscureText: _obscurePassword,
                decoration: InputDecoration(
                  labelText: 'Şifre',
                  prefixIcon: const Icon(Icons.lock),
                  suffixIcon: IconButton(
                    icon: Icon(
                      _obscurePassword
                          ? Icons.visibility
                          : Icons.visibility_off,
                    ),
                    onPressed: () {
                      setState(() {
                        _obscurePassword = !_obscurePassword;
                      });
                    },
                  ),
                  border: const OutlineInputBorder(),
                ),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Şifre gerekli';
                  }
                  if (value.length < 3) {
                    return 'Şifre en az 3 karakter olmalı';
                  }
                  return null;
                },
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('İptal'),
        ),
        ElevatedButton(
          onPressed: () {
            if (_formKey.currentState!.validate()) {
              Navigator.pop(context, {
                'name': _nameController.text.trim(),
                'sicilNo': _sicilController.text.trim(),
                'password': _passwordController.text,
                'email': _emailController.text.trim(),
              });
            }
          },
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.orange.shade600,
            foregroundColor: Colors.white,
          ),
          child: const Text('Oluştur'),
        ),
      ],
    );
  }
}

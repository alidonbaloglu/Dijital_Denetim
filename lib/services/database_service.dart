import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import '../models/user.dart';
import '../models/audit.dart';

/// Database service for SQLite operations
class DatabaseService {
  static Database? _database;
  static const String _dbName = 'denetim.db';

  /// Get database instance (singleton)
  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  /// Initialize database with tables
  Future<Database> _initDatabase() async {
    String path = join(await getDatabasesPath(), _dbName);
    return await openDatabase(
      path,
      version: 3,
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
    );
  }

  /// Create database tables
  Future<void> _onCreate(Database db, int version) async {
    // Users table with password and is_admin
    await db.execute('''
      CREATE TABLE users (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        sicil_no TEXT NOT NULL,
        password TEXT,
        email TEXT,
        is_admin INTEGER DEFAULT 0
      )
    ''');

    // Audits table
    await db.execute('''
      CREATE TABLE audits (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        user_id INTEGER NOT NULL,
        checklist_id TEXT NOT NULL,
        is_merkezi TEXT NOT NULL,
        audit_date TEXT NOT NULL,
        status TEXT DEFAULT 'devam_ediyor',
        FOREIGN KEY (user_id) REFERENCES users (id)
      )
    ''');

    // Answers table
    await db.execute('''
      CREATE TABLE answers (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        audit_id INTEGER NOT NULL,
        question_no INTEGER NOT NULL,
        result TEXT NOT NULL,
        explanation TEXT,
        action TEXT,
        responsible TEXT,
        deadline TEXT,
        photo_path TEXT,
        FOREIGN KEY (audit_id) REFERENCES audits (id)
      )
    ''');
  }

  /// Upgrade database schema
  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      // Add password and is_admin columns to existing users table
      await db.execute('ALTER TABLE users ADD COLUMN password TEXT');
      await db.execute(
        'ALTER TABLE users ADD COLUMN is_admin INTEGER DEFAULT 0',
      );
    }
    if (oldVersion < 3) {
      // Add email column
      await db.execute('ALTER TABLE users ADD COLUMN email TEXT');
    }
  }

  // ==================== USER OPERATIONS ====================

  /// Authenticate admin with hardcoded credentials
  Future<bool> authenticateAdmin(String username, String password) async {
    return username == 'admin' && password == 'admin';
  }

  /// Authenticate user with name, sicil_no and password
  Future<User?> authenticateUser(
    String name,
    String sicilNo,
    String password,
  ) async {
    final db = await database;

    final List<Map<String, dynamic>> result = await db.query(
      'users',
      where: 'name = ? AND sicil_no = ? AND password = ? AND is_admin = 0',
      whereArgs: [name, sicilNo, password],
    );

    if (result.isEmpty) return null;
    return User.fromMap(result.first);
  }

  /// Create a new user (only by admin)
  Future<User> createUser(
    String name,
    String sicilNo,
    String password, {
    String? email,
  }) async {
    final db = await database;

    // Check if user already exists
    final List<Map<String, dynamic>> existing = await db.query(
      'users',
      where: 'name = ? AND sicil_no = ?',
      whereArgs: [name, sicilNo],
    );

    if (existing.isNotEmpty) {
      throw Exception('Bu kullanıcı zaten mevcut');
    }

    final user = User(
      name: name,
      sicilNo: sicilNo,
      password: password,
      email: email,
      isAdmin: false,
    );
    final id = await db.insert('users', user.toMap());
    return user.copyWith(id: id);
  }

  /// Get all users (for admin panel)
  Future<List<User>> getAllUsers() async {
    final db = await database;
    final List<Map<String, dynamic>> result = await db.query(
      'users',
      where: 'is_admin = 0',
      orderBy: 'name ASC',
    );
    return result.map((map) => User.fromMap(map)).toList();
  }

  /// Delete a user (only by admin)
  Future<void> deleteUser(int userId) async {
    final db = await database;
    // First delete related audits and answers
    final audits = await db.query(
      'audits',
      where: 'user_id = ?',
      whereArgs: [userId],
    );
    for (var audit in audits) {
      await db.delete(
        'answers',
        where: 'audit_id = ?',
        whereArgs: [audit['id']],
      );
    }
    await db.delete('audits', where: 'user_id = ?', whereArgs: [userId]);
    await db.delete('users', where: 'id = ?', whereArgs: [userId]);
  }

  /// Insert or get existing user (legacy - kept for compatibility)
  Future<User> getOrCreateUser(String name, String sicilNo) async {
    final db = await database;

    // Check if user exists
    final List<Map<String, dynamic>> existing = await db.query(
      'users',
      where: 'name = ? AND sicil_no = ?',
      whereArgs: [name, sicilNo],
    );

    if (existing.isNotEmpty) {
      return User.fromMap(existing.first);
    }

    // Create new user
    final user = User(name: name, sicilNo: sicilNo);
    final id = await db.insert('users', user.toMap());
    return User(id: id, name: name, sicilNo: sicilNo);
  }

  /// Get user by ID
  Future<User?> getUserById(int id) async {
    final db = await database;
    final List<Map<String, dynamic>> result = await db.query(
      'users',
      where: 'id = ?',
      whereArgs: [id],
    );
    if (result.isEmpty) return null;
    return User.fromMap(result.first);
  }

  // ==================== AUDIT OPERATIONS ====================

  /// Create new audit
  Future<Audit> createAudit(Audit audit) async {
    final db = await database;
    final id = await db.insert('audits', audit.toMap());
    return audit.copyWith(id: id);
  }

  /// Update audit status
  Future<void> updateAuditStatus(int auditId, String status) async {
    final db = await database;
    await db.update(
      'audits',
      {'status': status},
      where: 'id = ?',
      whereArgs: [auditId],
    );
  }

  /// Get all audits for a user
  Future<List<Audit>> getAuditsForUser(int userId) async {
    final db = await database;
    final List<Map<String, dynamic>> result = await db.query(
      'audits',
      where: 'user_id = ?',
      whereArgs: [userId],
      orderBy: 'audit_date DESC',
    );
    return result.map((map) => Audit.fromMap(map)).toList();
  }

  /// Get all audits with user info (for admin panel)
  Future<List<Map<String, dynamic>>> getAllAuditsWithUserInfo() async {
    final db = await database;
    final List<Map<String, dynamic>> result = await db.rawQuery('''
      SELECT 
        a.id as audit_id,
        a.user_id,
        a.checklist_id,
        a.is_merkezi,
        a.audit_date,
        a.status,
        u.name as user_name,
        u.sicil_no as user_sicil
      FROM audits a
      LEFT JOIN users u ON a.user_id = u.id
      ORDER BY a.audit_date DESC
    ''');
    return result;
  }

  /// Assign audit to user (admin creates audit for user)
  Future<Audit> assignAuditToUser({
    required int userId,
    required String checklistId,
    required String isMerkezi,
  }) async {
    final audit = Audit(
      userId: userId,
      checklistId: checklistId,
      isMerkezi: isMerkezi,
      auditDate: DateTime.now(),
      status: 'bekleyen', // Atanan denetimler bekleyen olarak başlar
    );
    return await createAudit(audit);
  }

  /// Get audit with answers
  Future<Audit?> getAuditWithAnswers(int auditId) async {
    final db = await database;

    // Get audit
    final List<Map<String, dynamic>> auditResult = await db.query(
      'audits',
      where: 'id = ?',
      whereArgs: [auditId],
    );
    if (auditResult.isEmpty) return null;

    // Get answers
    final List<Map<String, dynamic>> answersResult = await db.query(
      'answers',
      where: 'audit_id = ?',
      whereArgs: [auditId],
      orderBy: 'question_no ASC',
    );

    final answers = answersResult.map((map) => Answer.fromMap(map)).toList();
    return Audit.fromMap(auditResult.first, answers: answers);
  }

  // ==================== ANSWER OPERATIONS ====================

  /// Save or update answer
  Future<Answer> saveAnswer(Answer answer) async {
    final db = await database;

    // Check if answer exists for this audit and question
    final List<Map<String, dynamic>> existing = await db.query(
      'answers',
      where: 'audit_id = ? AND question_no = ?',
      whereArgs: [answer.auditId, answer.questionNo],
    );

    if (existing.isNotEmpty) {
      // Update existing
      await db.update(
        'answers',
        answer.toMap(),
        where: 'id = ?',
        whereArgs: [existing.first['id']],
      );
      return answer.copyWith(id: existing.first['id']);
    } else {
      // Insert new
      final id = await db.insert('answers', answer.toMap());
      return answer.copyWith(id: id);
    }
  }

  /// Get answers for audit
  Future<List<Answer>> getAnswersForAudit(int auditId) async {
    final db = await database;
    final List<Map<String, dynamic>> result = await db.query(
      'answers',
      where: 'audit_id = ?',
      whereArgs: [auditId],
      orderBy: 'question_no ASC',
    );
    return result.map((map) => Answer.fromMap(map)).toList();
  }

  /// Delete audit and its answers
  Future<void> deleteAudit(int auditId) async {
    final db = await database;
    await db.delete('answers', where: 'audit_id = ?', whereArgs: [auditId]);
    await db.delete('audits', where: 'id = ?', whereArgs: [auditId]);
  }
}

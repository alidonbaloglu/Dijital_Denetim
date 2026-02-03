/// Audit model - represents a complete audit session
class Audit {
  final int? id;
  final int userId;
  final String checklistId;
  final String isMerkezi;
  final DateTime auditDate;
  final String status; // 'devam_ediyor' or 'tamamlandi'
  final List<Answer> answers;

  Audit({
    this.id,
    required this.userId,
    required this.checklistId,
    required this.isMerkezi,
    required this.auditDate,
    this.status = 'devam_ediyor',
    this.answers = const [],
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'user_id': userId,
      'checklist_id': checklistId,
      'is_merkezi': isMerkezi,
      'audit_date': auditDate.toIso8601String(),
      'status': status,
    };
  }

  factory Audit.fromMap(Map<String, dynamic> map, {List<Answer>? answers}) {
    return Audit(
      id: map['id'],
      userId: map['user_id'],
      checklistId: map['checklist_id'],
      isMerkezi: map['is_merkezi'],
      auditDate: DateTime.parse(map['audit_date']),
      status: map['status'],
      answers: answers ?? [],
    );
  }

  Audit copyWith({
    int? id,
    int? userId,
    String? checklistId,
    String? isMerkezi,
    DateTime? auditDate,
    String? status,
    List<Answer>? answers,
  }) {
    return Audit(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      checklistId: checklistId ?? this.checklistId,
      isMerkezi: isMerkezi ?? this.isMerkezi,
      auditDate: auditDate ?? this.auditDate,
      status: status ?? this.status,
      answers: answers ?? this.answers,
    );
  }
}

/// Answer model - individual answer to a checklist question
class Answer {
  final int? id;
  final int auditId;
  final int questionNo;
  final String result; // 'UYGUN', 'U.DEGIL', 'ILGILI_DEGIL'
  final String? explanation;
  final String? action;
  final String? responsible;
  final DateTime? deadline;
  final String? photoPath;

  Answer({
    this.id,
    required this.auditId,
    required this.questionNo,
    required this.result,
    this.explanation,
    this.action,
    this.responsible,
    this.deadline,
    this.photoPath,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'audit_id': auditId,
      'question_no': questionNo,
      'result': result,
      'explanation': explanation,
      'action': action,
      'responsible': responsible,
      'deadline': deadline?.toIso8601String(),
      'photo_path': photoPath,
    };
  }

  factory Answer.fromMap(Map<String, dynamic> map) {
    return Answer(
      id: map['id'],
      auditId: map['audit_id'],
      questionNo: map['question_no'],
      result: map['result'],
      explanation: map['explanation'],
      action: map['action'],
      responsible: map['responsible'],
      deadline: map['deadline'] != null
          ? DateTime.parse(map['deadline'])
          : null,
      photoPath: map['photo_path'],
    );
  }

  Answer copyWith({
    int? id,
    int? auditId,
    int? questionNo,
    String? result,
    String? explanation,
    String? action,
    String? responsible,
    DateTime? deadline,
    String? photoPath,
  }) {
    return Answer(
      id: id ?? this.id,
      auditId: auditId ?? this.auditId,
      questionNo: questionNo ?? this.questionNo,
      result: result ?? this.result,
      explanation: explanation ?? this.explanation,
      action: action ?? this.action,
      responsible: responsible ?? this.responsible,
      deadline: deadline ?? this.deadline,
      photoPath: photoPath ?? this.photoPath,
    );
  }
}

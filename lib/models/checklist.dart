/// Checklist model - holds checklist metadata
class Checklist {
  final String id;
  final String title;
  final String description;
  final List<Question> questions;

  Checklist({
    required this.id,
    required this.title,
    required this.description,
    required this.questions,
  });
}

/// Question model - individual checklist question
class Question {
  final int orderNo;
  final String text;
  final String category;

  Question({required this.orderNo, required this.text, required this.category});

  factory Question.fromExcelRow(List<dynamic> row) {
    return Question(
      orderNo: int.tryParse(row[0]?.toString() ?? '0') ?? 0,
      text: row[1]?.toString() ?? '',
      category: row.length > 2 ? (row[2]?.toString() ?? 'Genel') : 'Genel',
    );
  }
}

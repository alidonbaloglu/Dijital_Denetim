/// Denetçi (Auditor) model
class User {
  final int? id;
  final String name;
  final String sicilNo;
  final String? password;
  final String? email;
  final bool isAdmin;

  User({
    this.id,
    required this.name,
    required this.sicilNo,
    this.password,
    this.email,
    this.isAdmin = false,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'sicil_no': sicilNo,
      'password': password,
      'email': email,
      'is_admin': isAdmin ? 1 : 0,
    };
  }

  factory User.fromMap(Map<String, dynamic> map) {
    return User(
      id: map['id'],
      name: map['name'],
      sicilNo: map['sicil_no'],
      password: map['password'],
      email: map['email'],
      isAdmin: map['is_admin'] == 1,
    );
  }

  User copyWith({
    int? id,
    String? name,
    String? sicilNo,
    String? password,
    String? email,
    bool? isAdmin,
  }) {
    return User(
      id: id ?? this.id,
      name: name ?? this.name,
      sicilNo: sicilNo ?? this.sicilNo,
      password: password ?? this.password,
      email: email ?? this.email,
      isAdmin: isAdmin ?? this.isAdmin,
    );
  }
}

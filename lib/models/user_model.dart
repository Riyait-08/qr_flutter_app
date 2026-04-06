import 'package:cloud_firestore/cloud_firestore.dart';

enum UserRole {
  student,
  teacher,
}

class UserModel {
  final String uid;
  final String name;
  final String email;
  final UserRole role;
  final DateTime? createdAt;

  UserModel({
    required this.uid,
    required this.name,
    required this.email,
    required this.role,
    this.createdAt,
  });

  bool get isTeacher => role == UserRole.teacher;
  bool get isStudent => role == UserRole.student;

  // Convert Firestore document to UserModel
  factory UserModel.fromMap(Map<String, dynamic> map) {
    return UserModel(
      uid: map['uid'] ?? '',
      name: map['name'] ?? '',
      email: map['email'] ?? '',
      role: map['role'] == 'teacher' ? UserRole.teacher : UserRole.student,
      createdAt: (map['createdAt'] as Timestamp?)?.toDate(),
    );
  }

  // Convert UserModel to Map for Firestore
  Map<String, dynamic> toMap() {
    return {
      'uid': uid,
      'name': name,
      'email': email,
      'role': role == UserRole.teacher ? 'teacher' : 'student',
      'createdAt': createdAt != null ? Timestamp.fromDate(createdAt!) : FieldValue.serverTimestamp(),
    };
  }

  // Legacy mock support (optional, can be removed once fully migrated)
  factory UserModel.mockStudent() {
    return UserModel(
      uid: '123',
      name: 'John Doe',
      email: 'john.doe@university.edu',
      role: UserRole.student,
      createdAt: DateTime.now(),
    );
  }

  factory UserModel.mockTeacher() {
    return UserModel(
      uid: '456',
      name: 'Prof. Smith',
      email: 'smith@university.edu',
      role: UserRole.teacher,
      createdAt: DateTime.now(),
    );
  }
}

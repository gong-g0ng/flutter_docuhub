import 'package:cloud_firestore/cloud_firestore.dart';

class User {
  final String id;
  final String name;
  final String email;
  final String role;
  final String? photoUrl; // Add 
  final DateTime? createdAt;

  User({
    required this.id,
    required this.name,
    required this.email,
    required this.role,
    this.photoUrl, // Add this
    this.createdAt, // Add this
  });

  factory User.fromMap(Map<String, dynamic> data, String id) {
    return User(
      id: id,
      name: data['name'] ?? '',
      email: data['email'] ?? '',
      role: data['role'] ?? 'user',
      photoUrl: data['photoUrl'], // Add this
       createdAt: data['createdAt'] != null 
          ? (data['createdAt'] as Timestamp).toDate() 
          : null,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'email': email,
      'role': role,
      if (photoUrl != null) 'photoUrl': photoUrl, // Add this
       if (createdAt != null) 'createdAt': Timestamp.fromDate(createdAt!),
    };
  }

  bool get isAdmin => role.toLowerCase() == 'admin';
}
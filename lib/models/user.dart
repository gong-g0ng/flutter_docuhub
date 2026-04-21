class User {
  final String id;
  final String name;
  final String email;
  final String role;
  final String? photoUrl; // Add this

  User({
    required this.id,
    required this.name,
    required this.email,
    required this.role,
    this.photoUrl, // Add this
  });

  factory User.fromMap(Map<String, dynamic> data, String id) {
    return User(
      id: id,
      name: data['name'] ?? '',
      email: data['email'] ?? '',
      role: data['role'] ?? 'user',
      photoUrl: data['photoUrl'], // Add this
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'email': email,
      'role': role,
      if (photoUrl != null) 'photoUrl': photoUrl, // Add this
    };
  }

  bool get isAdmin => role.toLowerCase() == 'admin';
}
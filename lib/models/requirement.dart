import 'package:cloud_firestore/cloud_firestore.dart';

class Requirement {
  final String id;
  final String userId;
  final String name;
  String status; // 'pending', 'submitted', 'complete'
  final List<String> comments;
  final List<String> attachments; // URLs of uploaded photos/documents
  final String type; // 'admin_created' or 'student_requested'
  final String? requirementType; // 'transfer', 'scholarship', 'graduation', 'other'
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime? dueDate; // NEW: Due date for the requirement
  bool notificationShown; // NEW: Track if notification was shown

  // NEW FIELDS FOR STUDENT REQUESTED REQUIREMENTS
  final DateTime? studentRequestedDueDate; // Date student needs it by
  final String? priority; // 'low', 'normal', 'urgent'
  final String? studentNote; // Optional note from student
  final bool isStudentInitiatedRequest; // Whether student requested this
  
  // NEW: Chat field - links to chat thread for this requirement
  final String? chatId; // Chat thread ID for messages between student and admin

  Requirement({
    required this.id,
    required this.userId,
    required this.name,
    required this.status,
    required this.comments,
    required this.attachments,
    required this.type,
    this.requirementType,
    required this.createdAt,
    required this.updatedAt,
    this.dueDate, // NEW
    this.notificationShown = false, // NEW

    // NEW: Initialize new fields
    this.studentRequestedDueDate,
    this.priority,
    this.studentNote,
    this.isStudentInitiatedRequest = false,
    
    // NEW: Chat field
    this.chatId,
  });

  factory Requirement.fromMap(Map<String, dynamic> data, String id) {
    return Requirement(
      id: id,
      userId: data['userId'] ?? '',
      name: data['name'] ?? '',
      status: data['status'] ?? 'pending',
      comments: List<String>.from(data['comments'] ?? []),
      attachments: List<String>.from(data['attachments'] ?? []),
      type: data['type'] ?? 'admin_created',
      requirementType: data['requirementType'],
      createdAt: data['createdAt'] != null
          ? (data['createdAt'] as Timestamp).toDate()
          : DateTime.now(),
      updatedAt: data['updatedAt'] != null
          ? (data['updatedAt'] as Timestamp).toDate()
          : DateTime.now(),
      dueDate: data['dueDate'] != null // NEW
          ? (data['dueDate'] as Timestamp).toDate()
          : null,
      notificationShown: data['notificationShown'] ?? false, // NEW

      // NEW: Handle new fields
      studentRequestedDueDate: data['studentRequestedDueDate'] != null
          ? (data['studentRequestedDueDate'] as Timestamp).toDate()
          : null,
      priority: data['priority'],
      studentNote: data['studentNote'],
      isStudentInitiatedRequest: data['isStudentInitiatedRequest'] ?? false,
      
      // NEW: Chat field
      chatId: data['chatId'], // Add this line
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'userId': userId,
      'name': name,
      'status': status,
      'comments': comments,
      'attachments': attachments,
      'type': type,
      'requirementType': requirementType,
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': Timestamp.fromDate(updatedAt),
      'dueDate': dueDate != null ? Timestamp.fromDate(dueDate!) : null, // NEW
      'notificationShown': notificationShown, // NEW

      // NEW: Add new fields to map
      'studentRequestedDueDate': studentRequestedDueDate != null
          ? Timestamp.fromDate(studentRequestedDueDate!)
          : null,
      'priority': priority,
      'studentNote': studentNote,
      'isStudentInitiatedRequest': isStudentInitiatedRequest,
      
      // NEW: Chat field
      if (chatId != null) 'chatId': chatId, // Add this line (only if not null)
    };
  }

  // NEW: Create a copyWith method for easier updates
  Requirement copyWith({
    String? id,
    String? userId,
    String? name,
    String? status,
    List<String>? comments,
    List<String>? attachments,
    String? type,
    String? requirementType,
    DateTime? createdAt,
    DateTime? updatedAt,
    DateTime? dueDate,
    bool? notificationShown,
    DateTime? studentRequestedDueDate,
    String? priority,
    String? studentNote,
    bool? isStudentInitiatedRequest,
    String? chatId, // Add this line
  }) {
    return Requirement(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      name: name ?? this.name,
      status: status ?? this.status,
      comments: comments ?? this.comments,
      attachments: attachments ?? this.attachments,
      type: type ?? this.type,
      requirementType: requirementType ?? this.requirementType,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      dueDate: dueDate ?? this.dueDate,
      notificationShown: notificationShown ?? this.notificationShown,
      studentRequestedDueDate: studentRequestedDueDate ?? this.studentRequestedDueDate,
      priority: priority ?? this.priority,
      studentNote: studentNote ?? this.studentNote,
      isStudentInitiatedRequest: isStudentInitiatedRequest ?? this.isStudentInitiatedRequest,
      chatId: chatId ?? this.chatId, // Add this line
    );
  }

  // NEW: Check if student-requested due date is approaching (within 3 days)
  bool get isStudentDueSoon {
    if (studentRequestedDueDate == null) return false;
    final daysLeft = studentRequestedDueDate!.difference(DateTime.now()).inDays;
    return daysLeft <= 3 && daysLeft >= 0;
  }

  // NEW: Check if student-requested due date is overdue
  bool get isStudentOverdue {
    if (studentRequestedDueDate == null) return false;
    return studentRequestedDueDate!.isBefore(DateTime.now());
  }

  // NEW: Get days left until student-requested due date
  int get studentDaysLeft {
    if (studentRequestedDueDate == null) return -1;
    return studentRequestedDueDate!.difference(DateTime.now()).inDays;
  }

  // NEW: Check if due date is approaching (within 3 days)
  bool get isDueSoon {
    if (dueDate == null) return false;
    final daysLeft = dueDate!.difference(DateTime.now()).inDays;
    return daysLeft <= 3 && daysLeft >= 0;
  }

  // NEW: Check if overdue
  bool get isOverdue {
    if (dueDate == null) return false;
    return dueDate!.isBefore(DateTime.now());
  }

  // NEW: Get days left until due date
  int get daysLeft {
    if (dueDate == null) return -1;
    return dueDate!.difference(DateTime.now()).inDays;
  }
}
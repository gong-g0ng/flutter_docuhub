import 'dart:async';
import 'package:flutter/foundation.dart';
import '../services/firestore_service.dart';
import '../models/requirement.dart';

class RequirementsProvider with ChangeNotifier {
  final FirestoreService _firestore = FirestoreService();
  List<Requirement> _requirements = [];
  String? _selectedUserId;
  StreamSubscription? _requirementsStream;
  bool _isDisposed = false;

  List<Requirement> get requirements => _requirements;
  String? get selectedUserId => _selectedUserId;

  /// Load requirements for the selected student (real-time)
  Future<void> loadRequirements(String userId) async {
    _selectedUserId = userId;

    // Cancel previous stream if exists
    _requirementsStream?.cancel();

    _requirementsStream = _firestore.getRequirements(userId).listen((reqs) {
      _requirements = reqs;
      _safeNotifyListeners();
    });
  }

  Future<void> createMultipleRequirements(String userId, List<String> requirementNames, {DateTime? dueDate}) async {
    if (_selectedUserId == null) return;
    await _firestore.createMultipleRequirements(userId, requirementNames, dueDate: dueDate);
  }

  /// Add a new requirement / notice
  Future<void> createRequirement(String userId, String name, {DateTime? dueDate}) async {
    await _firestore.createRequirement(userId, name, dueDate: dueDate);
  }

  /// NEW: Create student-requested requirement with due date and priority
  Future<void> createStudentRequirementWithDueDate(
      String name,
      String type,
      DateTime studentDueDate,
      String priority,
      String? studentNote,
      ) async {
    if (_selectedUserId == null) return;
    await _firestore.createStudentRequirementWithDueDate(
      _selectedUserId!,
      name,
      type,
      studentDueDate,
      priority,
      studentNote,
    );
  }

  /// Update the name of a requirement
  Future<void> updateRequirementName(String reqId, String newName) async {
    if (_selectedUserId == null) return;
    await _firestore.updateRequirementName(_selectedUserId!, reqId, newName);
  }

  /// Update requirement due date
  Future<void> updateRequirementDueDate(String reqId, DateTime? dueDate) async {
    if (_selectedUserId == null) return;
    await _firestore.updateRequirementDueDate(_selectedUserId!, reqId, dueDate);
  }

  /// Mark requirement as complete
  Future<void> markComplete(String reqId) async {
    if (_selectedUserId == null) return;
    try {
      await _firestore.updateRequirementStatus(_selectedUserId!, reqId, 'complete');
    } catch (e) {
      print('Error marking requirement as complete: $e');
      // If document not found, remove it from local list
      if (e.toString().contains('not-found') || e.toString().contains('No document')) {
        _requirements.removeWhere((req) => req.id == reqId);
        _safeNotifyListeners();
      }
      rethrow;
    }
  }

  /// Mark requirement as pending
  Future<void> markPending(String reqId) async {
    if (_selectedUserId == null) return;
    try {
      await _firestore.updateRequirementStatus(_selectedUserId!, reqId, 'pending');
    } catch (e) {
      print('Error marking requirement as pending: $e');
      // If document not found, remove it from local list
      if (e.toString().contains('not-found') || e.toString().contains('No document')) {
        _requirements.removeWhere((req) => req.id == reqId);
        _safeNotifyListeners();
      }
      rethrow;
    }
  }

  /// Add comment to requirement
  Future<void> addComment(String reqId, String comment) async {
    if (_selectedUserId == null) return;
    await _firestore.addComment(_selectedUserId!, reqId, comment);
  }

  /// Update requirement with attachments
  Future<void> updateRequirementAttachments(String reqId, List<String> attachments) async {
    if (_selectedUserId == null) return;
    await _firestore.updateRequirementAttachments(_selectedUserId!, reqId, attachments);
  }

  /// Create student-requested requirement
  Future<void> createStudentRequirement(String name, String type, {DateTime? dueDate}) async {
    if (_selectedUserId == null) return;
    await _firestore.createStudentRequirement(_selectedUserId!, name, type, dueDate: dueDate);
  }

  /// Submit requirement (mark as submitted with attachments)
  Future<void> submitRequirement(String reqId, List<String> attachments) async {
    if (_selectedUserId == null) return;
    await _firestore.updateRequirementAttachments(_selectedUserId!, reqId, attachments);
    await _firestore.updateRequirementStatus(_selectedUserId!, reqId, 'submitted');
  }

  // Update requirement (for submitted requirements)
  Future<void> updateRequirement(String reqId, List<String> attachments) async {
    if (_selectedUserId == null) return;
    await _firestore.updateRequirementAttachments(_selectedUserId!, reqId, attachments);
    _safeNotifyListeners();
  }

  // Delete requirement
  Future<void> deleteRequirement(String reqId) async {
    if (_selectedUserId == null) return;
    await _firestore.deleteRequirement(_selectedUserId!, reqId);
  }

  // Mark notification as shown
  Future<void> markNotificationShown(String reqId) async {
    if (_selectedUserId == null) return;
    await _firestore.markNotificationShown(_selectedUserId!, reqId);
  }

  /// Reset when admin deselects a user
  void clearRequirements() {
    _requirementsStream?.cancel();
    _requirements = [];
    _selectedUserId = null;
    _safeNotifyListeners();
  }

  // Safe way to notify listeners
  void _safeNotifyListeners() {
    if (!_isDisposed) {
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _isDisposed = true;
    _requirementsStream?.cancel();
    super.dispose();
  }
}
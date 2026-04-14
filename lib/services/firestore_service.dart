import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/user.dart' as app_model;
import '../models/requirement.dart';

class FirestoreService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  Future<void> createUser(String uid, String name, String email, String role) async {
    try {
      await _db.collection('users').doc(uid).set({
        'name': name,
        'email': email,
        'role': role,
        'createdAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      print('Error creating user: $e');
      rethrow;
    }
  }

  // NEW: Create student requirement with due date and priority
  Future<void> createStudentRequirementWithDueDate(
      String userId,
      String name,
      String type,
      DateTime studentDueDate,
      String priority,
      String? studentNote,
      ) async {
    try {
      final data = {
        'userId': userId,
        'name': name,
        'status': 'pending',
        'comments': [],
        'attachments': [],
        'type': 'student_requested',
        'requirementType': type,
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
        'notificationShown': false,

        // NEW: Add student-requested due date and priority fields
        'studentRequestedDueDate': Timestamp.fromDate(studentDueDate),
        'priority': priority,
        'isStudentInitiatedRequest': true,
      };

      // Add student note if provided
      if (studentNote != null && studentNote.isNotEmpty) {
        data['studentNote'] = studentNote;
      }

      await _db.collection('users').doc(userId).collection('requirements').add(data);
    } catch (e) {
      print('Error creating student requirement with due date: $e');
      rethrow;
    }
  }

  // Updated: Add dueDate parameter
  Future<void> createMultipleRequirements(String userId, List<String> requirementNames, {DateTime? dueDate}) async {
    try {
      final batch = _db.batch();

      for (final name in requirementNames) {
        final docRef = _db.collection('users').doc(userId).collection('requirements').doc();
        final data = {
          'userId': userId,
          'name': name,
          'status': 'pending',
          'comments': [],
          'attachments': [],
          'type': 'admin_created',
          'createdAt': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
          'notificationShown': false,
        };

        // Add dueDate if provided - use Timestamp
        if (dueDate != null) {
          data['dueDate'] = Timestamp.fromDate(dueDate);
        }

        batch.set(docRef, data);
      }

      await batch.commit();
    } catch (e) {
      print('Error creating multiple requirements: $e');
      rethrow;
    }
  }

  Future<app_model.User?> getUser(String uid) async {
    try {
      final doc = await _db.collection('users').doc(uid).get();
      if (doc.exists) {
        return app_model.User.fromMap(doc.data() as Map<String, dynamic>, doc.id);
      }
      return null;
    } catch (e) {
      print('Error getting user: $e');
      return null;
    }
  }

  Stream<List<app_model.User>> getAllUsers() {
    try {
      return _db.collection('users').snapshots().map(
            (snapshot) => snapshot.docs
            .map((doc) => app_model.User.fromMap(doc.data() as Map<String, dynamic>, doc.id))
            .toList(),
      ).handleError((error) {
        print('Error in getAllUsers stream: $error');
        return <app_model.User>[];
      });
    } catch (e) {
      print('Error creating getAllUsers stream: $e');
      return Stream.value(<app_model.User>[]);
    }
  }

  Stream<List<Requirement>> getRequirements(String userId) {
    try {
      return _db
          .collection('users')
          .doc(userId)
          .collection('requirements')
          .orderBy('createdAt', descending: true)
          .snapshots()
          .map(
            (snapshot) => snapshot.docs
            .map((doc) => Requirement.fromMap(doc.data() as Map<String, dynamic>, doc.id))
            .toList(),
      ).handleError((error) {
        print('Error in getRequirements stream: $error');
        return <Requirement>[];
      });
    } catch (e) {
      print('Error creating getRequirements stream: $e');
      return Stream.value(<Requirement>[]);
    }
  }

  // Updated: Add dueDate parameter
  Future<void> createRequirement(String userId, String name, {DateTime? dueDate}) async {
    try {
      final data = {
        'userId': userId,
        'name': name,
        'status': 'pending',
        'comments': [],
        'attachments': [],
        'type': 'admin_created',
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
        'notificationShown': false,
      };

      // Add dueDate if provided - use Timestamp
      if (dueDate != null) {
        data['dueDate'] = Timestamp.fromDate(dueDate);
      }

      await _db.collection('users').doc(userId).collection('requirements').add(data);
    } catch (e) {
      print('Error creating requirement: $e');
      rethrow;
    }
  }

  // Updated: Add dueDate parameter
  Future<void> createStudentRequirement(String userId, String name, String type, {DateTime? dueDate}) async {
    try {
      final data = {
        'userId': userId,
        'name': name,
        'status': 'pending',
        'comments': [],
        'attachments': [],
        'type': 'student_requested',
        'requirementType': type,
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
        'notificationShown': false,
      };

      // Add dueDate if provided - use Timestamp
      if (dueDate != null) {
        data['dueDate'] = Timestamp.fromDate(dueDate);
      }

      await _db.collection('users').doc(userId).collection('requirements').add(data);
    } catch (e) {
      print('Error creating student requirement: $e');
      rethrow;
    }
  }

  Future<void> updateRequirementName(String userId, String reqId, String newName) async {
    try {
      await _db
          .collection('users')
          .doc(userId)
          .collection('requirements')
          .doc(reqId)
          .update({
        'name': newName,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      print('Error updating requirement name: $e');
      rethrow;
    }
  }

  // FIXED: Allow null dueDate to clear the due date
  Future<void> updateRequirementDueDate(String userId, String reqId, DateTime? dueDate) async {
    try {
      if (dueDate != null) {
        // Update with due date using Timestamp
        await _db
            .collection('users')
            .doc(userId)
            .collection('requirements')
            .doc(reqId)
            .update({
          'dueDate': Timestamp.fromDate(dueDate),
          'updatedAt': FieldValue.serverTimestamp(),
        });
      } else {
        // Remove due date using FieldValue.delete()
        await _db
            .collection('users')
            .doc(userId)
            .collection('requirements')
            .doc(reqId)
            .update({
          'dueDate': FieldValue.delete(),
          'updatedAt': FieldValue.serverTimestamp(),
        });
      }
    } catch (e) {
      print('Error updating requirement due date: $e');
      rethrow;
    }
  }

  Future<void> updateRequirementStatus(String userId, String reqId, String status) async {
    try {
      final docRef = _db.collection('users').doc(userId).collection('requirements').doc(reqId);

      // Check if document exists before updating
      final docSnapshot = await docRef.get();
      if (!docSnapshot.exists) {
        throw Exception('Document not found: requirements/$reqId for user $userId');
      }

      await docRef.update({
        'status': status,
        'updatedAt': FieldValue.serverTimestamp(),
        'notificationShown': false, // Reset notification so user sees the approval
      });
    } catch (e) {
      print('Error updating requirement status: $e');
      rethrow;
    }
  }

  Future<void> updateRequirementAttachments(String userId, String reqId, List<String> attachments) async {
    try {
      await _db
          .collection('users')
          .doc(userId)
          .collection('requirements')
          .doc(reqId)
          .update({
        'attachments': attachments,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      print('Error updating requirement attachments: $e');
      rethrow;
    }
  }

  Future<void> addComment(String userId, String reqId, String comment) async {
    try {
      await _db
          .collection('users')
          .doc(userId)
          .collection('requirements')
          .doc(reqId)
          .update({
        'comments': FieldValue.arrayUnion([comment]),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      print('Error adding comment: $e');
      rethrow;
    }
  }

  Future<void> deleteRequirement(String userId, String reqId) async {
    try {
      await _db
          .collection('users')
          .doc(userId)
          .collection('requirements')
          .doc(reqId)
          .delete();
    } catch (e) {
      print('Error deleting requirement: $e');
      rethrow;
    }
  }

  Future<void> markNotificationShown(String userId, String reqId) async {
    try {
      await _db
          .collection('users')
          .doc(userId)
          .collection('requirements')
          .doc(reqId)
          .update({
        'notificationShown': true,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      print('Error marking notification as shown: $e');
      rethrow;
    }
  }

  Future<bool> checkEmailExists(String email) async {
    try {
      final query = await _db
          .collection('users')
          .where('email', isEqualTo: email.trim())
          .get();
      return query.docs.isNotEmpty;
    } catch (e) {
      print('Error checking email: $e');
      return false;
    }
  }
}
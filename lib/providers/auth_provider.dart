import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';
import '../services/firestore_service.dart';
import '../models/user.dart' as app_model;

class AuthProvider with ChangeNotifier {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirestoreService _firestore = FirestoreService();
  final GoogleSignIn _googleSignIn = GoogleSignIn();

  app_model.User? _currentUser;
  app_model.User? get currentUser => _currentUser;
  bool _isLoading = false;
  bool get isLoading => _isLoading;
  bool _isInitialized = false;

  AuthProvider() {
    _initializeAuth();
  }

  Future<void> _initializeAuth() async {
    // Listen to auth state changes
    _auth.authStateChanges().listen((firebaseUser) async {
      if (firebaseUser != null) {
        print('🔄 Firebase user detected: ${firebaseUser.email}');
        try {
          final user = await _firestore.getUser(firebaseUser.uid);
          if (user != null) {
            _currentUser = user;
            print('✅ User loaded from Firestore: ${user.email}, Role: ${user.role}');
          } else {
            print('❌ No user found in Firestore for UID: ${firebaseUser.uid}');
            _currentUser = null;
          }
        } catch (e) {
          print('❌ Error loading user from Firestore: $e');
          _currentUser = null;
        }
      } else {
        print('🔐 No Firebase user signed in');
        _currentUser = null;
      }
      _isInitialized = true;
      notifyListeners();
    });
  }

  Future<app_model.User?> signIn(String email, String password) async {
    try {
      _setLoading(true);
      print('🔄 Attempting login with email: $email');

      final cred = await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );

      print('✅ Firebase Auth successful for: ${cred.user!.email}');

      // Wait a moment for the auth state listener to trigger
      await Future.delayed(Duration(milliseconds: 500));

      _currentUser = await _firestore.getUser(cred.user!.uid);

      if (_currentUser == null) {
        print('❌ User not found in Firestore after login');
        throw Exception('User data not found. Please contact administrator.');
      }

      print('✅ Login successful: ${_currentUser!.email}, Role: ${_currentUser!.role}');
      _setLoading(false);
      return _currentUser;

    } on FirebaseAuthException catch (e) {
      _setLoading(false);
      String errorMessage = _getAuthErrorMessage(e.code);
      print('❌ Firebase Auth Error: $e');
      throw Exception(errorMessage);
    } catch (e) {
      _setLoading(false);
      print('❌ General Login Error: $e');
      throw Exception('Login failed: $e');
    }
  }

  Future<app_model.User?> signInWithGoogle() async {
  try {
    _setLoading(true);
    print('🔄 Attempting Google Sign-In');

    final GoogleSignIn googleSignIn = GoogleSignIn(
      clientId: '777784704271-e0o6rpq7bauvh3u9nt99t98duk468jr3.apps.googleusercontent.com',
      scopes: ['email', 'profile'],
    );
    
    final GoogleSignInAccount? googleUser = await googleSignIn.signIn();
    
    if (googleUser == null) {
      print('❌ Google Sign-In cancelled by user');
      _setLoading(false);
      return null;
    }

    print('✅ Google user: ${googleUser.email}');
    print('✅ Google display name: ${googleUser.displayName}');

    final GoogleSignInAuthentication googleAuth = await googleUser.authentication;

    final credential = GoogleAuthProvider.credential(
      accessToken: googleAuth.accessToken,
      idToken: googleAuth.idToken,
    );

    final UserCredential userCredential = await _auth.signInWithCredential(credential);
    final User? firebaseUser = userCredential.user;
    
    if (firebaseUser == null) {
      throw Exception('Failed to get Firebase user');
    }

    print('✅ Firebase Auth successful for: ${firebaseUser.email}');

    _currentUser = await _firestore.getUser(firebaseUser.uid);
    
    if (_currentUser == null) {
      print('🆕 New user detected, creating Firestore document...');
      
      String role = 'user';
      String displayName = googleUser.displayName ?? googleUser.email?.split('@').first ?? 'User';
      
      // Create user without photoUrl for now
      await _firestore.createUser(
        firebaseUser.uid,
        displayName,
        googleUser.email!,
        role,
        photoUrl: googleUser.photoUrl, 
      );
      
      _currentUser = await _firestore.getUser(firebaseUser.uid);
      print('✅ New user created in Firestore with role: $role');
    } else {
      print('✅ Existing user found in Firestore: ${_currentUser!.email}, Role: ${_currentUser!.role}');
    }

    _setLoading(false);
    return _currentUser;

  } catch (e) {
    _setLoading(false);
    print('❌ Google Sign-In Error: $e');
    throw Exception('Google Sign-In failed: ${e.toString()}');
  }
}

  Future<void> signUp(String email, String password, String name, String role) async {
    try {
      _setLoading(true);
      final cred = await _auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );

      await _firestore.createUser(cred.user!.uid, name, email.trim(), role);
      _currentUser = await _firestore.getUser(cred.user!.uid);
      _setLoading(false);

    } on FirebaseAuthException catch (e) {
      _setLoading(false);
      String errorMessage = _getAuthErrorMessage(e.code);
      throw Exception(errorMessage);
    } catch (e) {
      _setLoading(false);
      if (_auth.currentUser != null) {
        await _auth.currentUser!.delete();
      }
      throw Exception('Signup failed: $e');
    }
  }

  Future<void> signOut() async {
    try {
      _setLoading(true);
      await _googleSignIn.signOut(); // Also sign out from Google
      await _auth.signOut();
      _currentUser = null;
      _setLoading(false);
    } catch (e) {
      _setLoading(false);
      throw Exception('Logout failed: $e');
    }
  }

  bool get isAuthenticated {
    return _currentUser != null && _auth.currentUser != null;
  }

  String _getAuthErrorMessage(String code) {
    switch (code) {
      case 'email-already-in-use':
        return 'An account with this email already exists.';
      case 'invalid-email':
        return 'Invalid email address.';
      case 'operation-not-allowed':
        return 'Email/password accounts are not enabled.';
      case 'weak-password':
        return 'Password is too weak.';
      case 'user-not-found':
        return 'No user found with this email.';
      case 'wrong-password':
        return 'Incorrect password.';
      case 'user-disabled':
        return 'This account has been disabled.';
      default:
        return 'An error occurred. Please try again.';
    }
  }

  void _setLoading(bool loading) {
    _isLoading = loading;
    notifyListeners();
  }
}
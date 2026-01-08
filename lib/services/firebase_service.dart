
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firedart/firedart.dart' as fd;
import 'package:path_provider/path_provider.dart'; // For Hive token storage if needed, but firedart usually needs help with persistence

import '../firebase_options.dart';

// A wrapper user class to unify both
class AppUser {
  final String uid;
  final String? email;
  AppUser({required this.uid, this.email});
}

class HiveTokenStore extends fd.TokenStore {
  final Box _box;
  HiveTokenStore(this._box);

  @override
  fd.Token? read() {
    final map = _box.get('token');
    if (map != null) {
      return fd.Token.fromMap(Map<String, dynamic>.from(map));
    }
    return null;
  }

  @override
  void write(fd.Token? token) {
    if (token != null) {
      _box.put('token', token.toMap());
    }
  }

  @override
  void delete() {
    _box.delete('token');
  }
}

class FirebaseService {
  static final FirebaseService _instance = FirebaseService._internal();
  factory FirebaseService() => _instance;
  FirebaseService._internal();

  bool _initialized = false;
  bool get isLinux => !kIsWeb && Platform.isLinux;
  
  AppUser? _currentUser; // Synchronous cache
  AppUser? get currentUser => _currentUser;

  // --- Initialization ---

  Future<void> init() async {
    if (_initialized) return;

    if (isLinux) {
      // Initialize Firedart
      const apiKey = 'AIzaSyAJSS3-J3D15TCf1xfNdsxGGDd2B19myzk';
      const projectId = 'athletic-fiesta-2026';
      
      // Token persistence
      final box = await Hive.openBox('firedart_tokens');
      final store = HiveTokenStore(box);
      
      fd.FirebaseAuth.initialize(apiKey, store);
      fd.Firestore.initialize(projectId);
      
      // Initialize cache if signed in
      if (fd.FirebaseAuth.instance.isSignedIn) {
        try {
           final user = await fd.FirebaseAuth.instance.getUser();
           _currentUser = AppUser(uid: user.id, email: user.email);
        } catch (e) {
           // Token might be invalid
        }
      }
      debugPrint('FirebaseService: Initialized Firedart for Linux');
    } else {
      // Initialize official Firebase
      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      );
      _currentUser = _fromFirebaseUser(FirebaseAuth.instance.currentUser);
      
      FirebaseAuth.instance.userChanges().listen((user) {
         _currentUser = _fromFirebaseUser(user);
      });
      debugPrint('FirebaseService: Initialized official Firebase');
    }
    _initialized = true;
  }
  
  AppUser? _fromFirebaseUser(User? user) {
     return user != null ? AppUser(uid: user.uid, email: user.email) : null;
  }

  // --- Auth ---

  // Stream for auth state changes
  Stream<AppUser?> get authStateChanges {
    if (isLinux) {
      return fd.FirebaseAuth.instance.signInState.asyncMap((isSignedIn) async {
        if (isSignedIn) {
           try {
              final user = await fd.FirebaseAuth.instance.getUser();
              _currentUser = AppUser(uid: user.id, email: user.email);
              return _currentUser;
           } catch (e) {
              return null;
           }
        }
        _currentUser = null;
        return null;
      });
    } else {
      return FirebaseAuth.instance.authStateChanges().map((user) {
         _currentUser = _fromFirebaseUser(user);
         return _currentUser;
      });
    }
  }

  Future<String?> login(String email, String password) async {
    try {
      if (isLinux) {
        await fd.FirebaseAuth.instance.signIn(email, password);
        // explicit cache update relies on stream, or we force it here
      } else {
        await FirebaseAuth.instance.signInWithEmailAndPassword(email: email, password: password);
      }
      return null;
    } catch (e) {
      return e.toString();
    }
  }

  Future<String?> signUp(String email, String password) async {
    try {
      String uid;
      if (isLinux) {
         final user = await fd.FirebaseAuth.instance.signUp(email, password);
         uid = user.id;
         // _currentUser will be updated by stream
      } else {
         final cred = await FirebaseAuth.instance.createUserWithEmailAndPassword(email: email, password: password);
         if (cred.user == null) throw Exception('User creation failed');
         uid = cred.user!.uid;
      }
      
      // Create user doc
      await setUserDoc(uid, {'email': email, 'isApproved': false, 'createdAt': DateTime.now().toIso8601String()});
      
      return null;
    } catch (e) {
      return e.toString();
    }
  }

  Future<void> logout() async {
    if (isLinux) {
      fd.FirebaseAuth.instance.signOut();
    } else {
      await FirebaseAuth.instance.signOut();
    }
    _currentUser = null;
  }

  // --- Firestore ---

  Future<void> setUserDoc(String uid, Map<String, dynamic> data) async {
    if (isLinux) {
      await fd.Firestore.instance.collection('users').document(uid).set(data);
    } else {
      await FirebaseFirestore.instance.collection('users').doc(uid).set(data); 
    }
  }

  Stream<Map<String, dynamic>?> userDocStream(String uid) {
    if (isLinux) {
       return fd.Firestore.instance.collection('users').document(uid).stream.map((doc) {
          // Firedart doc.map handles the map. 
          return doc?.map;
       });
    } else {
       return FirebaseFirestore.instance.collection('users').doc(uid).snapshots().map((snap) {
         return snap.exists ? snap.data() : null;
       });
    }
  }

  Future<void> syncDoc(String uid, String collection, String docId, Map<String, dynamic>? data) async {
    if (isLinux) {
      final ref = fd.Firestore.instance.collection('users').document(uid).collection(collection).document(docId);
      if (data == null) {
        await ref.delete();
      } else {
        await ref.set(data);
      }
    } else {
      final ref = FirebaseFirestore.instance.collection('users').doc(uid).collection(collection).doc(docId);
       if (data == null) {
        await ref.delete();
      } else {
        await ref.set(data);
      }
    }
  }
  
  Future<List<Map<String, dynamic>>> getCollection(String uid, String collection) async {
    if (isLinux) {
      final docs = await fd.Firestore.instance.collection('users').document(uid).collection(collection).get();
      return docs.map((d) => d.map).toList();
    } else {
      final snap = await FirebaseFirestore.instance.collection('users').doc(uid).collection(collection).get();
      return snap.docs.map((d) => d.data()).toList();
    }
  }
  
  Stream<List<Map<String, dynamic>>> getAllUsersStream() {
    if (isLinux) {
      return fd.Firestore.instance.collection('users').stream.map((list) {
        list.sort((a, b) => (b.map['createdAt'] ?? '').compareTo(a.map['createdAt'] ?? ''));
        return list.map((d) => d.map..['id'] = d.id).toList();
      });
    } else {
      return FirebaseFirestore.instance.collection('users').orderBy('createdAt', descending: true).snapshots().map((snap) {
        return snap.docs.map((d) => d.data()..['id'] = d.id).toList();
      });
    }
  }
  
  Future<void> updateUserApproval(String uid, bool isApproved) async {
     if (isLinux) {
        await fd.Firestore.instance.collection('users').document(uid).update({'isApproved': isApproved});
     } else {
        await FirebaseFirestore.instance.collection('users').doc(uid).update({'isApproved': isApproved});
     }
  }
}

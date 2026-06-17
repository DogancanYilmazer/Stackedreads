import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import '../../../core/firebase/firebase_bootstrap.dart';
import '../../../core/storage/local_store.dart';

class AuthProvider extends ChangeNotifier {
  User? _user;
  bool _guestMode = false;
  bool _offlineMode = false;
  bool _loading = false;
  String? _error;
  StreamSubscription<bool>? _internetSubscription;
  StreamSubscription<User?>? _authSubscription;

  User? get user => _user;
  bool get isGuest => _guestMode;
  bool get isOffline => _offlineMode;
  bool get isLoading => _loading;
  String? get error => _error;
  bool get isSignedIn => _guestMode || _user != null;
  bool get isFirebaseAvailable => FirebaseBootstrap.isReady;

  void bootstrap() {
    _internetSubscription ??=
        FirebaseBootstrap.internetStatusChanges.listen(_handleInternetStatus);
    if (FirebaseBootstrap.isReady) {
      _authSubscription ??=
          FirebaseAuth.instance.authStateChanges().listen((user) {
        _user = user;
        if (user != null) {
          _guestMode = false;
          _offlineMode = false;
          LocalStore.instance.switchToUserMode();
        }
        notifyListeners();
      });
    }

    if (!FirebaseBootstrap.isOnline) {
      _offlineMode = true;
      _guestMode = true;
      LocalStore.instance.switchToGuestMode();
      notifyListeners();
      return;
    }

    if (!FirebaseBootstrap.isReady) {
      _guestMode = true;
      _offlineMode = false;
      LocalStore.instance.switchToGuestMode();
      notifyListeners();
      return;
    }
    _user = FirebaseAuth.instance.currentUser;
    if (_user != null) {
      _guestMode = false;
      _offlineMode = false;
      LocalStore.instance.switchToUserMode();
    } else {
      _guestMode = true;
      LocalStore.instance.switchToGuestMode();
    }
    notifyListeners();
  }

  @override
  void dispose() {
    _internetSubscription?.cancel();
    _authSubscription?.cancel();
    super.dispose();
  }

  Future<void> signIn(String email, String password) async {
    if (!_ensureFirebase()) return;
    await _run(() async {
      await FirebaseAuth.instance.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      _guestMode = false;
      _offlineMode = false;
      await LocalStore.instance.switchToUserMode();
    });
  }

  Future<void> register(String email, String password) async {
    if (!_ensureFirebase()) return;
    await _run(() async {
      await FirebaseAuth.instance.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      _guestMode = false;
      _offlineMode = false;
      await LocalStore.instance.switchToUserMode();
    });
  }

  Future<void> logout() async {
    if (FirebaseBootstrap.isReady) {
      await FirebaseAuth.instance.signOut();
    }
    _user = null;
    _guestMode = true;
    _offlineMode = !FirebaseBootstrap.isOnline;
    await LocalStore.instance.switchToGuestMode();
    notifyListeners();
  }

  void continueAsGuest() {
    _guestMode = true;
    _offlineMode = !FirebaseBootstrap.isOnline;
    _error = null;
    LocalStore.instance.switchToGuestMode();
    notifyListeners();
  }

  void _handleInternetStatus(bool isOnline) {
    _offlineMode = !isOnline;
    if (isOnline) {
      _error = null;
      if (_user != null) {
        LocalStore.instance.switchToUserMode();
      }
    } else if (_user == null) {
      _guestMode = true;
      LocalStore.instance.switchToGuestMode();
    }
    notifyListeners();
  }

  bool _ensureFirebase() {
    if (_offlineMode || !FirebaseBootstrap.isOnline) {
      _error = 'Internet bağlantısı yok. Önce çevrim dışı modu kapatıp yeniden deneyin.';
      notifyListeners();
      return false;
    }
    if (FirebaseBootstrap.isReady) return true;
    _error =
        'Firebase is not configured yet. Use guest mode or run flutterfire configure.';
    notifyListeners();
    return false;
  }

  Future<void> _run(Future<void> Function() action) async {
    _loading = true;
    _error = null;
    notifyListeners();
    try {
      await action();
    } on FirebaseAuthException catch (error) {
      _error = error.message ?? error.code;
    } catch (error) {
      _error = '$error';
    } finally {
      _loading = false;
      notifyListeners();
    }
  }
}

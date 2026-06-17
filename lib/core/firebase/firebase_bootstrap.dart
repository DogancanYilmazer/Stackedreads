import 'dart:async';

import 'package:dio/dio.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

class FirebaseBootstrap {
  FirebaseBootstrap._();

  static bool isReady = false;
  static bool isOnline = true;
  static Object? lastError;
  static const Duration internetCheckInterval = Duration(seconds: 5);

  static final StreamController<bool> _internetStatusController =
      StreamController<bool>.broadcast();

  static Stream<bool> get internetStatusChanges =>
      _internetStatusController.stream;

  static Timer? _internetCheckTimer;

  static Future<void> initialize() async {
    isOnline = await _checkInternetAccess();
    _internetStatusController.add(isOnline);
    _startInternetMonitoring();
    try {
      await Firebase.initializeApp();
      isReady = true;
    } catch (error) {
      isReady = false;
      lastError = error;
      debugPrint('Firebase not configured yet: $error');
    }
  }

  static void _startInternetMonitoring() {
    _internetCheckTimer?.cancel();
    _internetCheckTimer = Timer.periodic(internetCheckInterval, (_) async {
      final online = await _checkInternetAccess();
      if (online == isOnline) return;
      isOnline = online;
      _internetStatusController.add(isOnline);
    });
  }

  static Future<bool> _checkInternetAccess() async {
    try {
      final response = await Dio().get(
        'https://clients3.google.com/generate_204',
        options: Options(
          responseType: ResponseType.plain,
          followRedirects: false,
          receiveTimeout: const Duration(seconds: 4),
          sendTimeout: const Duration(seconds: 4),
          validateStatus: (status) => status != null && status < 500,
        ),
      );
      return response.statusCode != null && response.statusCode! < 400;
    } catch (error) {
      debugPrint('Internet check failed: $error');
      return false;
    }
  }
}

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

import 'app/stacked_reads_app.dart';
import 'core/firebase/firebase_bootstrap.dart';
import 'core/storage/local_store.dart';
import 'features/reminders/data/notification_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  try {
    await dotenv.load(fileName: '.env');
    debugPrint('[ENV] .env loaded successfully');
    debugPrint(
      '[ENV] GOOGLE_BOOKS_API_KEY present: ${dotenv.env.containsKey('GOOGLE_BOOKS_API_KEY') && dotenv.env['GOOGLE_BOOKS_API_KEY']!.trim().isNotEmpty}',
    );
  } catch (e) {
    debugPrint('[ENV] Failed to load .env: $e');
  }
  await LocalStore.instance.init();
  await NotificationService.instance.init();
  await FirebaseBootstrap.initialize();

  FlutterError.onError = (details) {
    FlutterError.presentError(details);
    debugPrint(details.exceptionAsString());
  };

  PlatformDispatcher.instance.onError = (error, stack) {
    debugPrint('Uncaught platform error: $error');
    return true;
  };

  runApp(const StackedReadsApp());
}

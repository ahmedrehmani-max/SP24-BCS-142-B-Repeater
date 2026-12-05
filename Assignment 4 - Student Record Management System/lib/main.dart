// CSC303 - Mobile Application Development
// Assignment No. 4 (CLO-3): Student Record Management System
//
// Offline-first: records are stored in a local SQLite database and
// synchronised with a Supabase cloud database in the background.

import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'screens/student_list_screen.dart';
import 'services/remote_api.dart';
import 'state/student_controller.dart';
import 'sync/sync_engine.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // sqflite ships with Android/iOS only, so desktop runs use the FFI backend.
  if (!kIsWeb && (Platform.isLinux || Platform.isWindows || Platform.isMacOS)) {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  }

  // The cloud is optional: if Supabase cannot be reached at startup the app
  // still opens and works against the local database.
  try {
    await RemoteApi.init();
  } catch (error) {
    debugPrint('Supabase unavailable at startup: $error');
  }

  final students = StudentController();
  await students.load();
  unawaited(SyncEngine.instance.start());

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider<StudentController>.value(value: students),
        ChangeNotifierProvider<SyncEngine>.value(value: SyncEngine.instance),
      ],
      child: const StudentRecordsApp(),
    ),
  );
}

class StudentRecordsApp extends StatelessWidget {
  const StudentRecordsApp({super.key});

  @override
  Widget build(BuildContext context) {
    final scheme = ColorScheme.fromSeed(seedColor: const Color(0xFF4F46E5));

    return MaterialApp(
      title: 'Student Records',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: scheme,
        scaffoldBackgroundColor: const Color(0xFFF6F7FB),
        appBarTheme: AppBarTheme(
          backgroundColor: scheme.primary,
          foregroundColor: scheme.onPrimary,
          elevation: 0,
        ),
        cardTheme: const CardThemeData(
          elevation: 1,
          margin: EdgeInsets.symmetric(horizontal: 12, vertical: 5),
        ),
        inputDecorationTheme: const InputDecorationTheme(
          filled: true,
          fillColor: Colors.white,
          border: OutlineInputBorder(),
        ),
      ),
      home: const StudentListScreen(),
    );
  }
}

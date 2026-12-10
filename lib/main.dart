import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app/app.dart';
import 'core/data/providers.dart';
import 'firebase_options.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  var firebaseReady = false;
  String? firebaseError;
  try {
    await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
    firebaseReady = true;
  } catch (e) {
    // Live mode then explains why it is off; the simulation still works.
    firebaseError = e is FirebaseException ? (e.message ?? e.code) : e.toString();
  }
  runApp(ProviderScope(
    // No silent automatic retries: errors are shown with a "Try again" button.
    retry: (_, _) => null,
    overrides: [
      firebaseReadyProvider.overrideWithValue(firebaseReady),
      firebaseErrorProvider.overrideWithValue(firebaseError),
    ],
    child: const EcoxApp(),
  ));
}

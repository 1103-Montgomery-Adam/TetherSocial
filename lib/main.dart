import 'package:flutter/material.dart';
//import'services/CloudflareKeyService.dart';
import 'package:firebase_core/firebase_core.dart';
import 'firebase_options.dart';
import 'package:tether_social/services/AuthService.dart';
import 'package:tether_social/views/LoginView.dart';
import 'package:tether_social/views/MainView.dart';
import 'package:tether_social/theme/TetherTheme.dart';

//Use "flutter run -d chrome" to run this current code

final AuthService auth = AuthService();

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  runApp(
    MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Tether',
      theme: TetherTheme.dark,
      // Logged out -> LoginView. Logged in -> MainView (the explore page).
      home: ListenableBuilder(
        listenable: auth,
        builder: (context, child) => auth.currentUser == null
            ? LoginView(key: const ValueKey('login'), auth: auth)
            : MainView(key: const ValueKey('main'), auth: auth),
      ),
    ),
  );
}
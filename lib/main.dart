import 'package:flutter/material.dart';
//import'services/CloudflareKeyService.dart';
import 'package:firebase_core/firebase_core.dart';
import 'firebase_options.dart';
import 'package:tether_social/services/AuthService.dart';
import 'package:tether_social/views/LoginView.dart';

//Use "flutter run -d chrome" to run this current code

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
    // Initialize the app with the audio demo view
    runApp(
       MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color.fromARGB(255, 0, 13, 255)),
      ),
      title: 'Tether',
      home: LoginView(auth: AuthService()),
    ),
  );
}
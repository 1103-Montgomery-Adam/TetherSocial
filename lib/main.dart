import 'package:flutter/material.dart';
//import'services/CloudflareKeyService.dart';
import 'package:firebase_core/firebase_core.dart';
import 'firebase_options.dart';
import 'package:tether_social/services/DemoAudioService.dart';
import 'package:tether_social/viewmodels/AudioDemoViewModel.dart';
import 'package:tether_social/views/AudioDemoView.dart';
import 'package:tether_social/views/MainView.dart';
import 'package:tether_social/theme/TetherTheme.dart';

//Use "flutter run -d chrome" to run this current code

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
    // Initialize the app with the audio demo view
    runApp(
       MaterialApp(
      title: 'Tether',
      theme: TetherTheme.dark,
      home: MainView(), //AudioDemoView(viewModel: AudioDemoViewModel(DemoAudioService())),
    ),
  );
}
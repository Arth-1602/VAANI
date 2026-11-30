import 'package:flutter/material.dart';

import 'screens/home_screen.dart';
import 'services/api_client.dart';
import 'services/speech_recognition_service.dart';
import 'services/tts_service.dart';
import 'services/vaani_app_state.dart';
import 'utils/constants.dart';
import 'utils/theme.dart';

void main() {
  runApp(VaaniApp());
}

class VaaniApp extends StatelessWidget {
  VaaniApp({
    super.key,
    VaaniAppState? appState,
    this.speechService,
    this.ttsService,
    this.apiClient,
  }) : _appState = appState ?? VaaniAppState();

  final VaaniAppState _appState;
  final SpeechRecognitionService? speechService;
  final TtsService? ttsService;
  final ApiClient? apiClient;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: AppConstants.appName,
      debugShowCheckedModeBanner: false,
      theme: VaaniTheme.light(),
      home: HomeScreen(
        appState: _appState,
        speechService: speechService,
        ttsService: ttsService,
        apiClient: apiClient,
      ),
    );
  }
}

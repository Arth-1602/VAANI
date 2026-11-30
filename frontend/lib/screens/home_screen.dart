import 'package:flutter/material.dart';

import '../services/api_client.dart';
import '../services/speech_recognition_service.dart';
import '../services/tts_service.dart';
import '../services/vaani_app_state.dart';
import '../utils/constants.dart';
import '../widgets/status_pill.dart';
import '../widgets/vaani_header.dart';
import 'conversation_screen.dart';
import 'object_recognition_screen.dart';
import 'settings_screen.dart';

enum _BackendHealth { checking, connected, unreachable }

class HomeScreen extends StatefulWidget {
  const HomeScreen({
    super.key,
    required this.appState,
    this.speechService,
    this.ttsService,
    this.apiClient,
    this.checkBackendOnInit = true,
  });

  final VaaniAppState appState;
  final SpeechRecognitionService? speechService;
  final TtsService? ttsService;
  final ApiClient? apiClient;
  final bool checkBackendOnInit;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late final ApiClient _apiClient;
  _BackendHealth _health = _BackendHealth.checking;
  String? _healthDetail;

  @override
  void initState() {
    super.initState();
    _apiClient = widget.apiClient ??
        ApiClient(baseUrl: widget.appState.backendUrl);
    if (widget.checkBackendOnInit) {
      _checkBackendHealth();
    } else {
      _health = _BackendHealth.unreachable;
    }
  }

  Future<void> _checkBackendHealth() async {
    setState(() {
      _health = _BackendHealth.checking;
      _healthDetail = null;
    });
    _apiClient.updateBaseUrl(widget.appState.backendUrl);
    try {
      final data = await _apiClient.checkHealth();
      if (!mounted) return;
      final langs = (data['supported_languages'] as List?)?.join(', ') ?? 'hi, en';
      setState(() {
        _health = _BackendHealth.connected;
        _healthDetail = 'Connected (${_apiClient.baseUrl}) • Languages: $langs';
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _health = _BackendHealth.unreachable;
        _healthDetail =
            'Backend unreachable at ${_apiClient.baseUrl}. Start FastAPI or update URL in Settings.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return ListenableBuilder(
      listenable: widget.appState,
      builder: (context, _) {
        final pairText =
            '${widget.appState.personALanguage.displayName} ↔ ${widget.appState.personBLanguage.displayName}';

        final StatusPill healthPill;
        switch (_health) {
          case _BackendHealth.checking:
            healthPill = const StatusPill(
              label: 'Checking backend...',
              icon: Icons.sync_rounded,
            );
          case _BackendHealth.connected:
            healthPill = StatusPill(
              label: 'Backend: Connected',
              icon: Icons.check_circle_outline,
              foregroundColor: theme.colorScheme.secondary,
              backgroundColor:
                  theme.colorScheme.secondary.withValues(alpha: 0.1),
            );
          case _BackendHealth.unreachable:
            healthPill = StatusPill(
              label: 'Backend: Offline',
              icon: Icons.cloud_off_rounded,
              foregroundColor: theme.colorScheme.error,
              backgroundColor: theme.colorScheme.error.withValues(alpha: 0.1),
            );
        }

        return Scaffold(
          appBar: AppBar(
            title: const Text(AppConstants.appName),
            actions: [
              IconButton(
                tooltip: 'Settings',
                icon: const Icon(Icons.settings_outlined),
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) =>
                          SettingsScreen(appState: widget.appState),
                    ),
                  );
                },
              ),
            ],
          ),
          body: SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const VaaniHeader(),
                  const SizedBox(height: 16),
                  Text(
                    'An audio-first multilingual assistant for natural turn-based '
                    'spoken conversations and camera-based object recognition.',
                    style: theme.textTheme.bodyLarge?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                      height: 1.45,
                    ),
                  ),
                  const SizedBox(height: 20),
                  Card(
                    child: InkWell(
                      borderRadius: BorderRadius.circular(20),
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) =>
                                SettingsScreen(appState: widget.appState),
                          ),
                        );
                      },
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: theme.colorScheme.primary
                                    .withValues(alpha: 0.08),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Icon(
                                Icons.translate_rounded,
                                color: theme.colorScheme.primary,
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Active Language Pair',
                                    style: theme.textTheme.labelMedium?.copyWith(
                                      color: theme.colorScheme.onSurfaceVariant,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    pairText,
                                    style:
                                        theme.textTheme.titleMedium?.copyWith(
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            IconButton(
                              tooltip: 'Swap languages',
                              onPressed: widget.appState.swapLanguages,
                              icon: const Icon(Icons.swap_horiz_rounded),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  FilledButton.icon(
                    onPressed: () {
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => ConversationScreen(
                            appState: widget.appState,
                            speechService: widget.speechService,
                            ttsService: widget.ttsService,
                            apiClient: widget.apiClient,
                          ),
                        ),
                      );
                    },
                    icon: const Icon(Icons.mic_rounded),
                    label: const Text('Start Conversation'),
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    onPressed: () {
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => ObjectRecognitionScreen(
                            appState: widget.appState,
                          ),
                        ),
                      );
                    },
                    icon: const Icon(Icons.camera_alt_outlined),
                    label: const Text('Identify Object'),
                  ),
                  const SizedBox(height: 24),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Text(
                                'System Readiness',
                                style: theme.textTheme.titleSmall?.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const Spacer(),
                              healthPill,
                              const SizedBox(width: 4),
                              IconButton(
                                visualDensity: VisualDensity.compact,
                                tooltip: 'Refresh backend status',
                                onPressed: _checkBackendHealth,
                                icon: const Icon(Icons.refresh_rounded, size: 18),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Text(
                            _healthDetail ??
                                'Checking connection to ${_apiClient.baseUrl}...',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                              height: 1.4,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

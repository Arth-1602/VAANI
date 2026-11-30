import 'package:flutter/material.dart';

import '../models/object_result.dart';
import '../services/vaani_app_state.dart';
import '../utils/theme.dart';
import '../widgets/status_pill.dart';

class ObjectRecognitionScreen extends StatefulWidget {
  const ObjectRecognitionScreen({super.key, required this.appState});

  final VaaniAppState appState;

  @override
  State<ObjectRecognitionScreen> createState() =>
      _ObjectRecognitionScreenState();
}

class _ObjectRecognitionScreenState extends State<ObjectRecognitionScreen> {
  ObjectIdentificationResult _result = const ObjectIdentificationResult();

  void _captureImage() {
    setState(() {
      _result = const ObjectIdentificationResult(
        isCaptured: true,
        isConnected: false,
      );
    });
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Camera & Vision AI not connected yet'),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  void _speakObjectName() {
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Speak-name TTS not connected yet'),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Identify Object'),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Card(
                child: Container(
                  height: 220,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.surfaceContainerHighest
                        .withValues(alpha: 0.45),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        _result.isCaptured
                            ? Icons.image_outlined
                            : Icons.photo_camera_outlined,
                        size: 48,
                        color: theme.colorScheme.primary,
                      ),
                      const SizedBox(height: 10),
                      Text(
                        _result.isCaptured
                            ? 'Image Preview Placeholder'
                            : 'Camera Preview',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 6),
                      const StatusPill(
                        label: 'Camera & Vision AI: Not connected',
                        icon: Icons.link_off_rounded,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: _captureImage,
                      icon: const Icon(Icons.camera_alt_rounded),
                      label: const Text('Capture Image'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  OutlinedButton.icon(
                    onPressed: _speakObjectName,
                    icon: const Icon(Icons.volume_up_rounded),
                    label: const Text('Speak'),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(
                            'Identified Object',
                            style: theme.textTheme.labelLarge?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                          const Spacer(),
                          const StatusPill(
                            label: 'Not connected',
                            icon: Icons.info_outline_rounded,
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        _result.commonName ?? 'No object identified yet',
                        style: theme.textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const Divider(height: 24),
                      Text(
                        'Common & Regional Names',
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 8),
                      if (_result.regionalNames.isEmpty)
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: VaaniTheme.warningAmber
                                .withValues(alpha: 0.08),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Icon(
                                Icons.verified_user_outlined,
                                size: 18,
                                color: VaaniTheme.warningAmber,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  'Regional names are only displayed when verified. '
                                  'Uncertain or unverified regional names will be '
                                  'clearly marked.',
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: theme.colorScheme.onSurface,
                                    height: 1.4,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        )
                      else
                        ..._result.regionalNames.map(
                          (entry) => Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    '${entry.languageName}: ${entry.name}',
                                    style: theme.textTheme.bodyLarge,
                                  ),
                                ),
                                StatusPill(
                                  label: entry.isVerified
                                      ? 'Verified'
                                      : 'Uncertain',
                                  icon: entry.isVerified
                                      ? Icons.check_circle_outline
                                      : Icons.warning_amber_rounded,
                                  foregroundColor: entry.isVerified
                                      ? VaaniTheme.accentTeal
                                      : VaaniTheme.warningAmber,
                                ),
                              ],
                            ),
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
  }
}


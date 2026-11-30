import 'package:flutter/material.dart';

import '../models/language_spec.dart';
import '../services/vaani_app_state.dart';
import '../utils/constants.dart';
import '../widgets/status_pill.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key, required this.appState});

  final VaaniAppState appState;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return ListenableBuilder(
      listenable: appState,
      builder: (context, _) {
        return Scaffold(
          appBar: AppBar(
            title: const Text('Settings'),
          ),
          body: SafeArea(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
              children: [
                Text(
                  'Language Preferences',
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: theme.colorScheme.primary,
                  ),
                ),
                const SizedBox(height: 10),
                Card(
                  child: Column(
                    children: [
                      ListTile(
                        title: const Text('Person A Default Language'),
                        trailing: DropdownButton<String>(
                          underline: const SizedBox.shrink(),
                          value: appState.personALanguage.code,
                          items: LanguageSpec.mvpLanguages
                              .map(
                                (l) => DropdownMenuItem<String>(
                                  value: l.code,
                                  child: Text(l.displayName),
                                ),
                              )
                              .toList(),
                          onChanged: (code) {
                            if (code == null) return;
                            final match = LanguageSpec.mvpLanguages
                                .firstWhere((l) => l.code == code);
                            appState.setPersonALanguage(match);
                          },
                        ),
                      ),
                      const Divider(height: 1),
                      ListTile(
                        title: const Text('Person B Default Language'),
                        trailing: DropdownButton<String>(
                          underline: const SizedBox.shrink(),
                          value: appState.personBLanguage.code,
                          items: LanguageSpec.mvpLanguages
                              .map(
                                (l) => DropdownMenuItem<String>(
                                  value: l.code,
                                  child: Text(l.displayName),
                                ),
                              )
                              .toList(),
                          onChanged: (code) {
                            if (code == null) return;
                            final match = LanguageSpec.mvpLanguages
                                .firstWhere((l) => l.code == code);
                            appState.setPersonBLanguage(match);
                          },
                        ),
                      ),
                      const Divider(height: 1),
                      Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Text(
                                  'Additional Indian Languages',
                                  style: theme.textTheme.bodyMedium?.copyWith(
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                const Spacer(),
                                const StatusPill(label: 'Coming soon'),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Wrap(
                              spacing: 8,
                              runSpacing: 6,
                              children: LanguageSpec.upcomingLanguages
                                  .map(
                                    (l) => Chip(
                                      label: Text('${l.displayName} (${l.nativeName})'),
                                      visualDensity: VisualDensity.compact,
                                    ),
                                  )
                                  .toList(),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                Text(
                  'Audio Playback Preferences',
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: theme.colorScheme.primary,
                  ),
                ),
                const SizedBox(height: 10),
                Card(
                  child: Column(
                    children: [
                      SwitchListTile(
                        title: const Text('Auto-play translated audio'),
                        subtitle: const Text(
                          'Speak translations aloud after each turn',
                        ),
                        value: appState.autoPlayAudio,
                        onChanged: appState.setAutoPlayAudio,
                      ),
                      const Divider(height: 1),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                const Text('Speech Rate'),
                                Text(
                                  '${appState.speechRate.toStringAsFixed(2)}x',
                                  style: theme.textTheme.labelLarge,
                                ),
                              ],
                            ),
                            Slider(
                              value: appState.speechRate,
                              min: 0.75,
                              max: 1.5,
                              divisions: 3,
                              label: '${appState.speechRate.toStringAsFixed(2)}x',
                              onChanged: appState.setSpeechRate,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                Text(
                  'Backend Connection',
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: theme.colorScheme.primary,
                  ),
                ),
                const SizedBox(height: 10),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: TextFormField(
                      initialValue: appState.backendUrl,
                      decoration: const InputDecoration(
                        labelText: 'VAANI Backend URL',
                        hintText: 'http://127.0.0.1:8000',
                        border: OutlineInputBorder(),
                      ),
                      keyboardType: TextInputType.url,
                      onFieldSubmitted: appState.setBackendUrl,
                      onChanged: appState.setBackendUrl,
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                Text(
                  'About VAANI',
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: theme.colorScheme.primary,
                  ),
                ),
                const SizedBox(height: 10),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${AppConstants.appName} — ${AppConstants.tagline}',
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Version 0.1.0 (MVP Scaffold)\n'
                          'Built with Flutter and FastAPI using free and '
                          'open-source technologies.',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                            height: 1.45,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}


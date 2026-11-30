import 'package:flutter/material.dart';

import '../models/language_spec.dart';
import '../utils/constants.dart';
import '../widgets/vaani_header.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(AppConstants.appName),
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const VaaniHeader(),
            const SizedBox(height: 24),
            Card(
              child: ListTile(
                leading: const Icon(Icons.mic),
                title: const Text('Two-Way Spoken Translation'),
                subtitle: Text(
                  'Supported MVP languages: '
                  '${LanguageSpec.mvpLanguages.map((l) => l.displayName).join(' ↔ ')}',
                ),
              ),
            ),
            const SizedBox(height: 12),
            const Card(
              child: ListTile(
                leading: Icon(Icons.camera_alt),
                title: Text('Camera Object Recognition'),
                subtitle: Text('Common & verified regional names (Coming next)'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}


import 'package:flutter/material.dart';

import '../models/language_spec.dart';

class LanguagePairBar extends StatelessWidget {
  const LanguagePairBar({
    super.key,
    required this.personALanguage,
    required this.personBLanguage,
    required this.onPersonAChanged,
    required this.onPersonBChanged,
    required this.onSwap,
  });

  final LanguageSpec personALanguage;
  final LanguageSpec personBLanguage;
  final ValueChanged<LanguageSpec> onPersonAChanged;
  final ValueChanged<LanguageSpec> onPersonBChanged;
  final VoidCallback onSwap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        child: Row(
          children: [
            Expanded(
              child: _LanguageDropdown(
                label: 'Person A',
                selected: personALanguage,
                onChanged: onPersonAChanged,
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6),
              child: IconButton.filledTonal(
                tooltip: 'Swap languages',
                onPressed: onSwap,
                icon: Icon(
                  Icons.swap_horiz_rounded,
                  color: theme.colorScheme.primary,
                ),
              ),
            ),
            Expanded(
              child: _LanguageDropdown(
                label: 'Person B',
                selected: personBLanguage,
                onChanged: onPersonBChanged,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LanguageDropdown extends StatelessWidget {
  const _LanguageDropdown({
    required this.label,
    required this.selected,
    required this.onChanged,
  });

  final String label;
  final LanguageSpec selected;
  final ValueChanged<LanguageSpec> onChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: theme.textTheme.labelSmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        DropdownButtonHideUnderline(
          child: DropdownButton<String>(
            isExpanded: true,
            value: selected.code,
            items: LanguageSpec.mvpLanguages
                .map(
                  (lang) => DropdownMenuItem<String>(
                    value: lang.code,
                    child: Text(
                      '${lang.displayName} (${lang.nativeName})',
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                )
                .toList(),
            onChanged: (code) {
              if (code == null) return;
              final match = LanguageSpec.mvpLanguages.firstWhere(
                (lang) => lang.code == code,
              );
              onChanged(match);
            },
          ),
        ),
      ],
    );
  }
}


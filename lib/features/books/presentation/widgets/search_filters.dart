import 'package:flutter/material.dart';

import '../../../../app/localization/app_strings.dart';
import '../../../../shared/widgets/glass_panel.dart';

class SearchFilters extends StatelessWidget {
  const SearchFilters({
    super.key,
    this.yearFilter,
    this.langFilter,
    this.categoryFilter,
    required this.onChanged,
    required this.onClear,
  });

  final String? yearFilter;
  final String? langFilter;
  final String? categoryFilter;
  final void Function(String? year, String? lang, String? category) onChanged;
  final VoidCallback onClear;

  bool get _hasFilters =>
      (yearFilter?.isNotEmpty ?? false) ||
      (langFilter?.isNotEmpty ?? false) ||
      (categoryFilter?.isNotEmpty ?? false);

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final scheme = Theme.of(context).colorScheme;

    return GlassPanel(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.tune_rounded, size: 18, color: scheme.primary),
              const SizedBox(width: 8),
              Text(
                s.t('filterCategory'),
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w900,
                ),
              ),
              const Spacer(),
              if (_hasFilters)
                TextButton(
                  onPressed: onClear,
                  child: Text(s.t('clearFilters')),
                ),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              SizedBox(
                width: 100,
                child: TextField(
                  controller: TextEditingController(text: yearFilter ?? ''),
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    labelText: s.t('filterYear'),
                    isDense: true,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                  ),
                  onChanged: (value) => onChanged(
                    value.trim().isEmpty ? null : value.trim(),
                    langFilter,
                    categoryFilter,
                  ),
                ),
              ),
              SizedBox(
                width: 100,
                child: TextField(
                  controller: TextEditingController(text: langFilter ?? ''),
                  decoration: InputDecoration(
                    labelText: s.t('filterLanguage'),
                    isDense: true,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                  ),
                  onChanged: (value) => onChanged(
                    yearFilter,
                    value.trim().isEmpty ? null : value.trim(),
                    categoryFilter,
                  ),
                ),
              ),
              SizedBox(
                width: 140,
                child: TextField(
                  controller: TextEditingController(text: categoryFilter ?? ''),
                  decoration: InputDecoration(
                    labelText: s.t('filterCategory'),
                    isDense: true,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                  ),
                  onChanged: (value) => onChanged(
                    yearFilter,
                    langFilter,
                    value.trim().isEmpty ? null : value.trim(),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

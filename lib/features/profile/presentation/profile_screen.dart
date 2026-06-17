import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../app/localization/app_strings.dart';
import '../../../shared/widgets/glass_panel.dart';
import '../../../shared/widgets/holo_surface.dart';
import '../../auth/presentation/auth_provider.dart';
import '../../goals/presentation/goal_provider.dart';
import '../../reminders/data/notification_service.dart';
import '../../settings/presentation/settings_provider.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final auth = context.watch<AuthProvider>();
    final settings = context.watch<SettingsProvider>();
    final goal = context.watch<GoalProvider>().goal;
    final theme = Theme.of(context);

    return HoloSurface(
      child: ListView(
        physics: const BouncingScrollPhysics(),
        children: [
          Text(
            s.t('profile'),
            style: theme.textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 14),
          GlassPanel(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    CircleAvatar(
                      radius: 26,
                      backgroundColor: theme.colorScheme.primaryContainer,
                      foregroundColor: theme.colorScheme.onPrimaryContainer,
                      child: const Icon(Icons.person_outline),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            auth.user?.email ??
                                (auth.isGuest ? s.t('guestReader') : s.t('reader')),
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    Chip(
                      label: Text(
                        settings.compactUi
                            ? s.t('compactLayout')
                            : s.t('spaciousLayout'),
                      ),
                    ),
                    Chip(
                      label: Text(
                        '${s.t('heroBanner')}: ${settings.showHeroBanner ? s.t('enabled') : s.t('hidden')}',
                      ),
                    ),
                    Chip(label: Text(settings.accentKey.toUpperCase())),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          GlassPanel(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  s.t('customizeUi'),
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 8),
                Text(s.t('language')),
                const SizedBox(height: 8),
                SegmentedButton<String>(
                  segments: const [
                    ButtonSegment(value: 'tr', label: Text('TR')),
                    ButtonSegment(value: 'en', label: Text('EN')),
                  ],
                  selected: {settings.localeCode},
                  onSelectionChanged: (value) =>
                      context.read<SettingsProvider>().setLocale(value.first),
                ),
                const SizedBox(height: 16),
                Text(
                  s.t('theme'),
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 8),
                SegmentedButton<ThemeMode>(
                  segments: [
                    ButtonSegment(
                      value: ThemeMode.dark,
                      label: Text(s.t('darkMode')),
                    ),
                    ButtonSegment(
                      value: ThemeMode.light,
                      label: Text(s.t('lightMode')),
                    ),
                    ButtonSegment(
                      value: ThemeMode.system,
                      label: Text(s.t('systemMode')),
                    ),
                  ],
                  selected: {settings.themeMode},
                  onSelectionChanged: (value) => context
                      .read<SettingsProvider>()
                      .setThemeMode(value.first),
                ),
                const SizedBox(height: 18),
                Text(s.t('accent')),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: SettingsProvider.accentOptions.entries
                      .map(
                        (entry) => ChoiceChip(
                          label: Text(entry.key.toUpperCase()),
                          selected: settings.accentKey == entry.key,
                          avatar: CircleAvatar(
                            backgroundColor: entry.value,
                            radius: 7,
                          ),
                          onSelected: (_) => context
                              .read<SettingsProvider>()
                              .setAccentKey(entry.key),
                        ),
                      )
                      .toList(),
                ),
                const SizedBox(height: 18),
                Text(s.t('layoutDensity')),
                const SizedBox(height: 8),
                SegmentedButton<bool>(
                  segments: [
                    ButtonSegment(
                      value: false,
                      label: Text(s.t('spaciousLayout')),
                    ),
                    ButtonSegment(
                      value: true,
                      label: Text(s.t('compactLayout')),
                    ),
                  ],
                  selected: {settings.compactUi},
                  onSelectionChanged: (value) => context
                      .read<SettingsProvider>()
                      .setCompactUi(value.first),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(s.t('heroBanner')),
                  subtitle: Text(
                    settings.showHeroBanner ? s.t('enabled') : s.t('hidden'),
                  ),
                  value: settings.showHeroBanner,
                  onChanged: (value) =>
                      context.read<SettingsProvider>().setShowHeroBanner(value),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(s.t('viewMode')),
                  subtitle: Text(
                    settings.gridView ? s.t('gridMode') : s.t('listMode'),
                  ),
                  value: settings.gridView,
                  onChanged: (value) =>
                      context.read<SettingsProvider>().setGridView(value),
                ),
                const SizedBox(height: 10),
                Text(
                  '${s.t('textSize')}: ${settings.readerFontSize.toStringAsFixed(0)}',
                ),
                Slider(
                  min: 14,
                  max: 24,
                  divisions: 10,
                  value: settings.readerFontSize.clamp(14, 24).toDouble(),
                  onChanged: (value) =>
                      context.read<SettingsProvider>().setReaderFontSize(value),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          _GoalEditor(
            yearly: goal.yearlyBookTarget,
            monthly: goal.monthlyBookTarget,
            daily: goal.dailyPageTarget,
          ),
          const SizedBox(height: 14),
          GlassPanel(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('${s.t('dailyTarget')}: ${goal.dailyPageTarget} ${s.t('pages')}'),
                const SizedBox(height: 10),
                FilledButton.tonalIcon(
                  onPressed: () =>
                      NotificationService.instance.showReadingReminderNow(
                        title: s.t('appName'),
                        body:
                            '${s.t('readingReminderBody')} - ${goal.dailyPageTarget} ${s.t('pages')}',
                      ),
                  icon: const Icon(Icons.notifications_active_outlined),
                  label: Text(s.t('reminderPreview')),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          FilledButton.icon(
            onPressed: () async {
              await context.read<AuthProvider>().logout();
              if (context.mounted) context.go('/login');
            },
            icon: const Icon(Icons.logout),
            label: Text(s.t('logout')),
          ),
        ],
      ),
    );
  }
}

class _GoalEditor extends StatefulWidget {
  const _GoalEditor({
    required this.yearly,
    required this.monthly,
    required this.daily,
  });

  final int yearly;
  final int monthly;
  final int daily;

  @override
  State<_GoalEditor> createState() => _GoalEditorState();
}

class _GoalEditorState extends State<_GoalEditor> {
  late final TextEditingController _yearlyController;
  late final TextEditingController _monthlyController;
  late final TextEditingController _dailyController;

  @override
  void initState() {
    super.initState();
    _yearlyController = TextEditingController(text: '${widget.yearly}');
    _monthlyController = TextEditingController(text: '${widget.monthly}');
    _dailyController = TextEditingController(text: '${widget.daily}');
  }

  @override
  void didUpdateWidget(covariant _GoalEditor oldWidget) {
    super.didUpdateWidget(oldWidget);
    _syncController(_yearlyController, oldWidget.yearly, widget.yearly);
    _syncController(_monthlyController, oldWidget.monthly, widget.monthly);
    _syncController(_dailyController, oldWidget.daily, widget.daily);
  }

  @override
  void dispose() {
    _yearlyController.dispose();
    _monthlyController.dispose();
    _dailyController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    return GlassPanel(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            s.t('goals'),
            style: Theme.of(
              context,
            ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 12),
          _GoalField(controller: _yearlyController, label: s.t('yearlyTarget')),
          _GoalField(
            controller: _monthlyController,
            label: s.t('monthlyTarget'),
          ),
          _GoalField(controller: _dailyController, label: s.t('dailyTarget')),
          const SizedBox(height: 10),
          Align(
            alignment: Alignment.centerRight,
            child: FilledButton.icon(
              onPressed: () => context.read<GoalProvider>().update(
                yearlyBookTarget:
                    _parseTarget(_yearlyController, widget.yearly),
                monthlyBookTarget:
                    _parseTarget(_monthlyController, widget.monthly),
                dailyPageTarget:
                    _parseTarget(_dailyController, widget.daily),
              ),
              icon: const Icon(Icons.save_outlined),
              label: Text(s.t('save')),
            ),
          ),
        ],
      ),
    );
  }

  void _syncController(
    TextEditingController controller,
    int oldValue,
    int newValue,
  ) {
    if (oldValue == newValue || controller.text != '$oldValue') return;
    controller.text = '$newValue';
  }

  int _parseTarget(TextEditingController controller, int fallback) {
    final value = int.tryParse(controller.text.trim());
    if (value == null || value <= 0) return fallback > 0 ? fallback : 1;
    return value;
  }
}

class _GoalField extends StatelessWidget {
  const _GoalField({required this.controller, required this.label});

  final TextEditingController controller;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: TextField(
        controller: controller,
        keyboardType: TextInputType.number,
        decoration: InputDecoration(labelText: label),
      ),
    );
  }
}

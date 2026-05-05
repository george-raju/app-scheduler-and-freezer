import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/freeze_schedule.dart';
import '../providers/schedule_provider.dart';
import '../providers/app_block_provider.dart';
import '../providers/settings_provider.dart';
import '../widgets/schedule_card.dart';
import '../widgets/app_drawer.dart';
import '../main.dart';

class ScheduleScreen extends StatelessWidget {
  const ScheduleScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheduleProvider = context.watch<ScheduleProvider>();
    final schedules = scheduleProvider.schedules;

    return Scaffold(
      drawer: const AppDrawer(),
      appBar: AppBar(
        title: const Text(
          'Schedules',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
        centerTitle: false,
      ),
      body: schedules.isEmpty
          ? Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.calendar_today,
                    size: 64,
                    color: theme.colorScheme.onSurfaceVariant.withOpacity(0.3),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'No schedules yet',
                    style: TextStyle(
                      color: theme.colorScheme.onSurfaceVariant,
                      fontSize: 16,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Tap + to create one',
                    style: TextStyle(
                      color: theme.colorScheme.onSurfaceVariant.withOpacity(
                        0.6,
                      ),
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
            )
          : ListView.builder(
              padding: const EdgeInsets.only(top: 8, bottom: 80),
              itemCount: schedules.length,
              itemBuilder: (context, index) {
                final schedule = schedules[index];
                return ScheduleCard(
                  schedule: schedule,
                  onToggle: () => _withPassword(context, () {
                    scheduleProvider.toggleSchedule(schedule.id);
                  }),
                  onTap: () => _openEditor(context, schedule: schedule),
                  onDelete: () =>
                      _confirmDelete(context, schedule, scheduleProvider),
                );
              },
            ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _withPassword(context, () => _openEditor(context)),
        backgroundColor: const Color(0xFF6C63FF),
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add),
        label: const Text('New Schedule'),
      ),
    );
  }

  void _confirmDelete(
    BuildContext context,
    FreezeSchedule schedule,
    ScheduleProvider provider,
  ) {
    _withPassword(context, () {
      showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Delete Schedule'),
          content: Text('Delete "${schedule.name}"?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () {
                provider.deleteSchedule(schedule.id);
                Navigator.pop(ctx);
              },
              child: const Text('Delete', style: TextStyle(color: Colors.red)),
            ),
          ],
        ),
      );
    });
  }

  /// Shows a PIN dialog. Calls [onSuccess] only if the user enters '1234'.
  static void _withPassword(BuildContext context, VoidCallback onSuccess) {
    final controller = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) {
        String? errorText;
        return StatefulBuilder(
          builder: (ctx, setDialogState) => AlertDialog(
            title: const Text('Enter PIN'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('A PIN is required to modify schedules.'),
                const SizedBox(height: 16),
                TextField(
                  controller: controller,
                  obscureText: true,
                  keyboardType: TextInputType.number,
                  maxLength: 4,
                  autofocus: true,
                  decoration: InputDecoration(
                    labelText: 'PIN',
                    hintText: '••••',
                    errorText: errorText,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    prefixIcon: const Icon(Icons.lock_outline),
                  ),
                  onSubmitted: (_) {
                    final valid = context
                        .read<SettingsProvider>()
                        .verifyPassword(controller.text);
                    if (valid) {
                      Navigator.pop(ctx);
                      onSuccess();
                    } else {
                      setDialogState(() => errorText = 'Incorrect PIN');
                    }
                  },
                ),
                const SizedBox(height: 8),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    onPressed: () {
                      Navigator.pop(ctx);
                      _showForgotPinDialog(context);
                    },
                    child: const Text('Forgot PIN?', style: TextStyle(fontSize: 12)),
                  ),
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Cancel'),
              ),
              FilledButton(
                onPressed: () {
                  final valid = context.read<SettingsProvider>().verifyPassword(
                    controller.text,
                  );
                  if (valid) {
                    Navigator.pop(ctx);
                    onSuccess();
                  } else {
                    setDialogState(() => errorText = 'Incorrect PIN');
                  }
                },
                style: FilledButton.styleFrom(
                  backgroundColor: const Color(0xFF6C63FF),
                ),
                child: const Text('Confirm'),
              ),
            ],
          ),
        );
      },
    );
  }

  static void _showForgotPinDialog(BuildContext context) {
    final settings = context.read<SettingsProvider>();
    final isParent = context.read<UserRoleProvider>().isParent;
    final question = isParent ? settings.parentSecurityQuestion : settings.studentSecurityQuestion;
    final aController = TextEditingController();
    final newPwdController = TextEditingController();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Reset Schedule PIN'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Security Question: $question', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
            const SizedBox(height: 16),
            TextField(
              controller: aController,
              decoration: const InputDecoration(labelText: 'Your Answer', border: OutlineInputBorder()),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: newPwdController,
              decoration: const InputDecoration(labelText: 'New 4-digit PIN', border: OutlineInputBorder()),
              keyboardType: TextInputType.number,
              maxLength: 4,
              obscureText: true,
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          FilledButton(
            onPressed: () async {
              if (aController.text.trim().isEmpty || newPwdController.text.trim().isEmpty) return;
              
              bool success = await settings.resetSchedulePassword(aController.text, newPwdController.text, isParent);

              if (success) {
                Navigator.pop(context);
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Schedule PIN reset successfully!')));
                }
              } else {
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Incorrect security answer!')));
                }
              }
            },
            child: const Text('Reset PIN'),
          ),
        ],
      ),
    );
  }

  void _openEditor(BuildContext context, {FreezeSchedule? schedule}) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => _ScheduleEditorScreen(schedule: schedule),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Schedule editor
// ---------------------------------------------------------------------------
class _ScheduleEditorScreen extends StatefulWidget {
  final FreezeSchedule? schedule;
  const _ScheduleEditorScreen({this.schedule});

  @override
  State<_ScheduleEditorScreen> createState() => _ScheduleEditorScreenState();
}

class _ScheduleEditorScreenState extends State<_ScheduleEditorScreen> {
  late TextEditingController _nameController;
  late TimeOfDay _startTime;
  late TimeOfDay _endTime;
  late Set<int> _selectedDays;
  late Set<String> _selectedPackages;

  @override
  void initState() {
    super.initState();
    final s = widget.schedule;
    _nameController = TextEditingController(text: s?.name ?? '');
    _startTime = s != null
        ? TimeOfDay(hour: s.startHour, minute: s.startMinute)
        : const TimeOfDay(hour: 9, minute: 0);
    _endTime = s != null
        ? TimeOfDay(hour: s.endHour, minute: s.endMinute)
        : const TimeOfDay(hour: 17, minute: 0);
    _selectedDays = s != null ? s.daysOfWeek.toSet() : {1, 2, 3, 4, 5};
    _selectedPackages = s != null ? s.blockedPackages.toSet() : <String>{};
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _pickTime(bool isStart) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: isStart ? _startTime : _endTime,
    );
    if (picked != null) {
      setState(() {
        if (isStart) {
          _startTime = picked;
        } else {
          _endTime = picked;
        }
      });
    }
  }

  void _save() {
    if (_nameController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a schedule name')),
      );
      return;
    }
    if (_selectedDays.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select at least one day')),
      );
      return;
    }

    final scheduleProvider = Provider.of<ScheduleProvider>(
      context,
      listen: false,
    );

    final schedule = FreezeSchedule(
      id:
          widget.schedule?.id ??
          DateTime.now().millisecondsSinceEpoch.toString(),
      name: _nameController.text.trim(),
      blockedPackages: _selectedPackages.toList(),
      startHour: _startTime.hour,
      startMinute: _startTime.minute,
      endHour: _endTime.hour,
      endMinute: _endTime.minute,
      daysOfWeek: _selectedDays.toList()..sort(),
      isEnabled: widget.schedule?.isEnabled ?? true,
    );

    if (widget.schedule != null) {
      scheduleProvider.updateSchedule(schedule);
    } else {
      scheduleProvider.addSchedule(schedule);
    }

    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final blockProvider = context.watch<AppBlockProvider>();
    const dayNames = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.schedule != null ? 'Edit Schedule' : 'New Schedule',
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
        actions: [
          TextButton(
            onPressed: _save,
            child: const Text(
              'Save',
              style: TextStyle(
                color: Color(0xFF6C63FF),
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Name
          TextField(
            controller: _nameController,
            decoration: InputDecoration(
              labelText: 'Schedule Name',
              hintText: 'e.g. Work Focus',
              filled: true,
              fillColor: theme.colorScheme.surfaceContainerHighest,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide.none,
              ),
            ),
          ),
          const SizedBox(height: 20),

          // Time pickers
          Text(
            'Time Range',
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: _TimePill(
                  label: 'Start',
                  time: _startTime,
                  onTap: () => _pickTime(true),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Icon(
                  Icons.arrow_forward,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              Expanded(
                child: _TimePill(
                  label: 'End',
                  time: _endTime,
                  onTap: () => _pickTime(false),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),

          // Days
          Text(
            'Days',
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: List.generate(7, (i) {
              final day = i + 1;
              final selected = _selectedDays.contains(day);
              return FilterChip(
                label: Text(dayNames[i]),
                selected: selected,
                onSelected: (val) {
                  setState(() {
                    if (val) {
                      _selectedDays.add(day);
                    } else {
                      _selectedDays.remove(day);
                    }
                  });
                },
                selectedColor: const Color(0xFF6C63FF).withOpacity(0.2),
                checkmarkColor: const Color(0xFF6C63FF),
              );
            }),
          ),
          const SizedBox(height: 20),

          // Apps to block
          Row(
            children: [
              Text(
                'Apps to Block',
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const Spacer(),
              Text(
                '${_selectedPackages.length} selected',
                style: TextStyle(
                  color: theme.colorScheme.onSurfaceVariant,
                  fontSize: 12,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),

          // Use the already-loaded apps from the provider
          if (blockProvider.apps.isEmpty)
            Center(
              child: TextButton.icon(
                onPressed: () => blockProvider.loadInstalledApps(),
                icon: const Icon(Icons.refresh),
                label: const Text('Load Apps'),
              ),
            )
          else
            ...blockProvider.apps.map((app) {
              final selected = _selectedPackages.contains(app.packageName);
              return CheckboxListTile(
                value: selected,
                onChanged: (val) {
                  setState(() {
                    if (val == true) {
                      _selectedPackages.add(app.packageName);
                    } else {
                      _selectedPackages.remove(app.packageName);
                    }
                  });
                },
                title: Text(app.name, style: const TextStyle(fontSize: 14)),
                subtitle: Text(
                  app.packageName,
                  style: const TextStyle(fontSize: 11),
                ),
                secondary: app.icon != null
                    ? ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: Image.memory(app.icon!, width: 32, height: 32),
                      )
                    : const Icon(Icons.android),
                controlAffinity: ListTileControlAffinity.trailing,
                activeColor: const Color(0xFF6C63FF),
                dense: true,
              );
            }),
        ],
      ),
    );
  }
}

class _TimePill extends StatelessWidget {
  final String label;
  final TimeOfDay time;
  final VoidCallback onTap;

  const _TimePill({
    required this.label,
    required this.time,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: theme.colorScheme.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(
          children: [
            Text(
              label,
              style: TextStyle(
                fontSize: 11,
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              time.format(context),
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
            ),
          ],
        ),
      ),
    );
  }
}

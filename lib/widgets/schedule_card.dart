import 'package:flutter/material.dart';
import '../models/freeze_schedule.dart';
import 'package:intl/intl.dart';

class ScheduleCard extends StatelessWidget {
  final FreezeSchedule schedule;
  final VoidCallback onToggle;
  final VoidCallback onTap;
  final VoidCallback onDelete;

  const ScheduleCard({
    super.key,
    required this.schedule,
    required this.onToggle,
    required this.onTap,
    required this.onDelete,
  });

  String _formatTime(int hour, int minute) {
    final dt = DateTime(2024, 1, 1, hour, minute);
    return DateFormat.jm().format(dt);
  }

  String _daysText() {
    const dayNames = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    if (schedule.daysOfWeek.length == 7) return 'Every day';
    if (schedule.daysOfWeek.length == 5 &&
        !schedule.daysOfWeek.contains(6) &&
        !schedule.daysOfWeek.contains(7)) {
      return 'Weekdays';
    }
    if (schedule.daysOfWeek.length == 2 &&
        schedule.daysOfWeek.contains(6) &&
        schedule.daysOfWeek.contains(7)) {
      return 'Weekends';
    }
    return schedule.daysOfWeek.map((d) => dayNames[d - 1]).join(', ');
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isActive = schedule.isActiveNow();

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isActive
              ? const Color(0xFF6C63FF).withOpacity(0.5)
              : theme.colorScheme.outline.withOpacity(0.1),
          width: isActive ? 1.5 : 1,
        ),
        boxShadow: isActive
            ? [
                BoxShadow(
                  color: const Color(0xFF6C63FF).withOpacity(0.15),
                  blurRadius: 16,
                  offset: const Offset(0, 4),
                ),
              ]
            : null,
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              // Status indicator
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  gradient: isActive
                      ? const LinearGradient(
                          colors: [Color(0xFF6C63FF), Color(0xFF48C6EF)],
                        )
                      : null,
                  color: isActive
                      ? null
                      : theme.colorScheme.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(
                  isActive ? Icons.lock : Icons.schedule,
                  color: isActive
                      ? Colors.white
                      : theme.colorScheme.onSurfaceVariant,
                  size: 22,
                ),
              ),
              const SizedBox(width: 14),
              // Info
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      schedule.name,
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 15,
                        color: theme.colorScheme.onSurface,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${_formatTime(schedule.startHour, schedule.startMinute)} – ${_formatTime(schedule.endHour, schedule.endMinute)}',
                      style: TextStyle(
                        fontSize: 13,
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${_daysText()} • ${schedule.blockedPackages.length} apps',
                      style: TextStyle(
                        fontSize: 11,
                        color: theme.colorScheme.onSurfaceVariant.withOpacity(
                          0.7,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              // Toggle & delete
              Column(
                children: [
                  Switch.adaptive(
                    value: schedule.isEnabled,
                    onChanged: (_) => onToggle(),
                    activeColor: const Color(0xFF6C63FF),
                  ),
                  GestureDetector(
                    onTap: onDelete,
                    child: Icon(
                      Icons.delete_outline,
                      size: 18,
                      color: theme.colorScheme.onSurfaceVariant.withOpacity(
                        0.5,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

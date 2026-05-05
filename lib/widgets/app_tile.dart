import 'package:flutter/material.dart';
import '../models/app_info_model.dart';

class AppTile extends StatelessWidget {
  final AppInfoModel app;
  final ValueChanged<bool> onToggle;

  const AppTile({super.key, required this.app, required this.onToggle});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: app.isBlocked
              ? theme.colorScheme.error.withOpacity(0.3)
              : theme.colorScheme.outline.withOpacity(0.1),
        ),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        leading: Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            color: theme.colorScheme.surfaceContainerHighest,
          ),
          child: app.icon != null
              ? ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Image.memory(app.icon!, fit: BoxFit.cover),
                )
              : Icon(Icons.android, color: theme.colorScheme.onSurfaceVariant),
        ),
        title: Text(
          app.name,
          style: TextStyle(
            fontWeight: FontWeight.w600,
            color: theme.colorScheme.onSurface,
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        subtitle: Text(
          app.packageName,
          style: TextStyle(
            fontSize: 11,
            color: theme.colorScheme.onSurfaceVariant.withOpacity(0.7),
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        trailing: Switch.adaptive(
          value: app.isBlocked,
          onChanged: (val) => onToggle(val),
          activeColor: theme.colorScheme.error,
          activeTrackColor: theme.colorScheme.error.withOpacity(0.3),
        ),
      ),
    );
  }
}

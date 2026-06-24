import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../models/task_model.dart';
import '../providers/task_provider.dart';
import '../theme/app_theme.dart';
import '../widgets/priority_badge.dart';
import 'add_edit_task_screen.dart';

class TaskDetailScreen extends StatelessWidget {
  final TaskModel task;
  const TaskDetailScreen({super.key, required this.task});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Detalle de tarea'),
        actions: [
          IconButton(
            icon: const Icon(Icons.edit_rounded),
            onPressed: () => Navigator.pushReplacement(
              context,
              MaterialPageRoute(
                builder: (_) => AddEditTaskScreen(task: task),
              ),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.delete_rounded, color: AppTheme.error),
            onPressed: () async {
              final confirm = await showDialog<bool>(
                context: context,
                builder: (ctx) => AlertDialog(
                  backgroundColor: AppTheme.surface,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                  title: const Text('Eliminar tarea'),
                  content: const Text('¿Estás seguro? Esta acción no se puede deshacer.'),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(ctx, false),
                      child: const Text('Cancelar'),
                    ),
                    FilledButton(
                      style: FilledButton.styleFrom(backgroundColor: AppTheme.error),
                      onPressed: () => Navigator.pop(ctx, true),
                      child: const Text('Eliminar'),
                    ),
                  ],
                ),
              );
              if (confirm == true && context.mounted) {
                await context.read<TaskProvider>().deleteTask(task.id);
                if (context.mounted) {
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('✅ Tarea eliminada')),
                  );
                }
              }
            },
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Status badge
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                color: task.isCompleted
                    ? AppTheme.priorityLow.withValues(alpha: 0.15)
                    : AppTheme.priorityMedium.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(30),
                border: Border.all(
                  color: task.isCompleted
                      ? AppTheme.priorityLow.withValues(alpha: 0.5)
                      : AppTheme.priorityMedium.withValues(alpha: 0.5),
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    task.isCompleted
                        ? Icons.check_circle_rounded
                        : Icons.pending_actions_rounded,
                    size: 16,
                    color: task.isCompleted
                        ? AppTheme.priorityLow
                        : AppTheme.priorityMedium,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    task.isCompleted ? 'Completada' : 'Pendiente',
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      color: task.isCompleted
                          ? AppTheme.priorityLow
                          : AppTheme.priorityMedium,
                    ),
                  ),
                ],
              ),
            ).animate().fadeIn(),
            const SizedBox(height: 20),
            // Título
            Text(
              task.title,
              style: Theme.of(context).textTheme.displayLarge?.copyWith(
                fontSize: 26,
                decoration: task.isCompleted
                    ? TextDecoration.lineThrough
                    : null,
                color: task.isCompleted ? AppTheme.onSurface : AppTheme.onBackground,
              ),
            ).animate().fadeIn(delay: 100.ms),
            const SizedBox(height: 16),
            Row(
              children: [
                PriorityBadge(priority: task.priority),
                const SizedBox(width: 12),
                const Icon(Icons.calendar_today_rounded,
                    size: 14, color: AppTheme.onSurface),
                const SizedBox(width: 4),
                Text(
                  DateFormat('dd MMMM yyyy, HH:mm', 'es').format(task.createdAt),
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
              ],
            ).animate().fadeIn(delay: 150.ms),
            const SizedBox(height: 24),
            const Divider(color: AppTheme.surfaceVariant),
            const SizedBox(height: 16),
            Text('Descripción',
                style: Theme.of(context)
                    .textTheme
                    .titleMedium
                    ?.copyWith(color: AppTheme.onSurface)),
            const SizedBox(height: 8),
            Text(
              task.description.isEmpty
                  ? 'Sin descripción'
                  : task.description,
              style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                height: 1.6,
                color: task.description.isEmpty
                    ? AppTheme.onSurface
                    : AppTheme.onBackground,
                fontStyle: task.description.isEmpty
                    ? FontStyle.italic
                    : FontStyle.normal,
              ),
            ).animate().fadeIn(delay: 200.ms),
            const SizedBox(height: 40),
            // Toggle button
            SizedBox(
              width: double.infinity,
              height: 52,
              child: OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  side: BorderSide(
                    color: task.isCompleted
                        ? AppTheme.error
                        : AppTheme.priorityLow,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                onPressed: () {
                  context.read<TaskProvider>().toggleCompleted(task);
                  Navigator.pop(context);
                },
                icon: Icon(
                  task.isCompleted
                      ? Icons.undo_rounded
                      : Icons.check_rounded,
                  color: task.isCompleted
                      ? AppTheme.error
                      : AppTheme.priorityLow,
                ),
                label: Text(
                  task.isCompleted
                      ? 'Marcar como pendiente'
                      : 'Marcar como completada',
                  style: TextStyle(
                    color: task.isCompleted
                        ? AppTheme.error
                        : AppTheme.priorityLow,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ).animate().fadeIn(delay: 300.ms),
          ],
        ),
      ),
    );
  }
}

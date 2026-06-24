// Tests unitarios del modelo TaskModel (no requieren Firebase).
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_firebase_crud/models/task_model.dart';

void main() {
  group('TaskModel', () {
    test('genera un id y createdAt por defecto', () {
      final task = TaskModel(title: 'Tarea', description: 'desc');
      expect(task.id, isNotEmpty);
      expect(task.priority, TaskPriority.medium);
      expect(task.isCompleted, false);
    });

    test('toJson / fromJson son simétricos', () {
      final task = TaskModel(
        title: 'Estudiar Flutter',
        description: 'CRUD con Firebase',
        priority: TaskPriority.high,
        isCompleted: true,
      );

      final restored = TaskModel.fromJson(task.toJson());

      expect(restored.id, task.id);
      expect(restored.title, task.title);
      expect(restored.description, task.description);
      expect(restored.priority, TaskPriority.high);
      expect(restored.isCompleted, true);
      expect(restored.createdAt.toIso8601String(),
          task.createdAt.toIso8601String());
    });

    test('copyWith conserva id y createdAt y cambia campos', () {
      final task = TaskModel(title: 'Original', description: 'd');
      final updated = task.copyWith(title: 'Editada', isCompleted: true);

      expect(updated.id, task.id);
      expect(updated.createdAt, task.createdAt);
      expect(updated.title, 'Editada');
      expect(updated.isCompleted, true);
      expect(updated.description, 'd');
    });
  });
}

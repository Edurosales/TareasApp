import 'package:firebase_database/firebase_database.dart';
import '../models/task_model.dart';

class TaskService {
  final DatabaseReference _ref = FirebaseDatabase.instance.ref('tasks');

  // CREATE
  Future<void> createTask(TaskModel task) async {
    await _ref.child(task.id).set(task.toJson());
  }

  // READ - Stream en tiempo real
  Stream<List<TaskModel>> getTasks() {
    return _ref.onValue.map((event) {
      final data = event.snapshot.value;
      if (data == null) return [];

      final map = data as Map<dynamic, dynamic>;
      return map.values
          .map((v) => TaskModel.fromJson(v as Map<dynamic, dynamic>))
          .toList()
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    });
  }

  // UPDATE
  Future<void> updateTask(TaskModel task) async {
    await _ref.child(task.id).update(task.toJson());
  }

  // DELETE
  Future<void> deleteTask(String taskId) async {
    await _ref.child(taskId).remove();
  }

  // TOGGLE COMPLETED
  Future<void> toggleCompleted(TaskModel task) async {
    await _ref.child(task.id).update({'isCompleted': !task.isCompleted});
  }
}

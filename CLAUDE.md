# CLAUDE.md — Flutter + Firebase Realtime Database CRUD App

## 🎯 OBJETIVO
Construir una aplicación Flutter **100% funcional** con CRUD completo usando **Firebase Realtime Database**.  
Debe correr perfectamente en:
- ✅ Android (emulador o dispositivo físico)
- ✅ Web (Chrome, `flutter run -d chrome`)

---

## 📋 TEMA DE LA APP: Gestor de Tareas (Task Manager)

Una app minimalista y elegante para gestionar tareas personales.  
Cada tarea tiene: título, descripción, prioridad y estado de completado.

---

## 🏗️ ARQUITECTURA Y STACK

```
lib/
├── main.dart
├── firebase_options.dart          ← DEBES CONFIGURAR ESTO (ver instrucciones abajo)
├── models/
│   └── task_model.dart
├── services/
│   └── task_service.dart          ← Firebase RTDB service
├── providers/
│   └── task_provider.dart         ← Estado con Provider
├── screens/
│   ├── home_screen.dart
│   ├── add_edit_task_screen.dart
│   └── task_detail_screen.dart
├── widgets/
│   ├── task_card.dart
│   ├── priority_badge.dart
│   └── empty_state_widget.dart
└── theme/
    └── app_theme.dart
```

**State management:** Provider  
**Database:** Firebase Realtime Database  
**Firebase SDK:** `firebase_core`, `firebase_database`

---

## 🔧 SETUP DE FIREBASE (PASOS MANUALES REQUERIDOS)

> **IMPORTANTE:** El desarrollador debe completar estos pasos ANTES de correr la app.

### Paso 1: Crear proyecto Firebase
1. Ir a [console.firebase.google.com](https://console.firebase.google.com)
2. Crear nuevo proyecto o usar uno existente
3. Activar **Realtime Database** → Modo de prueba (test mode, 30 días)
4. Seleccionar región: `us-central1` (o la más cercana)

### Paso 2: Configurar para Android
1. En Firebase Console → Configuración del proyecto → Agregar app Android
2. Package name: `com.example.flutter_firebase_crud`
3. Descargar `google-services.json`
4. Colocar en: `android/app/google-services.json`

### Paso 3: Configurar para Web
1. En Firebase Console → Agregar app Web
2. Copiar el objeto `firebaseConfig`
3. Actualizar `lib/firebase_options.dart` con los valores reales

### Paso 4: Instalar FlutterFire CLI (opcional pero recomendado)
```bash
dart pub global activate flutterfire_cli
flutterfire configure
```

---

## 📦 DEPENDENCIAS (pubspec.yaml)

```yaml
name: flutter_firebase_crud
description: CRUD completo con Firebase Realtime Database
publish_to: 'none'
version: 1.0.0+1

environment:
  sdk: '>=3.0.0 <4.0.0'

dependencies:
  flutter:
    sdk: flutter
  firebase_core: ^3.6.0
  firebase_database: ^11.1.4
  provider: ^6.1.2
  uuid: ^4.5.1
  intl: ^0.19.0
  flutter_slidable: ^3.1.1
  google_fonts: ^6.2.1
  flutter_animate: ^4.5.0

dev_dependencies:
  flutter_test:
    sdk: flutter
  flutter_lints: ^4.0.0

flutter:
  uses-material-design: true
```

---

## 📄 ARCHIVOS A CREAR

### 1. `lib/models/task_model.dart`

```dart
import 'package:uuid/uuid.dart';

enum TaskPriority { low, medium, high }

class TaskModel {
  final String id;
  final String title;
  final String description;
  final TaskPriority priority;
  final bool isCompleted;
  final DateTime createdAt;

  TaskModel({
    String? id,
    required this.title,
    required this.description,
    this.priority = TaskPriority.medium,
    this.isCompleted = false,
    DateTime? createdAt,
  })  : id = id ?? const Uuid().v4(),
        createdAt = createdAt ?? DateTime.now();

  TaskModel copyWith({
    String? title,
    String? description,
    TaskPriority? priority,
    bool? isCompleted,
  }) {
    return TaskModel(
      id: id,
      title: title ?? this.title,
      description: description ?? this.description,
      priority: priority ?? this.priority,
      isCompleted: isCompleted ?? this.isCompleted,
      createdAt: createdAt,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'description': description,
      'priority': priority.name,
      'isCompleted': isCompleted,
      'createdAt': createdAt.toIso8601String(),
    };
  }

  factory TaskModel.fromJson(Map<dynamic, dynamic> json) {
    return TaskModel(
      id: json['id'] as String,
      title: json['title'] as String,
      description: json['description'] as String,
      priority: TaskPriority.values.firstWhere(
        (e) => e.name == json['priority'],
        orElse: () => TaskPriority.medium,
      ),
      isCompleted: json['isCompleted'] as bool? ?? false,
      createdAt: DateTime.parse(json['createdAt'] as String),
    );
  }
}
```

---

### 2. `lib/services/task_service.dart`

```dart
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
```

---

### 3. `lib/providers/task_provider.dart`

```dart
import 'package:flutter/foundation.dart';
import '../models/task_model.dart';
import '../services/task_service.dart';

class TaskProvider with ChangeNotifier {
  final TaskService _service = TaskService();
  
  List<TaskModel> _tasks = [];
  bool _isLoading = false;
  String? _error;
  String _filterStatus = 'all'; // all, pending, completed

  List<TaskModel> get tasks => _filteredTasks();
  bool get isLoading => _isLoading;
  String? get error => _error;
  String get filterStatus => _filterStatus;
  int get totalTasks => _tasks.length;
  int get completedTasks => _tasks.where((t) => t.isCompleted).length;
  int get pendingTasks => _tasks.where((t) => !t.isCompleted).length;

  List<TaskModel> _filteredTasks() {
    switch (_filterStatus) {
      case 'pending':
        return _tasks.where((t) => !t.isCompleted).toList();
      case 'completed':
        return _tasks.where((t) => t.isCompleted).toList();
      default:
        return _tasks;
    }
  }

  void setFilter(String filter) {
    _filterStatus = filter;
    notifyListeners();
  }

  void listenToTasks() {
    _isLoading = true;
    notifyListeners();
    
    _service.getTasks().listen(
      (tasks) {
        _tasks = tasks;
        _isLoading = false;
        _error = null;
        notifyListeners();
      },
      onError: (e) {
        _error = e.toString();
        _isLoading = false;
        notifyListeners();
      },
    );
  }

  Future<bool> createTask(TaskModel task) async {
    try {
      await _service.createTask(task);
      return true;
    } catch (e) {
      _error = e.toString();
      notifyListeners();
      return false;
    }
  }

  Future<bool> updateTask(TaskModel task) async {
    try {
      await _service.updateTask(task);
      return true;
    } catch (e) {
      _error = e.toString();
      notifyListeners();
      return false;
    }
  }

  Future<bool> deleteTask(String taskId) async {
    try {
      await _service.deleteTask(taskId);
      return true;
    } catch (e) {
      _error = e.toString();
      notifyListeners();
      return false;
    }
  }

  Future<void> toggleCompleted(TaskModel task) async {
    try {
      await _service.toggleCompleted(task);
    } catch (e) {
      _error = e.toString();
      notifyListeners();
    }
  }
}
```

---

### 4. `lib/theme/app_theme.dart`

```dart
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppTheme {
  static const Color primary = Color(0xFF6C63FF);
  static const Color secondary = Color(0xFF03DAC6);
  static const Color background = Color(0xFF0F0F1A);
  static const Color surface = Color(0xFF1A1A2E);
  static const Color surfaceVariant = Color(0xFF16213E);
  static const Color error = Color(0xFFCF6679);
  static const Color onPrimary = Colors.white;
  static const Color onBackground = Color(0xFFE0E0E0);
  static const Color onSurface = Color(0xFFB0B0C3);
  
  // Priority colors
  static const Color priorityHigh = Color(0xFFFF6B6B);
  static const Color priorityMedium = Color(0xFFFFD93D);
  static const Color priorityLow = Color(0xFF6BCB77);

  static ThemeData get darkTheme {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: const ColorScheme.dark(
        primary: primary,
        secondary: secondary,
        surface: surface,
        error: error,
        onPrimary: onPrimary,
        onSurface: onBackground,
      ),
      scaffoldBackgroundColor: background,
      textTheme: GoogleFonts.interTextTheme(ThemeData.dark().textTheme).copyWith(
        displayLarge: GoogleFonts.inter(
          fontSize: 32, fontWeight: FontWeight.w700, color: onBackground,
        ),
        titleLarge: GoogleFonts.inter(
          fontSize: 20, fontWeight: FontWeight.w600, color: onBackground,
        ),
        titleMedium: GoogleFonts.inter(
          fontSize: 16, fontWeight: FontWeight.w500, color: onBackground,
        ),
        bodyLarge: GoogleFonts.inter(fontSize: 15, color: onBackground),
        bodyMedium: GoogleFonts.inter(fontSize: 14, color: onSurface),
        labelSmall: GoogleFonts.inter(fontSize: 11, color: onSurface),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: surface,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: GoogleFonts.inter(
          fontSize: 20, fontWeight: FontWeight.w700, color: onBackground,
        ),
        iconTheme: const IconThemeData(color: onBackground),
      ),
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: primary,
        foregroundColor: onPrimary,
        elevation: 4,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: surfaceVariant,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: primary, width: 2),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: error, width: 1),
        ),
        labelStyle: const TextStyle(color: onSurface),
        hintStyle: const TextStyle(color: onSurface),
      ),
      cardTheme: CardTheme(
        color: surface,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: Color(0xFF2A2A40), width: 1),
        ),
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: surfaceVariant,
        contentTextStyle: const TextStyle(color: onBackground),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }
}

// Extension para colores de prioridad
extension PriorityColor on TaskPriority {
  Color get color {
    switch (this) {
      case TaskPriority.high: return AppTheme.priorityHigh;
      case TaskPriority.medium: return AppTheme.priorityMedium;
      case TaskPriority.low: return AppTheme.priorityLow;
    }
  }
  
  String get label {
    switch (this) {
      case TaskPriority.high: return 'Alta';
      case TaskPriority.medium: return 'Media';
      case TaskPriority.low: return 'Baja';
    }
  }
  
  IconData get icon {
    switch (this) {
      case TaskPriority.high: return Icons.keyboard_double_arrow_up_rounded;
      case TaskPriority.medium: return Icons.drag_handle_rounded;
      case TaskPriority.low: return Icons.keyboard_double_arrow_down_rounded;
    }
  }
}

// Necesario importar el modelo aquí para el extension
import '../models/task_model.dart';
```

---

### 5. `lib/widgets/priority_badge.dart`

```dart
import 'package:flutter/material.dart';
import '../models/task_model.dart';
import '../theme/app_theme.dart';

class PriorityBadge extends StatelessWidget {
  final TaskPriority priority;
  final bool compact;
  
  const PriorityBadge({super.key, required this.priority, this.compact = false});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 8 : 10,
        vertical: compact ? 3 : 5,
      ),
      decoration: BoxDecoration(
        color: priority.color.withOpacity(0.15),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: priority.color.withOpacity(0.4)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(priority.icon, size: compact ? 12 : 14, color: priority.color),
          const SizedBox(width: 4),
          Text(
            priority.label,
            style: TextStyle(
              fontSize: compact ? 11 : 12,
              fontWeight: FontWeight.w600,
              color: priority.color,
            ),
          ),
        ],
      ),
    );
  }
}
```

---

### 6. `lib/widgets/empty_state_widget.dart`

```dart
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

class EmptyStateWidget extends StatelessWidget {
  final String message;
  const EmptyStateWidget({super.key, this.message = 'No hay tareas aún'});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.task_alt_rounded,
            size: 72,
            color: Theme.of(context).colorScheme.primary.withOpacity(0.3),
          ).animate().fadeIn(duration: 600.ms).scale(delay: 200.ms),
          const SizedBox(height: 16),
          Text(
            message,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              color: Colors.white54,
            ),
          ).animate().fadeIn(delay: 400.ms, duration: 500.ms),
          const SizedBox(height: 8),
          Text(
            'Toca + para agregar una nueva tarea',
            style: Theme.of(context).textTheme.bodyMedium,
          ).animate().fadeIn(delay: 600.ms, duration: 500.ms),
        ],
      ),
    );
  }
}
```

---

### 7. `lib/widgets/task_card.dart`

```dart
import 'package:flutter/material.dart';
import 'package:flutter_slidable/flutter_slidable.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:intl/intl.dart';
import '../models/task_model.dart';
import '../theme/app_theme.dart';
import 'priority_badge.dart';

class TaskCard extends StatelessWidget {
  final TaskModel task;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final VoidCallback onToggle;
  final VoidCallback onTap;
  final int index;

  const TaskCard({
    super.key,
    required this.task,
    required this.onEdit,
    required this.onDelete,
    required this.onToggle,
    required this.onTap,
    required this.index,
  });

  @override
  Widget build(BuildContext context) {
    return Animate(
      effects: [
        FadeEffect(delay: Duration(milliseconds: index * 60), duration: 400.ms),
        SlideEffect(
          delay: Duration(milliseconds: index * 60),
          begin: const Offset(0, 0.1),
          end: Offset.zero,
        ),
      ],
      child: Slidable(
        key: ValueKey(task.id),
        startActionPane: ActionPane(
          motion: const BehindMotion(),
          extentRatio: 0.25,
          children: [
            SlidableAction(
              onPressed: (_) => onEdit(),
              backgroundColor: AppTheme.primary,
              foregroundColor: Colors.white,
              icon: Icons.edit_rounded,
              label: 'Editar',
              borderRadius: BorderRadius.circular(16),
            ),
          ],
        ),
        endActionPane: ActionPane(
          motion: const BehindMotion(),
          extentRatio: 0.25,
          children: [
            SlidableAction(
              onPressed: (_) => onDelete(),
              backgroundColor: AppTheme.error,
              foregroundColor: Colors.white,
              icon: Icons.delete_rounded,
              label: 'Eliminar',
              borderRadius: BorderRadius.circular(16),
            ),
          ],
        ),
        child: Card(
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(16),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Checkbox
                  GestureDetector(
                    onTap: onToggle,
                    child: AnimatedContainer(
                      duration: 300.ms,
                      width: 24,
                      height: 24,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: task.isCompleted
                            ? AppTheme.primary
                            : Colors.transparent,
                        border: Border.all(
                          color: task.isCompleted
                              ? AppTheme.primary
                              : AppTheme.onSurface,
                          width: 2,
                        ),
                      ),
                      child: task.isCompleted
                          ? const Icon(Icons.check, size: 14, color: Colors.white)
                          : null,
                    ),
                  ),
                  const SizedBox(width: 12),
                  // Contenido
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          task.title,
                          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            decoration: task.isCompleted
                                ? TextDecoration.lineThrough
                                : null,
                            color: task.isCompleted
                                ? AppTheme.onSurface
                                : AppTheme.onBackground,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        if (task.description.isNotEmpty) ...[
                          const SizedBox(height: 4),
                          Text(
                            task.description,
                            style: Theme.of(context).textTheme.bodyMedium,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            PriorityBadge(priority: task.priority, compact: true),
                            const Spacer(),
                            Icon(
                              Icons.access_time_rounded,
                              size: 12,
                              color: AppTheme.onSurface,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              DateFormat('dd/MM/yy').format(task.createdAt),
                              style: Theme.of(context).textTheme.labelSmall,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
```

---

### 8. `lib/screens/home_screen.dart`

```dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../providers/task_provider.dart';
import '../theme/app_theme.dart';
import '../widgets/task_card.dart';
import '../widgets/empty_state_widget.dart';
import 'add_edit_task_screen.dart';
import 'task_detail_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<TaskProvider>().listenToTasks();
    });
  }

  void _confirmDelete(BuildContext context, String taskId, String title) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Eliminar tarea'),
        content: Text('¿Eliminar "$title"? Esta acción no se puede deshacer.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppTheme.error),
            onPressed: () async {
              Navigator.pop(ctx);
              final success =
                  await context.read<TaskProvider>().deleteTask(taskId);
              if (success && context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('✅ Tarea eliminada')),
                );
              }
            },
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Mis Tareas'),
        actions: [
          Consumer<TaskProvider>(
            builder: (_, provider, __) => Padding(
              padding: const EdgeInsets.only(right: 16),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    '${provider.completedTasks}/${provider.totalTasks}',
                    style: const TextStyle(
                      color: AppTheme.primary,
                      fontWeight: FontWeight.w700,
                      fontSize: 16,
                    ),
                  ),
                  const Text(
                    'completadas',
                    style: TextStyle(color: AppTheme.onSurface, fontSize: 10),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          // Stats banner
          Consumer<TaskProvider>(
            builder: (_, provider, __) => Container(
              margin: const EdgeInsets.fromLTRB(16, 8, 16, 4),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    AppTheme.primary.withOpacity(0.2),
                    AppTheme.secondary.withOpacity(0.1),
                  ],
                ),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppTheme.primary.withOpacity(0.3)),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _StatItem('Total', '${provider.totalTasks}', Icons.list_rounded),
                  _StatItem('Pendientes', '${provider.pendingTasks}', Icons.pending_actions_rounded),
                  _StatItem('Listas', '${provider.completedTasks}', Icons.check_circle_rounded),
                ],
              ),
            ).animate().fadeIn(duration: 500.ms),
          ),
          // Filter chips
          Consumer<TaskProvider>(
            builder: (_, provider, __) => Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Row(
                children: [
                  _FilterChip('Todas', 'all', provider),
                  const SizedBox(width: 8),
                  _FilterChip('Pendientes', 'pending', provider),
                  const SizedBox(width: 8),
                  _FilterChip('Completadas', 'completed', provider),
                ],
              ),
            ),
          ),
          // Lista de tareas
          Expanded(
            child: Consumer<TaskProvider>(
              builder: (_, provider, __) {
                if (provider.isLoading) {
                  return const Center(
                    child: CircularProgressIndicator(color: AppTheme.primary),
                  );
                }
                if (provider.error != null) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.error_outline, color: AppTheme.error, size: 48),
                        const SizedBox(height: 12),
                        Text('Error: ${provider.error}',
                            textAlign: TextAlign.center),
                      ],
                    ),
                  );
                }
                if (provider.tasks.isEmpty) {
                  return EmptyStateWidget(
                    message: provider.filterStatus == 'all'
                        ? 'No hay tareas aún'
                        : provider.filterStatus == 'pending'
                            ? 'No hay tareas pendientes'
                            : 'No hay tareas completadas',
                  );
                }
                return ListView.builder(
                  itemCount: provider.tasks.length,
                  padding: const EdgeInsets.only(bottom: 100),
                  itemBuilder: (context, index) {
                    final task = provider.tasks[index];
                    return TaskCard(
                      task: task,
                      index: index,
                      onToggle: () => provider.toggleCompleted(task),
                      onDelete: () => _confirmDelete(context, task.id, task.title),
                      onEdit: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => AddEditTaskScreen(task: task),
                        ),
                      ),
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => TaskDetailScreen(task: task),
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const AddEditTaskScreen()),
        ),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Nueva tarea'),
      ).animate().scale(delay: 300.ms),
    );
  }
}

class _StatItem extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  const _StatItem(this.label, this.value, this.icon);

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Icon(icon, color: AppTheme.primary, size: 20),
        const SizedBox(height: 4),
        Text(value,
            style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: AppTheme.onBackground)),
        Text(label,
            style: const TextStyle(fontSize: 11, color: AppTheme.onSurface)),
      ],
    );
  }
}

class _FilterChip extends StatelessWidget {
  final String label;
  final String value;
  final TaskProvider provider;
  const _FilterChip(this.label, this.value, this.provider);

  @override
  Widget build(BuildContext context) {
    final isSelected = provider.filterStatus == value;
    return GestureDetector(
      onTap: () => provider.setFilter(value),
      child: AnimatedContainer(
        duration: 200.ms,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
        decoration: BoxDecoration(
          color: isSelected ? AppTheme.primary : AppTheme.surfaceVariant,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected ? AppTheme.primary : Colors.transparent,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 13,
            fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
            color: isSelected ? Colors.white : AppTheme.onSurface,
          ),
        ),
      ),
    );
  }
}
```

---

### 9. `lib/screens/add_edit_task_screen.dart`

```dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/task_model.dart';
import '../providers/task_provider.dart';
import '../theme/app_theme.dart';
import '../widgets/priority_badge.dart';

class AddEditTaskScreen extends StatefulWidget {
  final TaskModel? task;
  const AddEditTaskScreen({super.key, this.task});

  @override
  State<AddEditTaskScreen> createState() => _AddEditTaskScreenState();
}

class _AddEditTaskScreenState extends State<AddEditTaskScreen> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _titleCtrl;
  late TextEditingController _descCtrl;
  late TaskPriority _selectedPriority;
  bool _isSaving = false;

  bool get isEditing => widget.task != null;

  @override
  void initState() {
    super.initState();
    _titleCtrl = TextEditingController(text: widget.task?.title ?? '');
    _descCtrl = TextEditingController(text: widget.task?.description ?? '');
    _selectedPriority = widget.task?.priority ?? TaskPriority.medium;
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _descCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isSaving = true);

    final provider = context.read<TaskProvider>();
    bool success;

    if (isEditing) {
      final updated = widget.task!.copyWith(
        title: _titleCtrl.text.trim(),
        description: _descCtrl.text.trim(),
        priority: _selectedPriority,
      );
      success = await provider.updateTask(updated);
    } else {
      final task = TaskModel(
        title: _titleCtrl.text.trim(),
        description: _descCtrl.text.trim(),
        priority: _selectedPriority,
      );
      success = await provider.createTask(task);
    }

    if (success && mounted) {
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(isEditing ? '✅ Tarea actualizada' : '✅ Tarea creada'),
        ),
      );
    } else if (mounted) {
      setState(() => _isSaving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('❌ Error al guardar la tarea')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(isEditing ? 'Editar tarea' : 'Nueva tarea'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Título
              Text('Título', style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 8),
              TextFormField(
                controller: _titleCtrl,
                decoration: const InputDecoration(
                  hintText: 'Ej: Estudiar Flutter avanzado',
                  prefixIcon: Icon(Icons.title_rounded),
                ),
                textCapitalization: TextCapitalization.sentences,
                maxLength: 100,
                validator: (v) {
                  if (v == null || v.trim().isEmpty) {
                    return 'El título es requerido';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 20),
              // Descripción
              Text('Descripción', style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 8),
              TextFormField(
                controller: _descCtrl,
                decoration: const InputDecoration(
                  hintText: 'Agrega más detalles (opcional)...',
                  prefixIcon: Icon(Icons.description_rounded),
                  alignLabelWithHint: true,
                ),
                maxLines: 4,
                maxLength: 500,
                textCapitalization: TextCapitalization.sentences,
              ),
              const SizedBox(height: 20),
              // Prioridad
              Text('Prioridad', style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 12),
              Row(
                children: TaskPriority.values.map((p) {
                  final isSelected = _selectedPriority == p;
                  return Expanded(
                    child: GestureDetector(
                      onTap: () => setState(() => _selectedPriority = p),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        margin: const EdgeInsets.symmetric(horizontal: 4),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? p.color.withOpacity(0.2)
                              : AppTheme.surfaceVariant,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: isSelected ? p.color : Colors.transparent,
                            width: 2,
                          ),
                        ),
                        child: Column(
                          children: [
                            Icon(p.icon, color: p.color, size: 22),
                            const SizedBox(height: 4),
                            Text(
                              p.label,
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: isSelected
                                    ? FontWeight.w700
                                    : FontWeight.w400,
                                color: isSelected ? p.color : AppTheme.onSurface,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 40),
              // Botón guardar
              SizedBox(
                width: double.infinity,
                height: 52,
                child: FilledButton.icon(
                  onPressed: _isSaving ? null : _save,
                  icon: _isSaving
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : Icon(isEditing
                          ? Icons.save_rounded
                          : Icons.add_task_rounded),
                  label: Text(
                    _isSaving
                        ? 'Guardando...'
                        : isEditing
                            ? 'Guardar cambios'
                            : 'Crear tarea',
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
```

---

### 10. `lib/screens/task_detail_screen.dart`

```dart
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
                    ? AppTheme.priorityLow.withOpacity(0.15)
                    : AppTheme.priorityMedium.withOpacity(0.15),
                borderRadius: BorderRadius.circular(30),
                border: Border.all(
                  color: task.isCompleted
                      ? AppTheme.priorityLow.withOpacity(0.5)
                      : AppTheme.priorityMedium.withOpacity(0.5),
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
                Icon(Icons.calendar_today_rounded,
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
```

---

### 11. `lib/main.dart`

```dart
import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:provider/provider.dart';
import 'firebase_options.dart';
import 'providers/task_provider.dart';
import 'screens/home_screen.dart';
import 'theme/app_theme.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => TaskProvider()),
      ],
      child: MaterialApp(
        title: 'Task Manager',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.darkTheme,
        home: const HomeScreen(),
      ),
    );
  }
}
```

---

### 12. Configuración Android: `android/build.gradle`

Asegúrate que `android/build.gradle` tenga:
```gradle
buildscript {
    dependencies {
        classpath 'com.google.gms:google-services:4.4.2'
    }
}
```

Y `android/app/build.gradle` al final:
```gradle
apply plugin: 'com.google.gms.google-services'
```

### 13. Configuración Web: `web/index.html`

En el `<head>` agrega los scripts de Firebase para web:
```html
<script src="https://www.gstatic.com/firebasejs/10.14.1/firebase-app-compat.js"></script>
<script src="https://www.gstatic.com/firebasejs/10.14.1/firebase-database-compat.js"></script>
```

---

## 🚀 COMANDOS PARA CORRER

```bash
# Instalar dependencias
flutter pub get

# Android (emulador corriendo)
flutter run -d android

# Web
flutter run -d chrome

# Build release web
flutter build web
```

---

## 🔐 REGLAS DE FIREBASE RTDB (modo test)

En Firebase Console → Realtime Database → Reglas:
```json
{
  "rules": {
    ".read": true,
    ".write": true
  }
}
```

> ⚠️ Solo para desarrollo. En producción implementar auth.

---

## ✅ CHECKLIST DE VERIFICACIÓN

- [ ] `google-services.json` copiado a `android/app/`
- [ ] `firebase_options.dart` configurado con valores reales del proyecto Firebase
- [ ] Realtime Database creada en modo test
- [ ] `flutter pub get` ejecutado sin errores
- [ ] App corre en Android sin crash
- [ ] App corre en Web (`flutter run -d chrome`)
- [ ] CREATE: Crear tarea nueva funciona y aparece en Firebase Console
- [ ] READ: Lista se actualiza en tiempo real
- [ ] UPDATE: Editar tarea guarda cambios en Firebase
- [ ] DELETE: Eliminar tarea la borra de Firebase
- [ ] TOGGLE: Marcar completada funciona en tiempo real

---

## 🐛 ERRORES COMUNES Y SOLUCIONES

### Error: `[core/no-app]`
→ Verificar que `firebase_options.dart` tenga los valores correctos del proyecto

### Error en Web: CORS / DatabaseError
→ Verificar reglas de Firebase RTDB permiten `.read` y `.write`
→ Verificar que la URL de la base de datos sea correcta en `firebase_options.dart`

### Error: `google-services.json` not found
→ Copiar el archivo a `android/app/google-services.json` (no a la raíz)

### Error: `MissingPluginException`
→ Ejecutar `flutter clean && flutter pub get` y reiniciar el emulador

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/student.dart';
import '../state/student_controller.dart';
import '../sync/sync_engine.dart';
import '../widgets/sync_widgets.dart';
import 'student_detail_screen.dart';
import 'student_form_screen.dart';
import 'sync_screen.dart';

/// All students, with search and the sync indicator.
class StudentListScreen extends StatefulWidget {
  const StudentListScreen({super.key});

  @override
  State<StudentListScreen> createState() => _StudentListScreenState();
}

class _StudentListScreenState extends State<StudentListScreen> {
  final searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    context.read<StudentController>().load();
  }

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }

  Future<void> _openForm({Student? student}) async {
    final saved = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => StudentFormScreen(student: student)),
    );
    if (saved == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            student == null ? 'Student added' : 'Student updated',
          ),
          duration: const Duration(seconds: 2),
        ),
      );
    }
  }

  Future<void> _confirmDelete(Student student) async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete student'),
        content: Text(
          'Remove ${student.name} (${student.rollNumber})?\n\n'
          'The deletion is saved locally and sent to the server on the next '
          'sync.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (yes != true || !mounted) return;
    final controller = context.read<StudentController>();
    await controller.delete(student);
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('${student.name} deleted'),
        action: SnackBarAction(
          label: 'Undo',
          onPressed: () => controller.restore(student),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<StudentController>();
    final engine = context.watch<SyncEngine>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Student Records'),
        actions: [
          SyncStatusBar(
            engine: engine,
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const SyncScreen()),
            ),
          ),
          IconButton(
            tooltip: 'Sync now',
            icon: const Icon(Icons.refresh_rounded),
            onPressed: () => engine.syncNow(),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 6),
            child: TextField(
              controller: searchController,
              onChanged: controller.setSearch,
              decoration: InputDecoration(
                hintText: 'Search name, roll no, reg no or department',
                prefixIcon: const Icon(Icons.search_rounded),
                suffixIcon: searchController.text.isEmpty
                    ? null
                    : IconButton(
                        icon: const Icon(Icons.clear_rounded),
                        onPressed: () {
                          searchController.clear();
                          controller.setSearch('');
                        },
                      ),
              ),
            ),
          ),
          if (engine.state == SyncState.offline)
            Container(
              width: double.infinity,
              color: const Color(0xFF374151),
              padding: const EdgeInsets.symmetric(vertical: 7, horizontal: 14),
              child: const Row(
                children: [
                  Icon(Icons.cloud_off_rounded, size: 15, color: Colors.white70),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Working offline — changes are saved here and will sync '
                      'automatically.',
                      style: TextStyle(color: Colors.white70, fontSize: 12),
                    ),
                  ),
                ],
              ),
            ),
          Expanded(
            child: controller.loading
                ? const Center(child: CircularProgressIndicator())
                : controller.students.isEmpty
                    ? _empty(controller.search)
                    : RefreshIndicator(
                        onRefresh: () => engine.syncNow(reason: 'pull to refresh'),
                        child: ListView.builder(
                          padding: const EdgeInsets.only(bottom: 90),
                          itemCount: controller.students.length,
                          itemBuilder: (context, i) =>
                              _tile(controller.students[i]),
                        ),
                      ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openForm(),
        icon: const Icon(Icons.person_add_alt_1_rounded),
        label: const Text('Add Student'),
      ),
    );
  }

  Widget _tile(Student student) {
    return Card(
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: Theme.of(context).colorScheme.primaryContainer,
          child: Text(
            student.name.isEmpty ? '?' : student.name[0].toUpperCase(),
            style: TextStyle(
              color: Theme.of(context).colorScheme.onPrimaryContainer,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        title: Text(
          student.name,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${student.rollNumber}  •  ${student.department.isEmpty ? '—' : student.department}'
              '  •  Sem ${student.semester}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 5),
            SyncBadge(status: student.syncStatus, compact: true),
          ],
        ),
        isThreeLine: true,
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              tooltip: 'Edit',
              icon: const Icon(Icons.edit_outlined),
              onPressed: () => _openForm(student: student),
            ),
            IconButton(
              tooltip: 'Delete',
              icon: const Icon(Icons.delete_outline, color: Colors.red),
              onPressed: () => _confirmDelete(student),
            ),
          ],
        ),
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => StudentDetailScreen(student: student),
          ),
        ),
      ),
    );
  }

  Widget _empty(String search) => Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              search.isEmpty ? Icons.school_outlined : Icons.search_off_rounded,
              size: 62,
              color: Colors.grey,
            ),
            const SizedBox(height: 12),
            Text(
              search.isEmpty ? 'No students yet' : 'No matches for "$search"',
              style: const TextStyle(fontSize: 18),
            ),
            if (search.isEmpty)
              const Padding(
                padding: EdgeInsets.all(8),
                child: Text('Tap "Add Student" to create the first record.'),
              ),
          ],
        ),
      );
}

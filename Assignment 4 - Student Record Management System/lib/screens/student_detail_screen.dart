import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../models/student.dart';
import '../state/student_controller.dart';
import '../widgets/sync_widgets.dart';
import 'student_form_screen.dart';

/// Full record for one student.
class StudentDetailScreen extends StatelessWidget {
  final Student student;

  const StudentDetailScreen({super.key, required this.student});

  @override
  Widget build(BuildContext context) {
    // Re-read from the list so edits made here are reflected immediately.
    final current = context
        .watch<StudentController>()
        .students
        .firstWhere((s) => s.id == student.id, orElse: () => student);

    final scheme = Theme.of(context).colorScheme;
    final format = DateFormat('d MMM yyyy, HH:mm');

    return Scaffold(
      appBar: AppBar(
        title: const Text('Student Details'),
        actions: [
          IconButton(
            tooltip: 'Edit',
            icon: const Icon(Icons.edit_outlined),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => StudentFormScreen(student: current),
              ),
            ),
          ),
        ],
      ),
      body: ListView(
        children: [
          Container(
            width: double.infinity,
            color: scheme.primary,
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 22),
            child: Column(
              children: [
                CircleAvatar(
                  radius: 34,
                  backgroundColor: Colors.white,
                  child: Text(
                    current.name.isEmpty ? '?' : current.name[0].toUpperCase(),
                    style: TextStyle(
                      fontSize: 28,
                      color: scheme.primary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  current.name,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 22,
                    color: scheme.onPrimary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  current.rollNumber,
                  style: TextStyle(color: scheme.onPrimary.withValues(alpha: 0.8)),
                ),
                const SizedBox(height: 10),
                SyncBadge(status: current.syncStatus),
              ],
            ),
          ),
          _row(Icons.confirmation_number_outlined, 'Registration number',
              current.registrationNumber),
          _row(Icons.apartment_outlined, 'Department',
              current.department.isEmpty ? '—' : current.department),
          _row(Icons.timeline_outlined, 'Semester', '${current.semester}'),
          _row(Icons.mail_outline, 'Email',
              current.email.isEmpty ? '—' : current.email),
          _row(Icons.phone_outlined, 'Phone',
              current.phone.isEmpty ? '—' : current.phone),
          _row(Icons.home_outlined, 'Address',
              current.address.isEmpty ? '—' : current.address),
          _row(Icons.sticky_note_2_outlined, 'Notes',
              current.notes.isEmpty ? '—' : current.notes),
          const Divider(height: 28),
          _row(Icons.update_rounded, 'Last modified',
              format.format(current.updatedAt.toLocal())),
          _row(Icons.event_available_outlined, 'Created',
              format.format(current.createdAt.toLocal())),
          _row(Icons.fingerprint_rounded, 'Record ID', current.id),
          if (current.lastError != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.red.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.red.withValues(alpha: 0.4)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Last sync error',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: Colors.red,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      current.lastError!,
                      style: const TextStyle(fontSize: 12),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _row(IconData icon, String label, String value) => Card(
        child: ListTile(
          leading: Icon(icon),
          title: Text(
            label,
            style: const TextStyle(fontSize: 12, color: Colors.grey),
          ),
          subtitle: Text(
            value,
            style: const TextStyle(fontSize: 15.5),
          ),
        ),
      );
}

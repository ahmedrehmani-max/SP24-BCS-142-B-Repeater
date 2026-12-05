import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/student.dart';
import '../state/student_controller.dart';

/// Add / edit a student, with validation.
class StudentFormScreen extends StatefulWidget {
  final Student? student;

  const StudentFormScreen({super.key, this.student});

  @override
  State<StudentFormScreen> createState() => _StudentFormScreenState();
}

class _StudentFormScreenState extends State<StudentFormScreen> {
  final formKey = GlobalKey<FormState>();

  late final name = TextEditingController(text: widget.student?.name ?? '');
  late final rollNumber =
      TextEditingController(text: widget.student?.rollNumber ?? '');
  late final registrationNumber =
      TextEditingController(text: widget.student?.registrationNumber ?? '');
  late final email = TextEditingController(text: widget.student?.email ?? '');
  late final phone = TextEditingController(text: widget.student?.phone ?? '');
  late final address = TextEditingController(text: widget.student?.address ?? '');
  late final notes = TextEditingController(text: widget.student?.notes ?? '');

  late String department = widget.student?.department.isNotEmpty == true
      ? widget.student!.department
      : departments.first;
  late int semester = widget.student?.semester ?? 1;

  bool saving = false;

  static const departments = <String>[
    'Computer Science',
    'Software Engineering',
    'Information Technology',
    'Artificial Intelligence',
    'Electrical Engineering',
    'Business Administration',
  ];

  bool get isEditing => widget.student != null;

  @override
  void dispose() {
    for (final c in [
      name,
      rollNumber,
      registrationNumber,
      email,
      phone,
      address,
      notes,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    if (!formKey.currentState!.validate()) return;
    setState(() => saving = true);

    final controller = context.read<StudentController>();

    // Checked here rather than in the validator because it needs a database
    // round trip, which a synchronous validator cannot await.
    final taken = await controller.rollNumberTaken(
      rollNumber.text,
      exceptId: widget.student?.id,
    );
    if (taken) {
      setState(() => saving = false);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Roll number ${rollNumber.text.trim()} is already used'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    if (isEditing) {
      await controller.update(
        widget.student!.copyWith(
          name: name.text.trim(),
          rollNumber: rollNumber.text.trim(),
          registrationNumber: registrationNumber.text.trim(),
          email: email.text.trim(),
          phone: phone.text.trim(),
          department: department,
          semester: semester,
          address: address.text.trim(),
          notes: notes.text.trim(),
        ),
      );
    } else {
      await controller.create(
        name: name.text,
        rollNumber: rollNumber.text,
        registrationNumber: registrationNumber.text,
        email: email.text,
        phone: phone.text,
        department: department,
        semester: semester,
        address: address.text,
        notes: notes.text,
      );
    }

    if (!mounted) return;
    Navigator.pop(context, true);
  }

  String? _required(String? value, String label) =>
      (value == null || value.trim().isEmpty) ? '$label is required' : null;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(isEditing ? 'Edit Student' : 'Add Student'),
      ),
      body: Form(
        key: formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
          children: [
            TextFormField(
              controller: name,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(
                labelText: 'Full name *',
                prefixIcon: Icon(Icons.person_outline),
              ),
              validator: (v) => _required(v, 'Name'),
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: rollNumber,
              decoration: const InputDecoration(
                labelText: 'Roll number *',
                prefixIcon: Icon(Icons.badge_outlined),
                helperText: 'Must be unique',
              ),
              validator: (v) => _required(v, 'Roll number'),
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: registrationNumber,
              decoration: const InputDecoration(
                labelText: 'Registration number *',
                prefixIcon: Icon(Icons.confirmation_number_outlined),
              ),
              validator: (v) => _required(v, 'Registration number'),
            ),
            const SizedBox(height: 14),
            DropdownButtonFormField<String>(
              initialValue: department,
              isExpanded: true,
              decoration: const InputDecoration(
                labelText: 'Department',
                prefixIcon: Icon(Icons.apartment_outlined),
              ),
              items: [
                for (final d in departments)
                  DropdownMenuItem(value: d, child: Text(d)),
              ],
              onChanged: (value) => setState(() => department = value!),
            ),
            const SizedBox(height: 14),
            DropdownButtonFormField<int>(
              initialValue: semester,
              decoration: const InputDecoration(
                labelText: 'Semester',
                prefixIcon: Icon(Icons.timeline_outlined),
              ),
              items: [
                for (var s = 1; s <= 8; s++)
                  DropdownMenuItem(value: s, child: Text('Semester $s')),
              ],
              onChanged: (value) => setState(() => semester = value!),
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: email,
              keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(
                labelText: 'Email',
                prefixIcon: Icon(Icons.mail_outline),
              ),
              validator: (value) {
                final text = value?.trim() ?? '';
                if (text.isEmpty) return null;
                final valid = RegExp(r'^[\w.\-+]+@[\w\-]+\.[\w.\-]+$')
                    .hasMatch(text);
                return valid ? null : 'Enter a valid email address';
              },
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: phone,
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(
                labelText: 'Phone',
                prefixIcon: Icon(Icons.phone_outlined),
              ),
              validator: (value) {
                final text = value?.trim() ?? '';
                if (text.isEmpty) return null;
                return text.length < 7 ? 'Enter a valid phone number' : null;
              },
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: address,
              maxLines: 2,
              decoration: const InputDecoration(
                labelText: 'Address',
                alignLabelWithHint: true,
              ),
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: notes,
              maxLines: 3,
              decoration: const InputDecoration(
                labelText: 'Notes',
                alignLabelWithHint: true,
              ),
            ),
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: saving ? null : _save,
              icon: saving
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(Icons.save_outlined),
              label: Text(isEditing ? 'Update Student' : 'Save Student'),
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(50),
              ),
            ),
            const SizedBox(height: 10),
            const Text(
              'Saved to this device immediately, then uploaded to the cloud '
              'automatically when a connection is available.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12, color: Colors.grey),
            ),
          ],
        ),
      ),
    );
  }
}

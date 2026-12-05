/// Where a record stands with the cloud database.
enum SyncStatus {
  /// Saved locally, not yet sent to the server.
  pending,

  /// Currently being uploaded.
  syncing,

  /// Local copy matches the server.
  synced,

  /// The last upload attempt failed; it will be retried.
  failed;

  String get label => switch (this) {
        SyncStatus.pending => 'Pending',
        SyncStatus.syncing => 'Syncing',
        SyncStatus.synced => 'Synced',
        SyncStatus.failed => 'Failed',
      };

  static SyncStatus parse(String? value) => SyncStatus.values.firstWhere(
        (status) => status.name == value,
        orElse: () => SyncStatus.pending,
      );
}

/// One student record.
///
/// [id] is a UUID generated on the device when the record is created. It is
/// also the primary key on the server, which is what makes syncing safe to
/// repeat: re-sending a record updates the same row instead of creating a
/// duplicate.
class Student {
  final String id;
  final String name;
  final String rollNumber;
  final String registrationNumber;
  final String email;
  final String phone;
  final String department;
  final int semester;
  final String address;
  final String notes;

  /// Soft delete. Deleted rows stay in both databases so the deletion can
  /// travel to the server and to other devices.
  final bool isDeleted;

  /// Last local modification, in UTC. Drives conflict resolution.
  final DateTime updatedAt;
  final DateTime createdAt;

  final SyncStatus syncStatus;
  final String? lastError;

  const Student({
    required this.id,
    required this.name,
    required this.rollNumber,
    required this.registrationNumber,
    this.email = '',
    this.phone = '',
    this.department = '',
    this.semester = 1,
    this.address = '',
    this.notes = '',
    this.isDeleted = false,
    required this.updatedAt,
    required this.createdAt,
    this.syncStatus = SyncStatus.pending,
    this.lastError,
  });

  Student copyWith({
    String? name,
    String? rollNumber,
    String? registrationNumber,
    String? email,
    String? phone,
    String? department,
    int? semester,
    String? address,
    String? notes,
    bool? isDeleted,
    DateTime? updatedAt,
    SyncStatus? syncStatus,
    String? lastError,
    bool clearError = false,
  }) =>
      Student(
        id: id,
        name: name ?? this.name,
        rollNumber: rollNumber ?? this.rollNumber,
        registrationNumber: registrationNumber ?? this.registrationNumber,
        email: email ?? this.email,
        phone: phone ?? this.phone,
        department: department ?? this.department,
        semester: semester ?? this.semester,
        address: address ?? this.address,
        notes: notes ?? this.notes,
        isDeleted: isDeleted ?? this.isDeleted,
        updatedAt: updatedAt ?? this.updatedAt,
        createdAt: createdAt,
        syncStatus: syncStatus ?? this.syncStatus,
        lastError: clearError ? null : (lastError ?? this.lastError),
      );

  // ----------------------------------------------------------- local SQLite

  Map<String, Object?> toLocalMap() => {
        'id': id,
        'name': name,
        'roll_number': rollNumber,
        'registration_number': registrationNumber,
        'email': email,
        'phone': phone,
        'department': department,
        'semester': semester,
        'address': address,
        'notes': notes,
        'is_deleted': isDeleted ? 1 : 0,
        'updated_at': updatedAt.toUtc().toIso8601String(),
        'created_at': createdAt.toUtc().toIso8601String(),
        'sync_status': syncStatus.name,
        'last_error': lastError,
      };

  factory Student.fromLocalMap(Map<String, Object?> map) => Student(
        id: map['id'] as String,
        name: map['name'] as String,
        rollNumber: map['roll_number'] as String,
        registrationNumber: map['registration_number'] as String,
        email: (map['email'] as String?) ?? '',
        phone: (map['phone'] as String?) ?? '',
        department: (map['department'] as String?) ?? '',
        semester: (map['semester'] as int?) ?? 1,
        address: (map['address'] as String?) ?? '',
        notes: (map['notes'] as String?) ?? '',
        isDeleted: ((map['is_deleted'] as int?) ?? 0) == 1,
        updatedAt: DateTime.parse(map['updated_at'] as String).toUtc(),
        createdAt: DateTime.parse(map['created_at'] as String).toUtc(),
        syncStatus: SyncStatus.parse(map['sync_status'] as String?),
        lastError: map['last_error'] as String?,
      );

  // --------------------------------------------------------- Supabase rows

  /// The payload sent to Supabase. Sync bookkeeping stays on the device.
  Map<String, Object?> toRemoteMap() => {
        'id': id,
        'name': name,
        'roll_number': rollNumber,
        'registration_number': registrationNumber,
        'email': email,
        'phone': phone,
        'department': department,
        'semester': semester,
        'address': address,
        'notes': notes,
        'is_deleted': isDeleted,
        'updated_at': updatedAt.toUtc().toIso8601String(),
        'created_at': createdAt.toUtc().toIso8601String(),
      };

  /// A row pulled from Supabase is, by definition, already in sync.
  factory Student.fromRemoteMap(Map<String, dynamic> map) => Student(
        id: map['id'] as String,
        name: (map['name'] as String?) ?? '',
        rollNumber: (map['roll_number'] as String?) ?? '',
        registrationNumber: (map['registration_number'] as String?) ?? '',
        email: (map['email'] as String?) ?? '',
        phone: (map['phone'] as String?) ?? '',
        department: (map['department'] as String?) ?? '',
        semester: (map['semester'] as num?)?.toInt() ?? 1,
        address: (map['address'] as String?) ?? '',
        notes: (map['notes'] as String?) ?? '',
        isDeleted: (map['is_deleted'] as bool?) ?? false,
        updatedAt: DateTime.parse(map['updated_at'] as String).toUtc(),
        createdAt: DateTime.parse(
          (map['created_at'] as String?) ?? map['updated_at'] as String,
        ).toUtc(),
        syncStatus: SyncStatus.synced,
      );
}

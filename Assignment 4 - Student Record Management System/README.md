# Assignment 4 — Student Record Management System

**CSC303 – Mobile Application Development · Assignment No. 4 (CLO-3)**

A Flutter student records app that keeps working with no internet. Records are
written to a local SQLite database first and synchronised with a **Supabase**
cloud database in the background whenever a connection is available.

## Features

**1. Student management**
Add, view, search, update and delete students. Each record holds name, roll
number, registration number, email, phone, department, semester, address and
notes.

**2. Local database**
Every read and write goes through SQLite on the device, so the whole app —
including creating and editing records — works offline.

**3. Cloud integration**
A `students` table in Supabase mirrors the local data, reached through the
Supabase client with the project's anon key.

**4. Automatic background synchronisation**
Sync runs on its own at four moments: app start, immediately after any local
edit, every 30 seconds while online, and the moment the connection returns.
No button press is needed.

**5. Sync status**
Shown both per record (**Pending / Syncing / Synced / Failed** badge on each
row and on the detail screen) and overall in the app bar. A dedicated
Synchronisation screen breaks down the counts, lists the upload queue and
shows the last error.

**6. Data reliability**
See the section below.

**7. User interface**
Material 3, responsive, with form validation, an offline banner, pull to
refresh, and undo on delete.

## How syncing stays reliable

| Risk | How it is handled |
|---|---|
| Duplicate records after a retry | The id is a UUID generated **on the device**, and the server upserts on that primary key. Re-sending a record updates the same row. |
| Record lost on a failed upload | Nothing is ever removed from the local database because of a sync. A failed push marks the rows `failed` with the error and the next run retries them. |
| Deletions coming back | Deletes are soft (`is_deleted`). The tombstone syncs to the server, so the removal travels instead of the row reappearing on the next pull. |
| A newer local edit being overwritten | A record that has not finished uploading is skipped during the pull. Otherwise the newer `updated_at` wins. |
| Half-applied batch after a crash | Incoming rows are applied in a single SQLite transaction. |
| Two syncs overlapping | The engine refuses to start a second pass; a change that lands mid-run queues one more pass instead. |
| Rows skipped by clock drift | The pull watermark comes from the server's own `updated_at`, never the device clock. |
| Network says "connected" but the server is down | Each run pings the table first and falls back to offline if it cannot be reached. |
| Platform cannot report connectivity | Sync still runs on its timer and lets the request itself decide. |

## Project structure

```
lib/
  main.dart                           entry point, theme, Provider setup
  config.dart                         Supabase URL and key
  models/student.dart                 record + SyncStatus, local/remote mapping
  db/local_database.dart              SQLite schema and queries
  services/remote_api.dart            Supabase reads and upserts
  services/connectivity_service.dart  network watcher
  sync/sync_engine.dart               push / pull, retries, conflict rules
  state/student_controller.dart       CRUD the UI talks to
  screens/student_list_screen.dart    list, search, delete
  screens/student_form_screen.dart    add / edit with validation
  screens/student_detail_screen.dart  full record
  screens/sync_screen.dart            sync status and upload queue
  widgets/sync_widgets.dart           status badges and app-bar indicator
supabase/migrations/                  the students table, indexes and policies
test/widget_test.dart                 13 tests
```

## Database

**Local (SQLite)** — `students` plus a `sync_meta` table holding the pull
watermark. The local table carries two extra columns the server does not need:
`sync_status` and `last_error`.

**Cloud (Supabase / Postgres)**

| Column | Type |
|---|---|
| `id` | uuid, primary key (generated on the device) |
| `name`, `roll_number`, `registration_number` | text |
| `email`, `phone`, `department`, `address`, `notes` | text |
| `semester` | integer |
| `is_deleted` | boolean |
| `updated_at`, `created_at` | timestamptz |

The migration is in `supabase/migrations/`, including the index on
`updated_at` that the incremental pull relies on.

## Configuration

`lib/config.dart` holds the connection settings. Override them without
changing code:

```bash
flutter run \
  --dart-define=SUPABASE_URL=https://your-project.supabase.co \
  --dart-define=SUPABASE_ANON_KEY=your_anon_key
```

The committed default points at a local Supabase stack (`supabase start`),
which is what the screenshots were taken against. On the Android emulator the
host is `10.0.2.2`, not `localhost`.

To recreate the backend:

```bash
cd supabase && supabase start   # applies the migration automatically
```

## Running it

```bash
flutter pub get
flutter run
flutter test
```

## Screenshots

### Application

| Empty state | Add student |
|---|---|
| ![Empty](screenshots/01_empty.png) | ![Add](screenshots/02_add_student.png) |

| Student list (synced) | Student details |
|---|---|
| ![List](screenshots/03_student_list.png) | ![Details](screenshots/04_student_detail.png) |

| Edit student | Search |
|---|---|
| ![Edit](screenshots/09_edit_student.png) | ![Search](screenshots/10_search.png) |

| Delete confirmation | All records synced |
|---|---|
| ![Delete](screenshots/11_delete_confirm.png) | ![Synced](screenshots/08_all_synced.png) |

### Offline and synchronisation

Added while disconnected — saved locally and marked **Pending**, with the
offline banner shown:

![Offline](screenshots/05_offline_pending.png)

Sync screen while offline, with the record waiting in the upload queue:

![Sync offline](screenshots/06_sync_status_offline.png)

After the connection returned, the queue cleared on its own — no manual sync:

![Sync synced](screenshots/07_sync_status_synced.png)

### Backend database (Supabase)

The same records on the server, including the one created while offline:

![Supabase records](screenshots/12_supabase_records.png)

The sync columns on the server — `semester` 5 is an edit that was made in the
app and synced up, and `is_deleted` carries the soft-delete flag:

![Supabase columns](screenshots/13_supabase_sync_columns.png)

Act as a senior Flutter developer. I added a `patients` folder (data, views,
widgets, schema.sql) to my odf_ai app. It has not been compiled or run.

Save tokens
- Read only the patients folder, core/constants, sidebar, routing, pubspec.yaml
  and any existing database code.
- Do not scan the whole project, run the app, run flutter analyze or run tests.
- Edit only needed lines. Do not print whole files. Reply briefly.

Tasks
1. Connect "Patient Archive" in my sidebar to PatientsView. Create the repository
   once, above the page, and pass it in, so data survives page switches.
2. Check imports and constant names; fix mismatches.
3. Add SqlitePatientRepository implementing PatientRepository, using schema.sql.
   - Use my existing database setup if there is one. If not, ask me before adding
     packages (for desktop, suggest sqflite_common_ffi, path, path_provider).
   - Run PRAGMA foreign_keys = ON on every connection.
   - Save with Patient.toMap() and parameterized queries only.
   - Load with:
     SELECT p.*, COUNT(s.id) AS session_count,
            MAX(s.session_date) AS last_session_date
     FROM patient p LEFT JOIN session s ON s.patient_id = p.id
     GROUP BY p.id ORDER BY p.created_at DESC;
4. Handle database errors with a clear message and a retry button.

Rules
- Do not change the schema without asking. It has no patient code column, so
  "Patient ID" shows the first part of the UUID.
- Keep views small, UI in widgets/, and my app colors.
- Opening a patient record is not built yet; leave the arrow disabled.
- No fake patients.

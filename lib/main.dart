import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:odf_ai/core/constants/app_colors.dart';
import 'package:odf_ai/core/constants/app_constants.dart';
import 'package:odf_ai/core/database/app_database.dart';
import 'package:odf_ai/core/database/db_exception.dart';
import 'package:odf_ai/core/database/file_store.dart';
import 'package:odf_ai/core/database/sqlite_settings_repository.dart';
import 'package:odf_ai/core/state/app_state.dart';
import 'package:odf_ai/core/widgets/app_sidebar.dart';
import 'package:odf_ai/core/widgets/confirm_dialog.dart';
import 'package:odf_ai/core/widgets/database_error_screen.dart';
import 'package:odf_ai/core/widgets/error_state.dart';
import 'package:odf_ai/features/ai_analysis/data/sqlite_session_repository.dart';
import 'package:odf_ai/features/ai_analysis/views/ai_analysis_view.dart';
import 'package:odf_ai/features/patient_archive/data/sqlite_patient_repository.dart';
import 'package:odf_ai/features/patient_archive/views/patients_view.dart';
import 'package:odf_ai/features/reports/data/sqlite_report_repository.dart';
import 'package:odf_ai/features/reports/views/reports_view.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  AppDatabase.initDesktopFactory();

  try {
    await AppDatabase.instance.open();
    final state = AppState(
      patients: SqlitePatientRepository(),
      sessions: SqliteSessionRepository(),
      reports: SqliteReportRepository(),
      settings: SqliteSettingsRepository(),
      fileStore: AppDatabase.instance.fileStore,
    );
    runApp(OdfAiApp(appState: state));
  } on DatabaseCorruptedException catch (e) {
    runApp(OdfAiApp(corruptedDatabasePath: e.databasePath));
  } on AppDatabaseException catch (e) {
    runApp(OdfAiApp(startupError: e.message));
  } catch (_) {
    runApp(const OdfAiApp(startupError: 'Could not initialize the local database.'));
  }
}

class OdfAiApp extends StatefulWidget {
  const OdfAiApp({
    super.key,
    this.appState,
    this.corruptedDatabasePath,
    this.startupError,
  });

  final AppState? appState;
  final String? corruptedDatabasePath;
  final String? startupError;

  @override
  State<OdfAiApp> createState() => _OdfAiAppState();
}

class _OdfAiAppState extends State<OdfAiApp> {
  AppState? _ownedState;
  late final AppLifecycleListener _lifecycleListener;

  @override
  void initState() {
    super.initState();
    _lifecycleListener = AppLifecycleListener(
      onExitRequested: () async {
        await AppDatabase.instance.close();
        return ui.AppExitResponse.exit;
      },
    );
    if (widget.appState == null &&
        widget.corruptedDatabasePath == null &&
        widget.startupError == null) {
      _initFallbackState();
    }
  }

  Future<void> _initFallbackState() async {
    AppDatabase.initDesktopFactory();
    final store = await FileStore.defaultStore();
    final db = await AppDatabase.openForTesting(fileStore: store);
    if (!mounted) {
      await db.close();
      return;
    }
    setState(() {
      _ownedState = AppState(
        patients: SqlitePatientRepository(appDatabase: db),
        sessions: SqliteSessionRepository(appDatabase: db),
        reports: SqliteReportRepository(appDatabase: db),
        settings: SqliteSettingsRepository(appDatabase: db),
        fileStore: db.fileStore,
      );
    });
  }

  @override
  void dispose() {
    _lifecycleListener.dispose();
    _ownedState?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: AppColors.brandBlue,
    ).copyWith(
      primary: AppColors.brandBlue,
      onPrimary: AppColors.surface,
      surface: AppColors.surface,
    );

    final theme = ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: AppColors.background,
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.brandBlue,
          foregroundColor: AppColors.surface,
        ),
      ),
    );

    if (widget.corruptedDatabasePath != null) {
      return MaterialApp(
        title: AppConstants.appName,
        debugShowCheckedModeBanner: false,
        theme: theme,
        home: DatabaseErrorScreen(databasePath: widget.corruptedDatabasePath!),
      );
    }

    if (widget.startupError != null) {
      return MaterialApp(
        title: AppConstants.appName,
        debugShowCheckedModeBanner: false,
        theme: theme,
        home: Scaffold(
          backgroundColor: AppColors.background,
          body: ErrorState(message: widget.startupError!),
        ),
      );
    }

    final state = widget.appState ?? _ownedState;
    if (state == null) {
      return MaterialApp(
        title: AppConstants.appName,
        debugShowCheckedModeBanner: false,
        theme: theme,
        home: const Scaffold(
          backgroundColor: AppColors.background,
          body: Center(child: CircularProgressIndicator()),
        ),
      );
    }

    return AppStateScope(
      state: state,
      child: MaterialApp(
        title: AppConstants.appName,
        debugShowCheckedModeBanner: false,
        theme: theme,
        home: const _SidebarPreviewShell(),
      ),
    );
  }
}

class _SidebarPreviewShell extends StatelessWidget {
  const _SidebarPreviewShell();

  Future<void> _handleDestinationSelected(
    BuildContext context,
    AppState appState,
    SidebarDestination destination,
  ) async {
    if (destination == appState.currentDestination) {
      if (destination == SidebarDestination.patients &&
          appState.selectedDetailsPatientId != null) {
        appState.closePatientDetails();
      }
      return;
    }

    if (appState.currentDestination == SidebarDestination.aiAnalysis &&
        appState.hasUnsavedAnalysis) {
      final leave = await ConfirmDialog.show(
        context,
        title: 'Leave AI Analysis?',
        message: 'Unsaved landmark edits are still pending. Leave anyway?',
        confirmLabel: 'Leave',
        cancelLabel: 'Stay',
      );
      if (!leave) return;
    }

    appState.setDestination(destination);
  }

  @override
  Widget build(BuildContext context) {
    final appState = AppStateScope.of(context);
    final selected = appState.currentDestination;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: Row(
        children: [
          AppSidebar(
            selected: selected,
            onSelected: (destination) =>
                _handleDestinationSelected(context, appState, destination),
          ),
          Expanded(
            child: switch (selected) {
              SidebarDestination.aiAnalysis => const AiAnalysisView(),
              SidebarDestination.reports => const ReportsView(),
              SidebarDestination.patients => const PatientsView(),
              _ => const _SidebarPlaceholder(),
            },
          ),
        ],
      ),
    );
  }
}

class _SidebarPlaceholder extends StatelessWidget {
  const _SidebarPlaceholder();

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Text('This section is not available yet.'),
    );
  }
}

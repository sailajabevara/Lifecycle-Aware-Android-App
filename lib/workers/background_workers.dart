import 'dart:async';
import 'package:workmanager/workmanager.dart';
import '../utils/constants.dart';
import '../utils/file_logger.dart';
import '../database/state_database.dart';

/// Entry point invoked by the WorkManager plugin in the background
/// isolate. Must be a top-level or static function annotated with
/// @pragma('vm:entry-point').
@pragma('vm:entry-point')
void callbackDispatcher() {
  Workmanager().executeTask((task, inputData) async {
    final stopwatch = Stopwatch()..start();
    bool success = true;
    try {
      switch (task) {
        case AppConstants.syncDataTask:
          await _runSyncDataTask();
          break;
        case AppConstants.cleanupTask:
          await _runCleanupTask();
          break;
        case AppConstants.healthCheckTask:
          await _runHealthCheckTask();
          break;
        default:
          success = false;
      }
    } catch (e) {
      success = false;
    } finally {
      stopwatch.stop();
      await FileLogger.appendJsonEntry(
        fileName: AppConstants.workerExecutionsFile,
        listKey: 'executions',
        entry: {
          'taskName': task,
          'timestamp': DateTime.now().toUtc().toIso8601String(),
          'success': success,
          'duration_ms': stopwatch.elapsedMilliseconds,
        },
      );
    }
    return Future.value(success);
  });
}

Future<void> _runSyncDataTask() async {
  // No real backend required: simulate a data sync by writing a
  // timestamped marker into the state database.
  await StateDatabase.instance.saveState(
    'last_sync_timestamp',
    DateTime.now().toUtc().toIso8601String(),
  );
}

Future<void> _runCleanupTask() async {
  // Simulate cleanup by trimming the worker_executions log if it grows
  // too large (keep the most recent 500 entries).
  final data = await FileLogger.readJson(AppConstants.workerExecutionsFile);
  if (data != null && data['executions'] is List) {
    final list = data['executions'] as List;
    if (list.length > 500) {
      data['executions'] = list.sublist(list.length - 500);
      await FileLogger.writeJson(
        fileName: AppConstants.workerExecutionsFile,
        data: data,
      );
    }
  }
}

Future<void> _runHealthCheckTask() async {
  await StateDatabase.instance.saveState(
    'last_health_check',
    DateTime.now().toUtc().toIso8601String(),
  );
}

/// Registers the WorkManager plugin and schedules the three periodic
/// background tasks at their required frequencies.
class BackgroundWorkerManager {
  static Future<void> initializeAndSchedule() async {
    await Workmanager().initialize(callbackDispatcher, isInDebugMode: false);

    await Workmanager().registerPeriodicTask(
      AppConstants.syncDataTask,
      AppConstants.syncDataTask,
      frequency: const Duration(minutes: 15),
      existingWorkPolicy: ExistingWorkPolicy.keep,
    );

    await Workmanager().registerPeriodicTask(
      AppConstants.cleanupTask,
      AppConstants.cleanupTask,
      frequency: const Duration(hours: 24),
      existingWorkPolicy: ExistingWorkPolicy.keep,
    );

    await Workmanager().registerPeriodicTask(
      AppConstants.healthCheckTask,
      AppConstants.healthCheckTask,
      frequency: const Duration(minutes: 30),
      existingWorkPolicy: ExistingWorkPolicy.keep,
    );
  }

  static Future<void> cancelAll() async {
    await Workmanager().cancelAll();
  }
}

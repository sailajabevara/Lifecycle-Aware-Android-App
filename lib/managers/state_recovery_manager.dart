import 'dart:async';
import '../utils/constants.dart';
import '../utils/file_logger.dart';
import '../database/state_database.dart';

/// Periodically writes a full snapshot of app state (navigation stack,
/// form data, scroll positions) to app_data/state_snapshot.json, and
/// restores it on cold start after a process death.
class StateRecoveryManager {
  StateRecoveryManager._internal();
  static final StateRecoveryManager instance =
      StateRecoveryManager._internal();

  Timer? _snapshotTimer;

  List<String> navigationStack = [];
  Map<String, dynamic> formData = {};
  Map<String, dynamic> scrollPositions = {};

  void startPeriodicSnapshots({
    Duration interval = const Duration(seconds: 10),
  }) {
    _snapshotTimer?.cancel();
    _snapshotTimer = Timer.periodic(interval, (_) => saveSnapshot());
  }

  void stopPeriodicSnapshots() {
    _snapshotTimer?.cancel();
  }

  Future<void> saveSnapshot() async {
    final snapshot = {
      'navigationStack': navigationStack,
      'formData': formData,
      'scrollPositions': scrollPositions,
      'savedAt': DateTime.now().toUtc().toIso8601String(),
    };

    await FileLogger.writeJson(
      fileName: AppConstants.stateSnapshotFile,
      data: snapshot,
    );

    // Also persist a compact copy in SQLite as a secondary durability layer.
    await StateDatabase.instance.saveState(
      'state_snapshot',
      snapshot.toString(),
    );
  }

  /// Restores the last saved snapshot (called on app start, particularly
  /// after the process was killed by the OS and later relaunched).
  Future<bool> restoreFromSnapshot() async {
    final data = await FileLogger.readJson(AppConstants.stateSnapshotFile);
    if (data == null) return false;

    navigationStack = List<String>.from(data['navigationStack'] ?? []);
    formData = Map<String, dynamic>.from(data['formData'] ?? {});
    scrollPositions = Map<String, dynamic>.from(data['scrollPositions'] ?? {});

    await FileLogger.appendLogLine(
      eventType: 'state_restored',
      metadata: {
        'navigationStackDepth': navigationStack.length,
        'formFieldCount': formData.length,
      },
    );

    return true;
  }

  void updateFormField(String key, dynamic value) {
    formData[key] = value;
  }

  void updateScrollPosition(String routeName, double offset) {
    scrollPositions[routeName] = offset;
  }

  void pushRoute(String routeName) {
    navigationStack.add(routeName);
  }

  void popRoute() {
    if (navigationStack.isNotEmpty) navigationStack.removeLast();
  }
}

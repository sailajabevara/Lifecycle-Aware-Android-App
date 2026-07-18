/// Central place for all shared constants: file names, keys, channel IDs.
class AppConstants {
  AppConstants._();

  // Data directory (relative to app documents directory)
  static const String appDataDirName = 'app_data';

  // Log / snapshot files
  static const String lifecycleEventsLogFile = 'lifecycle_events.log';
  static const String workerExecutionsFile = 'worker_executions.json';
  static const String configChangesFile = 'config_changes.json';
  static const String scheduledAlarmsFile = 'scheduled_alarms.json';
  static const String stateSnapshotFile = 'state_snapshot.json';

  // Database
  static const String databaseName = 'app.db';
  static const String appStateTable = 'app_state';

  // Foreground service
  static const String foregroundServiceName = 'LifecycleMasterForegroundService';
  static const String foregroundServiceChannelId = 'foreground_service_channel';
  static const String serviceUptimeKey = 'service_total_uptime_seconds';

  // Platform channels
  static const String foregroundServiceChannel =
      'com.example.lifecycle_master/foreground_service';
  static const String alarmServiceChannel =
      'com.example.lifecycle_master/alarm_service';

  // WorkManager task names
  static const String syncDataTask = 'syncDataTask';
  static const String cleanupTask = 'cleanupTask';
  static const String healthCheckTask = 'healthCheckTask';
}

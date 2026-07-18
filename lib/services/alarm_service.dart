import 'package:flutter/services.dart';
import '../utils/constants.dart';
import '../utils/file_logger.dart';

/// Wraps the native Android AlarmManager (setExactAndAllowWhileIdle) via a
/// platform channel to schedule exact alarms, and logs every scheduled
/// alarm to app_data/scheduled_alarms.json.
class AlarmService {
  AlarmService._internal();
  static final AlarmService instance = AlarmService._internal();

  static const MethodChannel _channel =
      MethodChannel(AppConstants.alarmServiceChannel);

  /// Schedules a native exact alarm for [alarmTime], identified by [alarmId].
  Future<void> scheduleExactAlarm({
    required DateTime alarmTime,
    required String alarmId,
  }) async {
    final createdAt = DateTime.now().toUtc();
    try {
      await _channel.invokeMethod('scheduleExactAlarm', {
        'alarmId': alarmId,
        'triggerAtMillis': alarmTime.toUtc().millisecondsSinceEpoch,
      });
    } on PlatformException catch (e) {
      await FileLogger.appendLogLine(
        eventType: 'exact_alarm_error',
        metadata: {'alarmId': alarmId, 'error': e.message ?? 'unknown'},
      );
    }

    await FileLogger.appendJsonEntry(
      fileName: AppConstants.scheduledAlarmsFile,
      listKey: 'alarms',
      entry: {
        'id': alarmId,
        'scheduledTime': alarmTime.toUtc().toIso8601String(),
        'triggered': false,
        'createdAt': createdAt.toIso8601String(),
      },
    );

    await FileLogger.appendLogLine(
      eventType: 'exact_alarm_scheduled',
      metadata: {
        'alarmId': alarmId,
        'scheduledTime': alarmTime.toUtc().toIso8601String(),
      },
    );
  }

  /// Called (via a platform-side callback / MethodChannel invocation from
  /// native code) when a previously scheduled alarm actually fires.
  Future<void> markAlarmTriggered(String alarmId) async {
    await FileLogger.appendLogLine(
      eventType: 'exact_alarm_triggered',
      metadata: {'alarmId': alarmId},
    );
  }

  Future<void> cancelAlarm(String alarmId) async {
    try {
      await _channel.invokeMethod('cancelExactAlarm', {'alarmId': alarmId});
    } on PlatformException catch (e) {
      await FileLogger.appendLogLine(
        eventType: 'exact_alarm_cancel_error',
        metadata: {'alarmId': alarmId, 'error': e.message ?? 'unknown'},
      );
    }
  }
}

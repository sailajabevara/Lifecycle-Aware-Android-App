import 'dart:async';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../utils/constants.dart';
import '../utils/file_logger.dart';

/// Dart-side controller for the native Android foreground service
/// (LifecycleMasterForegroundService). Talks to native code over a
/// MethodChannel and tracks cumulative uptime in SharedPreferences under
/// the key `service_total_uptime_seconds`.
class ForegroundServiceController {
  ForegroundServiceController._internal();
  static final ForegroundServiceController instance =
      ForegroundServiceController._internal();

  static const MethodChannel _channel =
      MethodChannel(AppConstants.foregroundServiceChannel);

  Timer? _uptimeTicker;
  bool isRunning = false;

  /// Starts the native foreground service `LifecycleMasterForegroundService`
  /// and shows a persistent notification on channel
  /// `foreground_service_channel`.
  Future<void> start() async {
    try {
      await _channel.invokeMethod('startForegroundService', {
        'serviceName': AppConstants.foregroundServiceName,
        'channelId': AppConstants.foregroundServiceChannelId,
      });
      isRunning = true;
      _startUptimeTracking();
      await FileLogger.appendLogLine(
        eventType: 'foreground_service_started',
        metadata: {'serviceName': AppConstants.foregroundServiceName},
      );
    } on PlatformException catch (e) {
      await FileLogger.appendLogLine(
        eventType: 'foreground_service_error',
        metadata: {'error': e.message ?? 'unknown'},
      );
    }
  }

  Future<void> stop() async {
    _uptimeTicker?.cancel();
    isRunning = false;
    try {
      await _channel.invokeMethod('stopForegroundService');
      await FileLogger.appendLogLine(
        eventType: 'foreground_service_stopped',
        metadata: {'serviceName': AppConstants.foregroundServiceName},
      );
    } on PlatformException catch (e) {
      await FileLogger.appendLogLine(
        eventType: 'foreground_service_error',
        metadata: {'error': e.message ?? 'unknown'},
      );
    }
  }

  void _startUptimeTracking() {
    _uptimeTicker?.cancel();
    _uptimeTicker = Timer.periodic(const Duration(seconds: 1), (_) async {
      final prefs = await SharedPreferences.getInstance();
      final current = prefs.getInt(AppConstants.serviceUptimeKey) ?? 0;
      await prefs.setInt(AppConstants.serviceUptimeKey, current + 1);
    });
  }

  Future<int> getTotalUptimeSeconds() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt(AppConstants.serviceUptimeKey) ?? 0;
  }
}

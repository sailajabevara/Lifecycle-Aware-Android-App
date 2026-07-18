import 'dart:async';
import 'package:flutter/material.dart';
import '../utils/file_logger.dart';

/// Represents the possible high-level lifecycle states we track,
/// mapped from Flutter's [AppLifecycleState].
enum AppLifecycleStatus { resumed, inactive, paused, detached, hidden }

/// Observes Flutter's app lifecycle via [WidgetsBindingObserver] and
/// exposes state, timestamps, and configuration-change counters to the
/// rest of the app (via [ChangeNotifier] so widgets can listen).
class LifecycleManager extends ChangeNotifier with WidgetsBindingObserver {
  AppLifecycleStatus lifecycleState = AppLifecycleStatus.resumed;
  DateTime? lastPauseTimestamp;
  DateTime? lastResumeTimestamp;
  int configurationChangeCount = 0;

  final List<Map<String, dynamic>> eventTimeline = [];

  void attach() {
    WidgetsBinding.instance.addObserver(this);
  }

  void detach() {
    WidgetsBinding.instance.removeObserver(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    switch (state) {
      case AppLifecycleState.resumed:
        onAppResumed();
        break;
      case AppLifecycleState.inactive:
        onAppInactive();
        break;
      case AppLifecycleState.paused:
        onAppPaused();
        break;
      case AppLifecycleState.detached:
        onAppDetached();
        break;
      case AppLifecycleState.hidden:
        onAppHidden();
        break;
    }
  }

  void onAppResumed() {
    lifecycleState = AppLifecycleStatus.resumed;
    lastResumeTimestamp = DateTime.now();
    _recordEvent('app_resumed', {});
    notifyListeners();
  }

  void onAppPaused() {
    lifecycleState = AppLifecycleStatus.paused;
    lastPauseTimestamp = DateTime.now();
    _recordEvent('app_paused', {});
    notifyListeners();
  }

  void onAppInactive() {
    lifecycleState = AppLifecycleStatus.inactive;
    _recordEvent('app_inactive', {});
    notifyListeners();
  }

  void onAppDetached() {
    lifecycleState = AppLifecycleStatus.detached;
    _recordEvent('app_detached', {});
    notifyListeners();
  }

  void onAppHidden() {
    lifecycleState = AppLifecycleStatus.hidden;
    _recordEvent('app_hidden', {});
    notifyListeners();
  }

  /// Called by [ConfigurationHandler] whenever a config change (orientation,
  /// theme, locale, font scale) is detected.
  void registerConfigurationChange() {
    configurationChangeCount++;
    notifyListeners();
  }

  void _recordEvent(String type, Map<String, dynamic> metadata) {
    final entry = {
      'type': type,
      'timestamp': DateTime.now().toUtc().toIso8601String(),
      ...metadata,
    };
    eventTimeline.insert(0, entry);
    if (eventTimeline.length > 200) {
      eventTimeline.removeLast();
    }
    // Fire-and-forget file logging; failures must never crash the app.
    unawaited(FileLogger.appendLogLine(eventType: type, metadata: metadata));
  }
}

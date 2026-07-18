import 'package:flutter/material.dart';
import 'constants.dart';
import 'file_logger.dart';
import '../managers/lifecycle_manager.dart';

/// Detects and logs configuration changes (orientation, theme, locale,
/// font scale) to app_data/config_changes.json, and notifies the
/// [LifecycleManager] so its configurationChangeCount stays in sync.
class ConfigurationHandler extends WidgetsBindingObserver {
  ConfigurationHandler({required this.lifecycleManager});

  final LifecycleManager lifecycleManager;

  Orientation? _lastOrientation;
  Brightness? _lastBrightness;
  Locale? _lastLocale;
  double? _lastFontScale;

  void attach() {
    WidgetsBinding.instance.addObserver(this);
  }

  void detach() {
    WidgetsBinding.instance.removeObserver(this);
  }

  /// Call once after the first frame to seed baseline values.
  void captureBaseline(BuildContext context) {
    final mq = MediaQuery.of(context);
    _lastOrientation = mq.orientation;
    _lastBrightness = mq.platformBrightness;
    _lastFontScale = mq.textScaler.scale(1.0);
    _lastLocale = View.of(context).platformDispatcher.locale;
  }

  @override
  void didChangeMetrics() {
    // Triggered on orientation/size changes; actual comparison happens
    // in didChangeAppLifecycleState-adjacent hooks or via a wrapping
    // widget that calls checkForChanges(context) on rebuild.
  }

  @override
  void didChangePlatformBrightness() {
    final newBrightness =
        WidgetsBinding.instance.platformDispatcher.platformBrightness;
    if (_lastBrightness != null && _lastBrightness != newBrightness) {
      onThemeChanged(_lastBrightness!, newBrightness);
    }
    _lastBrightness = newBrightness;
  }

  @override
  void didChangeLocales(List<Locale>? locales) {
    if (locales == null || locales.isEmpty) return;
    final newLocale = locales.first;
    if (_lastLocale != null && _lastLocale != newLocale) {
      onLocaleChanged(_lastLocale!, newLocale);
    }
    _lastLocale = newLocale;
  }

  /// Should be called from a widget's build/didChangeDependencies with the
  /// current [BuildContext] so orientation and font scale changes (which
  /// don't have their own dedicated WidgetsBindingObserver callback with
  /// old/new values) can be diffed against the previous snapshot.
  void checkForChanges(BuildContext context) {
    final mq = MediaQuery.of(context);

    if (_lastOrientation != null && _lastOrientation != mq.orientation) {
      onOrientationChanged(_lastOrientation!, mq.orientation);
    }
    _lastOrientation = mq.orientation;

    final fontScale = mq.textScaler.scale(1.0);
    if (_lastFontScale != null && _lastFontScale != fontScale) {
      onFontScaleChanged(_lastFontScale!, fontScale);
    }
    _lastFontScale = fontScale;
  }

  void onOrientationChanged(Orientation oldValue, Orientation newValue) {
    _log('orientation', oldValue.name, newValue.name);
  }

  void onThemeChanged(Brightness oldValue, Brightness newValue) {
    _log('theme', oldValue.name, newValue.name);
  }

  void onLocaleChanged(Locale oldValue, Locale newValue) {
    _log('locale', oldValue.toString(), newValue.toString());
  }

  void onFontScaleChanged(double oldValue, double newValue) {
    _log('fontScale', oldValue.toString(), newValue.toString());
  }

  void _log(String type, String oldValue, String newValue) {
    lifecycleManager.registerConfigurationChange();

    final timestamp = DateTime.now().toUtc().toIso8601String();

    FileLogger.appendJsonEntry(
      fileName: AppConstants.configChangesFile,
      listKey: 'changes',
      entry: {
        'type': type,
        'oldValue': oldValue,
        'newValue': newValue,
        'timestamp': timestamp,
      },
    );

    FileLogger.appendLogLine(
      eventType: 'config_changed',
      metadata: {'type': type, 'oldValue': oldValue, 'newValue': newValue},
    );
  }
}

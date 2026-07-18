import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'managers/lifecycle_manager.dart';
import 'managers/state_recovery_manager.dart';
import 'utils/configuration_handler.dart';
import 'services/foreground_service.dart';
import 'services/alarm_service.dart';
import 'workers/background_workers.dart';
import 'database/state_database.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Restore any state saved before a previous process death.
  await StateRecoveryManager.instance.restoreFromSnapshot();

  // Register + schedule the three WorkManager background tasks.
  await BackgroundWorkerManager.initializeAndSchedule();

  runApp(const LifecycleMasterApp());
}

class LifecycleMasterApp extends StatelessWidget {
  const LifecycleMasterApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => LifecycleManager()..attach(),
      child: MaterialApp(
        title: 'Lifecycle Master',
        theme: ThemeData(colorSchemeSeed: Colors.indigo, useMaterial3: true),
        darkTheme: ThemeData(
          colorSchemeSeed: Colors.indigo,
          brightness: Brightness.dark,
          useMaterial3: true,
        ),
        home: const DashboardScreen(),
      ),
    );
  }
}

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  late final ConfigurationHandler _configHandler;
  final _formController = TextEditingController();
  final _scrollController = ScrollController();
  bool _initialized = false;

  @override
  void initState() {
    super.initState();
    StateRecoveryManager.instance.startPeriodicSnapshots();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final lifecycleManager = context.read<LifecycleManager>();
    if (!_initialized) {
      _configHandler = ConfigurationHandler(lifecycleManager: lifecycleManager)
        ..attach()
        ..captureBaseline(context);
      _initialized = true;
    } else {
      _configHandler.checkForChanges(context);
    }
  }

  @override
  void dispose() {
    _configHandler.detach();
    _formController.dispose();
    _scrollController.dispose();
    StateRecoveryManager.instance.stopPeriodicSnapshots();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final lifecycleManager = context.watch<LifecycleManager>();

    return Scaffold(
      appBar: AppBar(title: const Text('Lifecycle Master Dashboard')),
      body: ListView(
        controller: _scrollController,
        padding: const EdgeInsets.all(16),
        children: [
          _LifecycleStatusCard(lifecycleManager: lifecycleManager),
          const SizedBox(height: 16),
          _ServiceControlsCard(),
          const SizedBox(height: 16),
          _BackgroundTaskCard(),
          const SizedBox(height: 16),
          _AlarmCard(),
          const SizedBox(height: 16),
          _FormPersistenceCard(controller: _formController),
          const SizedBox(height: 16),
          _EventTimelineCard(lifecycleManager: lifecycleManager),
        ],
      ),
    );
  }
}

class _LifecycleStatusCard extends StatelessWidget {
  const _LifecycleStatusCard({required this.lifecycleManager});
  final LifecycleManager lifecycleManager;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Lifecycle Status', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
            const SizedBox(height: 8),
            Text('State: ${lifecycleManager.lifecycleState.name}',
                key: const Key('lifecycle_state_text')),
            Text('Config changes: ${lifecycleManager.configurationChangeCount}',
                key: const Key('config_change_count_text')),
            Text('Last pause: ${lifecycleManager.lastPauseTimestamp ?? "-"}'),
          ],
        ),
      ),
    );
  }
}

class _ServiceControlsCard extends StatefulWidget {
  @override
  State<_ServiceControlsCard> createState() => _ServiceControlsCardState();
}

class _ServiceControlsCardState extends State<_ServiceControlsCard> {
  bool _running = false;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Foreground Service', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
            const SizedBox(height: 8),
            Row(
              children: [
                ElevatedButton(
                  key: const Key('start_foreground_service_button'),
                  onPressed: _running
                      ? null
                      : () async {
                          await ForegroundServiceController.instance.start();
                          setState(() => _running = true);
                        },
                  child: const Text('Start'),
                ),
                const SizedBox(width: 8),
                OutlinedButton(
                  key: const Key('stop_foreground_service_button'),
                  onPressed: !_running
                      ? null
                      : () async {
                          await ForegroundServiceController.instance.stop();
                          setState(() => _running = false);
                        },
                  child: const Text('Stop'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _BackgroundTaskCard extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return const Card(
      child: Padding(
        padding: EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Background Tasks (WorkManager)',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
            SizedBox(height: 8),
            Text('syncDataTask — every 15 minutes'),
            Text('cleanupTask — daily'),
            Text('healthCheckTask — every 30 minutes'),
          ],
        ),
      ),
    );
  }
}

class _AlarmCard extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Exact Alarm', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
            const SizedBox(height: 8),
            ElevatedButton(
              key: const Key('schedule_alarm_button'),
              onPressed: () async {
                final alarmTime = DateTime.now().add(const Duration(minutes: 5));
                await AlarmService.instance.scheduleExactAlarm(
                  alarmTime: alarmTime,
                  alarmId: 'demo_alarm_${DateTime.now().millisecondsSinceEpoch}',
                );
              },
              child: const Text('Schedule alarm in 5 min'),
            ),
          ],
        ),
      ),
    );
  }
}

class _FormPersistenceCard extends StatelessWidget {
  const _FormPersistenceCard({required this.controller});
  final TextEditingController controller;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Persisted Form Field', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
            const SizedBox(height: 8),
            TextField(
              key: const Key('persisted_text_field'),
              controller: controller,
              decoration: const InputDecoration(border: OutlineInputBorder()),
              onChanged: (value) {
                StateRecoveryManager.instance.updateFormField('sample_field', value);
                StateDatabase.instance.saveState('sample_field', value);
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _EventTimelineCard extends StatelessWidget {
  const _EventTimelineCard({required this.lifecycleManager});
  final LifecycleManager lifecycleManager;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Event Timeline', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
            const SizedBox(height: 8),
            for (final e in lifecycleManager.eventTimeline.take(10))
              Text('${e['timestamp']}  ${e['type']}', style: const TextStyle(fontSize: 12)),
          ],
        ),
      ),
    );
  }
}

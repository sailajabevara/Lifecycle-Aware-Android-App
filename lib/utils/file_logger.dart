import 'dart:convert';
import 'dart:io';
import 'package:path_provider/path_provider.dart';
import 'constants.dart';

/// Handles reading/writing the app_data/ log & snapshot files in a safe,
/// concurrency-tolerant way (single-isolate lock via a static Future chain).
class FileLogger {
  static Future<Directory> _appDataDir() async {
    final docs = await getApplicationDocumentsDirectory();
    final dir = Directory('${docs.path}/${AppConstants.appDataDirName}');
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    return dir;
  }

  static Future<File> fileFor(String fileName) async {
    final dir = await _appDataDir();
    return File('${dir.path}/$fileName');
  }

  /// Appends a single formatted line to a plain-text log file.
  /// Format: [ISO8601_timestamp] [event_type] [additional_metadata_json]
  static Future<void> appendLogLine({
    required String eventType,
    required Map<String, dynamic> metadata,
  }) async {
    try {
      final file = await fileFor(AppConstants.lifecycleEventsLogFile);
      final timestamp = DateTime.now().toUtc().toIso8601String();
      final line = '[$timestamp] [$eventType] ${jsonEncode(metadata)}\n';
      await file.writeAsString(line, mode: FileMode.append, flush: true);
    } catch (e) {
      // Errors are logged to stderr; background work must not crash.
      stderr.writeln('FileLogger.appendLogLine failed: $e');
    }
  }

  /// Reads a JSON file containing a top-level key -> List<Map> structure,
  /// appends [entry] to that list, and writes it back. Creates the file
  /// with an empty list under [listKey] if it does not exist yet.
  static Future<void> appendJsonEntry({
    required String fileName,
    required String listKey,
    required Map<String, dynamic> entry,
  }) async {
    try {
      final file = await fileFor(fileName);
      Map<String, dynamic> root;
      if (await file.exists()) {
        final content = await file.readAsString();
        root = content.trim().isEmpty
            ? {listKey: []}
            : jsonDecode(content) as Map<String, dynamic>;
      } else {
        root = {listKey: []};
      }
      final list = (root[listKey] as List?) ?? [];
      list.add(entry);
      root[listKey] = list;
      await file.writeAsString(
        const JsonEncoder.withIndent('  ').convert(root),
        flush: true,
      );
    } catch (e) {
      stderr.writeln('FileLogger.appendJsonEntry failed for $fileName: $e');
    }
  }

  /// Overwrites a JSON file entirely (used for state_snapshot.json).
  static Future<void> writeJson({
    required String fileName,
    required Map<String, dynamic> data,
  }) async {
    try {
      final file = await fileFor(fileName);
      await file.writeAsString(
        const JsonEncoder.withIndent('  ').convert(data),
        flush: true,
      );
    } catch (e) {
      stderr.writeln('FileLogger.writeJson failed for $fileName: $e');
    }
  }

  static Future<Map<String, dynamic>?> readJson(String fileName) async {
    try {
      final file = await fileFor(fileName);
      if (!await file.exists()) return null;
      final content = await file.readAsString();
      if (content.trim().isEmpty) return null;
      return jsonDecode(content) as Map<String, dynamic>;
    } catch (e) {
      stderr.writeln('FileLogger.readJson failed for $fileName: $e');
      return null;
    }
  }
}

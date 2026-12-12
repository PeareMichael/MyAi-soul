import 'dart:convert';
import 'dart:io';
import 'package:archive/archive.dart';
import 'package:crypto/crypto.dart';

import 'dart:convert';
import 'dart:io';

/// Privacy-safe, machine-readable session diagnostics.
///
/// This projection deliberately accepts only technical metadata and event
/// categories. It never accepts chat, prompt, Memory, profile or transcript
/// values, making accidental personal-content export structurally harder.
class DataReportBuilder {
  const DataReportBuilder();

  Map<String, Object?> build({
    required DateTime generatedAt,
    required DateTime sessionStartedAt,
    required String appVersion,
    required String platform,
    required String operatingSystemVersion,
    required bool modelLoaded,
    required bool speechAvailable,
    required int databaseSchemaVersion,
    required int eventCount,
    required List<Map<String, Object?>> events,
    required int processRssBytes,
  }) {
    final safeEvents = events.take(250).map((event) {
      final category = event['category'];
      final createdAt = event['created_at'];
      return <String, Object?>{
        'category': _safeCategory(category),
        'timestamp': createdAt is String ? createdAt : null,
        'severity': _safeSeverity(event['severity']),
        'duration_ms': event['duration_ms'] is int ? event['duration_ms'] : null,
      };
    }).toList(growable: false);

    return <String, Object?>{
      'schema': 'myai.data-report.v1',
      'generated_at_utc': generatedAt.toUtc().toIso8601String(),
      'session': {
        'started_at_utc': sessionStartedAt.toUtc().toIso8601String(),
        'duration_seconds': generatedAt.difference(sessionStartedAt).inSeconds.clamp(0, 31536000),
      },
      'app': {'version': appVersion, 'platform': platform},
      'device': {
        'operating_system_version': _safeOsVersion(operatingSystemVersion),
        'process_rss_bytes': processRssBytes > 0 ? processRssBytes : null,
      },
      'health': {
        'model_loaded': modelLoaded,
        'speech_available': speechAvailable,
        'database_schema_version': databaseSchemaVersion,
      },
      'telemetry': {
        'event_count_total': eventCount,
        'events_included': safeEvents.length,
        'events': safeEvents,
      },
      'privacy': {
        'technical_metadata_only': true,
        'conversation_content_included': false,
        'memory_content_included': false,
        'personality_profile_included': false,
        'orientation_answers_included': false,
        'speech_transcripts_or_audio_included': false,
        'credentials_or_auth_tokens_included': false,
        'event_details_included': false,
      },
    };
  }

  String encode(Map<String, Object?> report) =>
      const JsonEncoder.withIndent('  ').convert(report);

  String summary(Map<String, Object?> report) {
    final session = report['session']! as Map<String, Object?>;
    final health = report['health']! as Map<String, Object?>;
    final telemetry = report['telemetry']! as Map<String, Object?>;
    return [
      'MyAI – The Foundation Data Report',
      'Schema: ${report['schema']}',
      'Generated: ${report['generated_at_utc']}',
      'Session started: ${session['started_at_utc']}',
      'Duration: ${session['duration_seconds']} seconds',
      'App version: ${(report['app']! as Map)['version']}',
      'Platform: ${(report['app']! as Map)['platform']}',
      'Model loaded: ${health['model_loaded']}',
      'Speech available: ${health['speech_available']}',
      'Database schema: ${health['database_schema_version']}',
      'Diagnostic event count: ${telemetry['event_count_total']}',
      '',
      'Privacy: technical metadata only. No conversations, memories, personality profile, orientation answers, speech content, or event detail is included.',
    ].join('\n');
  }

  String _safeSeverity(Object? value) {
    const allowed = {'debug', 'info', 'warning', 'error'};
    return value is String && allowed.contains(value) ? value : 'info';
  }

  String _safeCategory(Object? value) {
    if (value is! String) return 'unknown';
    final normalized = value.toLowerCase().replaceAll(RegExp(r'[^a-z0-9_ -]'), '');
    return normalized.length <= 40 ? normalized : normalized.substring(0, 40);
  }

  String _safeOsVersion(String value) {
    // OS version is technical metadata; bound it to avoid accidental payloads.
    final safe = value.replaceAll(RegExp(r'[^a-zA-Z0-9 ._()+-]'), '');
    return safe.length <= 80 ? safe : safe.substring(0, 80);
  }
}

Future<File> writeDataReport({
  required Directory directory,
  required String fileName,
  required String json,
  required String summary,
}) async {
  await directory.create(recursive: true);
  final reportFile = File('${directory.path}/$fileName');
  final summaryFile = File('${directory.path}/${fileName.replaceAll('.json', '.txt')}');
  // Unique timestamped names are used by the caller; never overwrite.
  if (await reportFile.exists() || await summaryFile.exists()) {
    throw const FileSystemException('A report with this name already exists.');
  }
  await reportFile.writeAsString(json, flush: true);
  try {
    await summaryFile.writeAsString(summary, flush: true);
  } catch (_) {
    if (await reportFile.exists()) await reportFile.delete();
    rethrow;
  }
  return reportFile;
}

Future<File> createDataReportZip({
  required Directory directory,
  required String baseName,
  required String json,
  required String summary,
}) async {
  final jsonBytes = utf8.encode(json);
  final summaryBytes = utf8.encode(summary);
  final manifest = const JsonEncoder.withIndent('  ').convert({
    'schema': 'myai.data-report-manifest.v1',
    'files': {
      'report.json': {
        'size_bytes': jsonBytes.length,
        'sha256': sha256.convert(jsonBytes).toString(),
      },
      'summary.txt': {
        'size_bytes': summaryBytes.length,
        'sha256': sha256.convert(summaryBytes).toString(),
      },
    },
  });
  final manifestBytes = utf8.encode(manifest);
  final archive = Archive()
    ..addFile(ArchiveFile('report.json', jsonBytes.length, jsonBytes))
    ..addFile(ArchiveFile('summary.txt', summaryBytes.length, summaryBytes))
    ..addFile(ArchiveFile('manifest.json', manifestBytes.length, manifestBytes));
  final encoded = ZipEncoder().encode(archive);
  if (encoded == null || encoded.isEmpty) {
    throw const FileSystemException('The diagnostic ZIP could not be encoded.');
  }
  final file = File('${directory.path}/$baseName.zip');
  if (await file.exists()) {
    throw const FileSystemException('A diagnostic ZIP with this name already exists.');
  }
  await file.writeAsBytes(encoded, flush: true);
  return file;
}

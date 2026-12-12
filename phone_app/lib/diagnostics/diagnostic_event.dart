import 'dart:collection';

/// Stable, allow-listed diagnostic event. Free-form user text is never accepted.
class DiagnosticEvent {
  const DiagnosticEvent({
    required this.timestamp,
    required this.subsystem,
    required this.code,
    required this.outcome,
    this.durationMs,
    this.errorType,
  });

  final DateTime timestamp;
  final String subsystem;
  final String code;
  final String outcome;
  final int? durationMs;
  final String? errorType;

  Map<String, Object?> toJson() => {
    'timestamp': timestamp.toUtc().toIso8601String(),
    'subsystem': subsystem,
    'code': code,
    'outcome': outcome,
    if (durationMs != null) 'duration_ms': durationMs,
    if (errorType != null) 'error_type': errorType,
  };
}

/// Bounded in-memory queue. The persistence adapter is responsible for
/// flushing these events to the local diagnostics table asynchronously.
class DiagnosticEventBuffer {
  DiagnosticEventBuffer({this.maxEvents = 500})
      : assert(maxEvents > 0);

  final int maxEvents;
  final Queue<DiagnosticEvent> _events = Queue<DiagnosticEvent>();

  int get length => _events.length;

  void add(DiagnosticEvent event) {
    if (!_allowedSubsystems.contains(event.subsystem) ||
        !_allowedCodes.contains(event.code) ||
        !_allowedOutcomes.contains(event.outcome)) {
      return;
    }
    if (event.durationMs != null && event.durationMs! < 0) return;
    _events.addLast(event);
    while (_events.length > maxEvents) {
      _events.removeFirst();
    }
  }

  List<DiagnosticEvent> snapshot() => List.unmodifiable(_events);

  static const _allowedSubsystems = {
    'app', 'body', 'brain', 'personality', 'memory', 'database',
    'model', 'speech', 'tts', 'performance', 'export',
  };
  static const _allowedOutcomes = {'started', 'success', 'warning', 'failure', 'interrupted'};
  static const _allowedCodes = {
    'session_started', 'session_interrupted', 'app_ready', 'app_error',
    'route_changed', 'module_registered', 'module_unavailable',
    'brain_operation_started', 'brain_operation_completed', 'brain_operation_failed',
    'personality_operation_started', 'personality_operation_completed',
    'personality_operation_failed', 'memory_read_completed', 'memory_write_completed',
    'database_opened', 'database_open_failed', 'migration_completed',
    'model_load_started', 'model_load_completed', 'model_load_failed',
    'inference_completed', 'inference_failed', 'speech_started', 'speech_completed',
    'speech_failed', 'tts_started', 'tts_completed', 'tts_failed',
    'slow_operation', 'low_memory', 'report_created', 'report_export_failed',
    'report_export_verified',
  };
}

/// Creates a privacy-safe report projection. Callers cannot pass message,
/// answer, profile, memory, transcript, path, or arbitrary detail fields.
class DiagnosticReportSnapshot {
  const DiagnosticReportSnapshot({
    required this.schemaVersion,
    required this.appVersion,
    required this.buildNumber,
    required this.platform,
    required this.osVersion,
    required this.sessionId,
    required this.sessionStartedAt,
    required this.generatedAt,
    required this.modelLoaded,
    required this.events,
    this.sessionEndStatus = 'active',
  });

  final int schemaVersion;
  final String appVersion;
  final String buildNumber;
  final String platform;
  final String osVersion;
  final String sessionId;
  final DateTime sessionStartedAt;
  final DateTime generatedAt;
  final bool modelLoaded;
  final String sessionEndStatus;
  final List<DiagnosticEvent> events;

  Map<String, Object?> toJson() => {
    'schema_version': schemaVersion,
    'app': {'version': appVersion, 'build': buildNumber},
    'runtime': {'platform': platform, 'os_version': osVersion},
    'session': {
      'id': sessionId,
      'started_at': sessionStartedAt.toUtc().toIso8601String(),
      'generated_at': generatedAt.toUtc().toIso8601String(),
      'end_status': sessionEndStatus,
    },
    'health': {'local_model_loaded': modelLoaded},
    'events': events.map((event) => event.toJson()).toList(),
    'privacy': {
      'content_exported': false,
      'excluded': [
        'conversation_text', 'orientation_answers', 'memory_content',
        'personality_profile', 'speech_transcripts', 'audio',
        'credentials', 'precise_location',
      ],
    },
  };

  String summaryText() {
    final failures = events.where((e) => e.outcome == 'failure').length;
    final warnings = events.where((e) => e.outcome == 'warning').length;
    return [
      'MyAI – The Foundation Data Report',
      'Schema: $schemaVersion',
      'App: $appVersion ($buildNumber)',
      'Runtime: $platform / $osVersion',
      'Session: $sessionId',
      'Started: ${sessionStartedAt.toUtc().toIso8601String()}',
      'Generated: ${generatedAt.toUtc().toIso8601String()}',
      'Session status: $sessionEndStatus',
      'Local model loaded: $modelLoaded',
      'Technical events: ${events.length}',
      'Failures: $failures',
      'Warnings: $warnings',
      '',
      'Privacy: no conversation, answer, memory, profile, transcript, audio,',
      'credential, or precise-location content is included.',
      'Subsystem detail is limited to allow-listed technical event codes.',
    ].join('\n');
  }
}

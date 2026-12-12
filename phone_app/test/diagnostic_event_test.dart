import 'package:flutter_test/flutter_test.dart';
import 'package:myai_foundation/diagnostics/diagnostic_event.dart';

void main() {
  group('DiagnosticEventBuffer', () {
    test('keeps only the newest bounded events', () {
      final buffer = DiagnosticEventBuffer(maxEvents: 2);
      for (var i = 0; i < 3; i++) {
        buffer.add(DiagnosticEvent(
          timestamp: DateTime.utc(2026, 1, 1, 0, 0, i),
          subsystem: 'app',
          code: 'app_ready',
          outcome: 'success',
        ));
      }
      expect(buffer.length, 2);
      expect(buffer.snapshot().first.timestamp.second, 1);
    });

    test('rejects unknown codes and arbitrary user-content fields', () {
      final buffer = DiagnosticEventBuffer();
      buffer.add(DiagnosticEvent(
        timestamp: DateTime.utc(2026),
        subsystem: 'app',
        code: 'chat_text: my private conversation',
        outcome: 'success',
      ));
      expect(buffer.length, 0);
    });

    test('report contains only allow-listed technical fields', () {
      final report = DiagnosticReportSnapshot(
        schemaVersion: 1,
        appVersion: '0.4.0',
        buildNumber: '3',
        platform: 'Android',
        osVersion: 'Android 8.1',
        sessionId: 'session-test-1',
        sessionStartedAt: DateTime.utc(2026),
        generatedAt: DateTime.utc(2026, 1, 1, 0, 1),
        modelLoaded: true,
        events: [
          DiagnosticEvent(
            timestamp: DateTime.utc(2026, 1, 1, 0, 0, 1),
            subsystem: 'model',
            code: 'model_load_completed',
            outcome: 'success',
            durationMs: 1200,
          ),
        ],
      );
      final encoded = report.toJson().toString() + report.summaryText();
      expect(encoded, contains('model_load_completed'));
      expect(encoded, contains('content_exported'));
      expect(encoded, isNot(contains('private conversation')));
      expect(encoded, isNot(contains('raw_source')));
      expect(encoded, isNot(contains('transcript text')));
    });

    test('rejects negative durations', () {
      final buffer = DiagnosticEventBuffer();
      buffer.add(DiagnosticEvent(
        timestamp: DateTime.utc(2026),
        subsystem: 'model',
        code: 'inference_completed',
        outcome: 'success',
        durationMs: -1,
      ));
      expect(buffer.length, 0);
    });
  });
}

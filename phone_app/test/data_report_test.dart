import 'package:flutter_test/flutter_test.dart';
import 'package:myai_foundation/diagnostics/data_report.dart';

void main() {
  const builder = DataReportBuilder();

  test('report includes useful technical metadata and excludes event details', () {
    final report = builder.build(
      generatedAt: DateTime.utc(2026, 12, 12, 12),
      sessionStartedAt: DateTime.utc(2026, 12, 12, 11),
      appVersion: '0.4.0+3',
      platform: 'android',
      operatingSystemVersion: 'Android 8.1 API 27',
      modelLoaded: true,
      speechAvailable: true,
      databaseSchemaVersion: 4,
      eventCount: 2,
      processRssBytes: 123456,
      events: [
        {'category': 'model_load_error', 'detail': 'PRIVATE CHAT TEXT secret-token', 'created_at': '2026-12-12T11:30:00Z'},
      ],
    );
    final encoded = builder.encode(report);
    expect(encoded, contains('myai.data-report.v1'));
    expect(encoded, contains('process_rss_bytes'));
    expect(encoded, contains('model_load_error'));
    expect(encoded, isNot(contains('PRIVATE CHAT TEXT')));
    expect(encoded, isNot(contains('secret-token')));
    expect(encoded, contains('"conversation_content_included": false'));
    expect(encoded, contains('"memory_content_included": false'));
  });

  test('report bounds event count and event metadata', () {
    final events = List.generate(300, (i) => {
      'category': 'event_$i',
      'detail': 'must not be included',
      'created_at': '2026-12-12T00:00:00Z',
    });
    final report = builder.build(
      generatedAt: DateTime.utc(2026, 12, 12, 12),
      sessionStartedAt: DateTime.utc(2026, 12, 12, 11),
      appVersion: '0.4.0+3',
      platform: 'android',
      operatingSystemVersion: 'Android 8.1',
      modelLoaded: false,
      speechAvailable: false,
      databaseSchemaVersion: 4,
      eventCount: 300,
      processRssBytes: 0,
      events: events,
    );
    final telemetry = report['telemetry']! as Map<String, Object?>;
    expect(telemetry['events_included'], 250);
    expect((telemetry['events']! as List).length, 250);
  });
}

import 'package:flutter_test/flutter_test.dart';
import 'package:myai_foundation/shared/module_data.dart';

void main() {
  test('new factual provenance preserves source separately from interpretation', () {
    final record = BodyMemoryProvenance(
      memoryType: 'factual',
      memoryId: 12,
      rawSource: 'I told MyAI I enjoy learning about astronomy.',
      interpretedContent: 'Personality-processed memory record: The user enjoys astronomy.',
      sourceStatus: 'available',
      createdAt: DateTime.utc(2026, 12, 12),
    );

    expect(record.hasOriginalSource, isTrue);
    expect(record.rawSource, isNot(record.interpretedContent));
    expect(record.memoryType, 'factual');
    expect(record.memoryId, 12);
    expect(record.hasOriginalSource, isTrue);
  });

  test('available status with an empty source is not treated as retained evidence', () {
    final record = BodyMemoryProvenance(
      memoryType: 'factual',
      memoryId: 13,
      rawSource: '',
      interpretedContent: 'A processed note.',
      sourceStatus: 'available',
      createdAt: DateTime.utc(2026, 12, 12),
    );

    expect(record.hasOriginalSource, isFalse);
  });

  test('legacy provenance does not invent an unavailable original source', () {
    final record = BodyMemoryProvenance(
      memoryType: 'imagined',
      memoryId: 4,
      rawSource: '',
      interpretedContent: 'IMAGINED MEMORY — FICTIONAL, NOT AN ACTUAL EVENT. A story.',
      sourceStatus: 'legacy_source_unavailable',
      createdAt: DateTime.utc(2026, 12, 12),
    );

    expect(record.hasOriginalSource, isFalse);
    expect(record.rawSource, isEmpty);
    expect(record.sourceStatus, 'legacy_source_unavailable');
  });
}

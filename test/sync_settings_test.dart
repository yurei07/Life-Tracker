import 'package:flutter_test/flutter_test.dart';
import 'package:life_tracker/features/sync/sync_settings.dart';

void main() {
  test('старый адрес статического сервера заменяется на личный', () {
    expect(
      normalizeSyncBaseUrl('http://100.94.233.111:8888'),
      defaultSyncBaseUrl,
    );
    expect(normalizeSyncBaseUrl('100.94.233.111:8888'), defaultSyncBaseUrl);
    expect(
      normalizeSyncBaseUrl('http://100.94.233.111:8888/'),
      defaultSyncBaseUrl,
    );
  });

  test('адрес личного сервера сохраняется и очищается от лишнего', () {
    expect(
      normalizeSyncBaseUrl('http://100.91.133.84:8787/'),
      'http://100.91.133.84:8787',
    );
    expect(
      normalizeSyncBaseUrl('http://100.91.133.84:8787/api/sync'),
      'http://100.91.133.84:8787',
    );
    expect(
      normalizeSyncBaseUrl('100.91.133.84:8787'),
      'http://100.91.133.84:8787',
    );
  });

  test('пустой адрес остаётся пустым', () {
    expect(normalizeSyncBaseUrl('  '), '');
  });
}

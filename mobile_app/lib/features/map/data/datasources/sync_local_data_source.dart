import 'package:skardu_travel/core/storage/local_storage.dart';
import 'package:skardu_travel/core/utils/json.dart';

/// Merges /api/sync deltas into the local offline copy.
class SyncLocalDataSource {
  SyncLocalDataSource(this._storage);
  final LocalStorage _storage;

  static const collections = ['regions', 'places', 'hotels', 'treks', 'tours', 'roads'];

  String? get lastSync => _storage.lastSyncTime;

  Map<String, dynamic> get data => _storage.syncData;

  /// Upsert by id, then remove deleted ids.
  static Map<String, dynamic> merge(Map<String, dynamic> current, Map<String, dynamic> delta) {
    final out = Map<String, dynamic>.from(current);
    final deleted = asMap(delta['deleted']);
    for (final c in collections) {
      final existing = <int, Map<String, dynamic>>{
        for (final m in asMapList(out[c])) asInt(m['id']): m,
      };
      for (final m in asMapList(delta[c])) {
        existing[asInt(m['id'])] = m;
      }
      for (final id in asStringList(deleted[c])) {
        existing.remove(int.tryParse(id));
      }
      out[c] = existing.values.toList();
    }
    return out;
  }

  Future<Map<String, dynamic>> apply(Map<String, dynamic> delta) async {
    final merged = merge(data, delta);
    await _storage.saveSyncData(merged);
    final t = delta['server_time']?.toString();
    if (t != null) await _storage.saveLastSyncTime(t);
    return merged;
  }
}

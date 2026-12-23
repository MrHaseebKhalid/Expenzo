import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:expenzo/repositories/cloud_backup_repository.dart';
import 'package:expenzo/utils/logger.dart';

/// Cloud Firestore backup, laid out as `users/{uid}/{collection}/{recordId}`.
///
/// The security rules in `firestore.rules` only let a signed-in user read
/// and write under their own `users/{uid}`.
class FirestoreBackupRepository implements CloudBackupRepository {
  FirestoreBackupRepository({
    FirebaseFirestore? firestore,
    required this.collections,
  }) : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  /// Collections that make up a backup; read on restore, wiped on deletion.
  final List<String> collections;

  /// Firestore rejects batches with more than 500 writes.
  static const int _maxBatchSize = 500;

  CollectionReference<Map<String, dynamic>> _collection(
    String uid,
    String name,
  ) => _firestore.collection('users').doc(uid).collection(name);

  @override
  Future<CloudRecords> fetchAll(String uid) async {
    final records = <String, Map<String, Map<String, dynamic>>>{};
    for (final name in collections) {
      // Read from the server only. A plain get() quietly falls back to the
      // local cache when offline, which on a new phone is empty and would
      // read as "this account has no backup".
      final snapshot = await _collection(
        uid,
        name,
      ).get(const GetOptions(source: Source.server));
      records[name] = {for (final doc in snapshot.docs) doc.id: doc.data()};
    }
    return records;
  }

  @override
  Future<void> apply(
    String uid, {
    CloudRecords upserts = const {},
    Map<String, Set<String>> deletes = const {},
  }) async {
    final writes = <void Function(WriteBatch)>[
      for (final MapEntry(key: name, value: docs) in upserts.entries)
        for (final MapEntry(key: id, value: data) in docs.entries)
          (batch) => batch.set(_collection(uid, name).doc(id), data),
      for (final MapEntry(key: name, value: ids) in deletes.entries)
        for (final id in ids)
          (batch) => batch.delete(_collection(uid, name).doc(id)),
    ];
    await _commitInBatches(writes);
  }

  @override
  Future<void> deleteAll(String uid) async {
    final writes = <void Function(WriteBatch)>[];
    for (final name in collections) {
      final snapshot = await _collection(uid, name).get();
      for (final doc in snapshot.docs) {
        writes.add((batch) => batch.delete(doc.reference));
      }
    }
    // The deletion must reach the server before the account is removed,
    // because afterwards the security rules no longer allow it.
    await _commitInBatches(writes, waitForServer: true);
  }

  Future<void> _commitInBatches(
    List<void Function(WriteBatch)> writes, {
    bool waitForServer = false,
  }) async {
    for (var start = 0; start < writes.length; start += _maxBatchSize) {
      final batch = _firestore.batch();
      for (final write in writes.skip(start).take(_maxBatchSize)) {
        write(batch);
      }
      final commit = batch.commit();
      if (waitForServer) {
        await commit;
      } else {
        // Firestore persists queued writes and sends them when the device
        // is back online; the commit future only completes at that point,
        // so don't hold up the app waiting for it.
        commit.catchError((Object error) {
          AppLogger.e('Cloud backup write failed', error);
        });
      }
    }
  }
}

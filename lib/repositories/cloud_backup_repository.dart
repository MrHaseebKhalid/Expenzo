/// One account's records as plain JSON maps: collection → record id → data.
typedef CloudRecords = Map<String, Map<String, Map<String, dynamic>>>;

/// Remote copy of each account's data, so it survives a reinstall or a new
/// phone. The local Hive boxes stay the source of truth; this only mirrors
/// them.
abstract class CloudBackupRepository {
  /// Every record stored for [uid]. Empty when the account has no backup.
  Future<CloudRecords> fetchAll(String uid);

  /// Writes [upserts] and removes [deletes] for [uid].
  ///
  /// Implementations may queue the writes while offline, so the returned
  /// future can complete before they reach the server.
  Future<void> apply(
    String uid, {
    CloudRecords upserts = const {},
    Map<String, Set<String>> deletes = const {},
  });

  /// Permanently removes everything stored for [uid] (account deletion).
  Future<void> deleteAll(String uid);
}

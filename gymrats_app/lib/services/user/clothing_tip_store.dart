import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Device-local "clothing tip still to show" flag, scoped to the account,
/// next to the battle rules flag ([RulesSeenStore]).
///
/// Only a sign-up on this phone saves `true`. An account without a saved
/// flag (an older account, or a login on another phone) has nothing to
/// show, so only new players see the tip.
abstract interface class ClothingTipStore {
  /// True only while `true` is saved for [accountId].
  Future<bool> isPending(int accountId);

  Future<void> write(int accountId, {required bool pending});
}

class SecureClothingTipStore implements ClothingTipStore {
  SecureClothingTipStore([FlutterSecureStorage? storage])
    : _storage = storage ?? const FlutterSecureStorage();

  final FlutterSecureStorage _storage;

  String _key(int accountId) => 'gymrats.clothing_tip_pending.$accountId';

  @override
  Future<bool> isPending(int accountId) async =>
      await _storage.read(key: _key(accountId)) == 'true';

  @override
  Future<void> write(int accountId, {required bool pending}) =>
      _storage.write(key: _key(accountId), value: '$pending');
}

/// Keeps the flags only while the app runs. For tests and demos.
class MemoryClothingTipStore implements ClothingTipStore {
  final values = <int, bool>{};

  @override
  Future<bool> isPending(int accountId) async => values[accountId] ?? false;

  @override
  Future<void> write(int accountId, {required bool pending}) async {
    values[accountId] = pending;
  }
}

import '../services/user/clothing_tip_store.dart';

/// Decides whether the clothing tip opens before an online battle: once for
/// an account that signed up on this phone, on its first tap of 온라인 대결,
/// and never for a normal login. The flag is kept per account on the device
/// ([ClothingTipStore]).
///
/// One for the whole app: GymRatsApp marks a new account when the battle
/// rules open for it, and the play screen asks [take] before the exercise
/// sheet.
class ClothingTipViewModel {
  ClothingTipViewModel({required this._store});

  final ClothingTipStore _store;

  /// Accounts marked new in this run, kept also when the save failed.
  final _pending = <int>{};

  /// Accounts that got the tip in this run.
  final _shown = <int>{};

  /// A new account on this phone: the tip waits for its first online
  /// battle, also after a restart. Nothing changes once it was shown.
  Future<void> markNewAccount(int accountId) async {
    if (_shown.contains(accountId) || !_pending.add(accountId)) return;
    try {
      await _store.write(accountId, pending: true);
    } on Object {
      // Not saved: the tip still shows in this run, just not after a restart.
    }
  }

  /// True once for an account with the tip waiting, and false from then on.
  /// It counts as shown as soon as it is taken, so closing the app on the
  /// tip does not show it again. A flag that cannot be read counts as
  /// nothing to show.
  Future<bool> take(int accountId) async {
    if (_shown.contains(accountId)) return false;
    var pending = _pending.contains(accountId);
    if (!pending) {
      try {
        pending = await _store.isPending(accountId);
      } on Object {
        pending = false;
      }
    }
    // A second tap while reading: only the first one shows the tip.
    if (!pending || !_shown.add(accountId)) return false;
    _pending.remove(accountId);
    try {
      await _store.write(accountId, pending: false);
    } on Object {
      // Not saved: the tip shows once more after a restart.
    }
    return true;
  }
}

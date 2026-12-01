import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:gymrats_app/services/user/clothing_tip_store.dart';
import 'package:gymrats_app/viewmodels/clothing_tip_viewmodel.dart';

/// A store whose reads and writes can fail, and whose reads can wait.
class _ScriptedStore implements ClothingTipStore {
  final values = <int, bool>{};
  final writes = <(int, bool)>[];
  bool failReads = false;
  bool failWrites = false;
  Completer<void>? readGate;

  @override
  Future<bool> isPending(int accountId) async {
    await readGate?.future;
    if (failReads) throw StateError('read failed');
    return values[accountId] ?? false;
  }

  @override
  Future<void> write(int accountId, {required bool pending}) async {
    writes.add((accountId, pending));
    if (failWrites) throw StateError('write failed');
    values[accountId] = pending;
  }
}

void main() {
  late _ScriptedStore store;

  setUp(() => store = _ScriptedStore());

  test(
    'a new account gets the tip once, and it is saved as shown at once',
    () async {
      final vm = ClothingTipViewModel(store: store);
      await vm.markNewAccount(1);
      expect(store.values[1], isTrue);

      expect(await vm.take(1), isTrue);
      expect(store.values[1], isFalse);
      expect(await vm.take(1), isFalse);
    },
  );

  test('an account never marked new (a normal login) gets no tip', () async {
    final vm = ClothingTipViewModel(store: store);
    expect(await vm.take(1), isFalse);
    expect(store.writes, isEmpty);
  });

  test('the tip waits across a restart, and not after it was shown', () async {
    await ClothingTipViewModel(store: store).markNewAccount(1);

    final restarted = ClothingTipViewModel(store: store);
    expect(await restarted.take(1), isTrue);

    final again = ClothingTipViewModel(store: store);
    expect(await again.take(1), isFalse);
  });

  test('each account has its own tip', () async {
    final vm = ClothingTipViewModel(store: store);
    await vm.markNewAccount(1);
    expect(await vm.take(2), isFalse);
    await vm.markNewAccount(2);
    expect(await vm.take(2), isTrue);
    expect(await vm.take(1), isTrue);
  });

  test('marking again saves once, and marking after the tip shows nothing '
      'more', () async {
    final vm = ClothingTipViewModel(store: store);
    await vm.markNewAccount(1);
    await vm.markNewAccount(1);
    expect(store.writes, [(1, true)]);

    expect(await vm.take(1), isTrue);
    await vm.markNewAccount(1);
    expect(await vm.take(1), isFalse);
    expect(store.values[1], isFalse);
  });

  test('a failed save still shows the tip in this run', () async {
    store.failWrites = true;
    final vm = ClothingTipViewModel(store: store);
    await vm.markNewAccount(1);
    expect(await vm.take(1), isTrue);
    expect(await vm.take(1), isFalse);
  });

  test('a flag that cannot be read counts as nothing to show', () async {
    store
      ..values[1] = true
      ..failReads = true;
    expect(await ClothingTipViewModel(store: store).take(1), isFalse);
  });

  test('two taps while the flag is read show the tip once', () async {
    store
      ..values[1] = true
      ..readGate = Completer<void>();
    final vm = ClothingTipViewModel(store: store);
    final first = vm.take(1);
    final second = vm.take(1);
    store.readGate!.complete();
    expect([await first, await second], [true, false]);
  });
}

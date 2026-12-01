import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gymrats_app/services/user/clothing_tip_store.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('SecureClothingTipStore', () {
    test('an account without a saved flag has nothing to show', () async {
      FlutterSecureStorage.setMockInitialValues({});
      expect(await SecureClothingTipStore().isPending(7), isFalse);
    });

    test('the flag survives a new store and is kept per account, apart from '
        'the rules flag', () async {
      FlutterSecureStorage.setMockInitialValues({
        'gymrats.rules_seen.7': 'false',
      });
      await SecureClothingTipStore().write(7, pending: true);
      expect(await SecureClothingTipStore().isPending(7), isTrue);
      expect(await SecureClothingTipStore().isPending(8), isFalse);
      expect(
        await const FlutterSecureStorage().read(
          key: 'gymrats.clothing_tip_pending.7',
        ),
        'true',
      );
      expect(
        await const FlutterSecureStorage().read(key: 'gymrats.rules_seen.7'),
        'false',
      );

      await SecureClothingTipStore().write(7, pending: false);
      expect(await SecureClothingTipStore().isPending(7), isFalse);
    });

    test('only a saved "true" means the tip is waiting', () async {
      FlutterSecureStorage.setMockInitialValues({
        'gymrats.clothing_tip_pending.7': 'unexpected',
      });
      expect(await SecureClothingTipStore().isPending(7), isFalse);
    });
  });

  test('MemoryClothingTipStore keeps the flag per account; none saved means '
      'nothing to show', () async {
    final store = MemoryClothingTipStore();
    expect(await store.isPending(1), isFalse);
    await store.write(1, pending: true);
    expect(await store.isPending(1), isTrue);
    expect(await store.isPending(2), isFalse);
    await store.write(1, pending: false);
    expect(await store.isPending(1), isFalse);
  });
}

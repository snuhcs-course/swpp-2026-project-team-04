import 'package:flutter_test/flutter_test.dart';
import 'package:gymrats_app/shared/battle_protocol.dart';

void main() {
  group('the setup time (P12)', () {
    test('is 30 seconds per player since 2026-11-29 (20 s from A6, 10 s at '
        'the trial start)', () {
      expect(battleSetupTimeout, const Duration(seconds: 30));
    });

    test('its cancel reason is setup_timeout, apart from the ready time', () {
      expect(battleSetupTimeoutReason, 'setup_timeout');
      expect(battleSetupTimeoutReason, isNot('ready_timeout'));
      // A reason the app shows and the protocol names, never a rep reason.
      expect(battleReasons, isNot(contains(battleSetupTimeoutReason)));
    });
  });

  test('real players get 10 seconds before a simulated one (P10)', () {
    expect(battleVirtualWait, const Duration(seconds: 10));
  });
}

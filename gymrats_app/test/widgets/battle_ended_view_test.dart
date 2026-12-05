import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gymrats_app/theme/app_theme.dart';
import 'package:gymrats_app/widgets/accent_button.dart';
import 'package:gymrats_app/widgets/battle_ended_view.dart';

void main() {
  Future<void> show(
    WidgetTester tester, {
    VoidCallback? onRematch,
    required VoidCallback onHome,
    Size size = const Size(412, 915),
  }) async {
    tester.view
      ..physicalSize = size
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: BattleEndedView(
          title: '연결 오류',
          message: '서버와 연결이 끊겼어요. 인터넷 연결을 확인하고 다시 시도해주세요.',
          onHome: onHome,
          onRematch: onRematch,
        ),
      ),
    );
  }

  testWidgets('the title, the sentence in the secondary color, and 다시 매칭 '
      'over 홈으로 돌아가기, each doing its own', (tester) async {
    var rematch = 0, home = 0;
    await show(tester, onRematch: () => rematch++, onHome: () => home++);
    expect(find.text('연결 오류'), findsOneWidget);
    final sentence = tester.widget<Text>(
      find.text('서버와 연결이 끊겼어요. 인터넷 연결을 확인하고 다시 시도해주세요.'),
    );
    expect(sentence.style?.color, AppColors.textSecondary);
    // One accent button per screen.
    expect(find.byType(AccentButton), findsOneWidget);
    await tester.tap(find.widgetWithText(AccentButton, '다시 매칭'));
    await tester.tap(find.widgetWithText(TextButton, '홈으로 돌아가기'));
    expect((rematch, home), (1, 1));
  });

  testWidgets('without 다시 매칭, 홈으로 돌아가기 is the accent button', (tester) async {
    var home = 0;
    await show(tester, onHome: () => home++);
    expect(find.text('다시 매칭'), findsNothing);
    await tester.tap(find.widgetWithText(AccentButton, '홈으로 돌아가기'));
    expect(home, 1);
  });

  testWidgets('it fits a small phone without overflow', (tester) async {
    await show(
      tester,
      onRematch: () {},
      onHome: () {},
      size: const Size(360, 640),
    );
    expect(tester.takeException(), isNull);
  });
}

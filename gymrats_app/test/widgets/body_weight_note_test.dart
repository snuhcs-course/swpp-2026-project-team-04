import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gymrats_app/services/feedback/hold_metrics.dart';
import 'package:gymrats_app/services/feedback/report_metrics.dart';
import 'package:gymrats_app/theme/app_theme.dart';
import 'package:gymrats_app/widgets/body_weight_note.dart';

void main() {
  group('bodyWeightSentence (A18 spec 12.4)', () {
    test('an entered weight is named as the one the estimates used', () {
      expect(bodyWeightSentence(70, assumed: false), '입력한 체중 70 kg으로 계산했어요');
    });

    test('an entered weight keeps the reports\' one-decimal rule: a half '
        'stays, a whole number has no ".0", the rest rounds to a tenth', () {
      expect(
        bodyWeightSentence(70.5, assumed: false),
        '입력한 체중 70.5 kg으로 계산했어요',
      );
      expect(
        bodyWeightSentence(72.46, assumed: false),
        '입력한 체중 72.5 kg으로 계산했어요',
      );
      expect(bodyWeightSentence(72.04, assumed: false), '입력한 체중 72 kg으로 계산했어요');
    });

    test('none entered: the default weight, rounded, as an estimate', () {
      expect(
        bodyWeightSentence(65, assumed: true),
        '체중이 입력되지 않아 65 kg으로 추정했어요',
      );
      // Both reports fall back to the same 65 kg, so all three screens say
      // the same sentence.
      for (final fallback in [
        ReportMetrics.defaultWeightKg,
        HoldMetrics.defaultWeightKg,
      ]) {
        expect(
          bodyWeightSentence(fallback, assumed: true),
          '체중이 입력되지 않아 65 kg으로 추정했어요',
        );
      }
    });

    test('the two cases never share their words', () {
      final entered = bodyWeightSentence(65, assumed: false);
      final assumed = bodyWeightSentence(65, assumed: true);
      expect(entered, isNot(assumed));
      expect(entered, isNot(contains('추정')));
      expect(assumed, isNot(contains('입력한')));
      expect('$entered $assumed', isNot(contains('기준')));
    });
  });

  group('BodyWeightNote', () {
    Future<TextTheme> show(WidgetTester tester, Widget note) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: Scaffold(body: note),
        ),
      );
      return Theme.of(tester.element(find.byType(BodyWeightNote))).textTheme;
    }

    testWidgets('shows the sentence once in grey 12/16, as 운동일지 writes it, '
        'and a screen reader reads it', (tester) async {
      final text = await show(
        tester,
        const BodyWeightNote(weightKg: 70, assumed: false),
      );
      final sentence = find.text('입력한 체중 70 kg으로 계산했어요');
      expect(sentence, findsOneWidget);
      final style = tester.widget<Text>(sentence).style!;
      expect(style, text.logNote.copyWith(color: AppColors.textSecondary));
      expect(style.fontSize, 12);
      expect(style.height, 16 / 12);
      expect(style.fontWeight, FontWeight.w500);
      expect(find.bySemanticsLabel('입력한 체중 70 kg으로 계산했어요'), findsOneWidget);
    });

    testWidgets('without an entered weight it says the default is an '
        'estimate', (tester) async {
      await show(tester, const BodyWeightNote(weightKg: 65, assumed: true));
      expect(find.text('체중이 입력되지 않아 65 kg으로 추정했어요'), findsOneWidget);
    });
  });
}

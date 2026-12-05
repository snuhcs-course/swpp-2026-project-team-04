import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gymrats_app/theme/app_theme.dart';
import 'package:gymrats_app/widgets/clothing_tip_dialog.dart';

void main() {
  var closed = false;

  /// A page whose 'ask' button shows the tip and notes when it closes.
  Future<void> open(
    WidgetTester tester, {
    Size size = const Size(412, 915),
    double textScale = 1,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    closed = false;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: TextScaler.linear(textScale)),
          child: child!,
        ),
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () async {
                await showDialog<void>(
                  context: context,
                  barrierDismissible: false,
                  builder: (_) => const ClothingTipDialog(),
                );
                closed = true;
              },
              child: const Text('ask'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('ask'));
    await tester.pumpAndSettle();
    expect(find.byType(ClothingTipDialog), findsOneWidget);
  }

  testWidgets('says to wear clothes that do not hang loose, and why', (
    tester,
  ) async {
    await open(tester);
    expect(find.text('늘어지지 않는 옷을 입어 주세요'), findsOneWidget);
    expect(
      find.text('헐렁하거나 늘어지는 옷은 자세 인식이 흔들려\n횟수가 제대로 세지지 않을 수 있어요.'),
      findsOneWidget,
    );
    expect(find.bySemanticsLabel('옷'), findsOneWidget);
    expect(find.widgetWithText(FilledButton, '확인'), findsOneWidget);
  });

  testWidgets('확인 closes it', (tester) async {
    await open(tester);
    await tester.tap(find.text('확인'));
    await tester.pumpAndSettle();
    expect(find.byType(ClothingTipDialog), findsNothing);
    expect(closed, isTrue);
  });

  testWidgets('a tap outside keeps it open; back closes it', (tester) async {
    await open(tester);
    await tester.tapAt(const Offset(4, 4));
    await tester.pumpAndSettle();
    expect(find.byType(ClothingTipDialog), findsOneWidget);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byType(ClothingTipDialog), findsNothing);
    expect(closed, isTrue);
  });

  testWidgets('fits a small phone and a large text size without overflow', (
    tester,
  ) async {
    await open(tester, size: const Size(320, 568));
    expect(tester.takeException(), isNull);
    await tester.tap(find.text('확인'));
    await tester.pumpAndSettle();

    await open(tester, size: const Size(360, 640), textScale: 1.6);
    expect(tester.takeException(), isNull);
    // The button stays reachable: the dialog scrolls.
    await tester.ensureVisible(find.text('확인'));
    await tester.tap(find.text('확인'));
    await tester.pumpAndSettle();
    expect(find.byType(ClothingTipDialog), findsNothing);
  });
}

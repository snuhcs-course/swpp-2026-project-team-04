import 'package:flutter/material.dart';

import '../services/feedback/hold_metrics.dart';
import '../theme/app_theme.dart';

/// The one sentence on the body weight the estimates (calories, lifted
/// weight) are reckoned with, the same under 운동일지's 운동량 and under the
/// match report's and the hold report's 운동 분석 (A18 spec 12.3, 12.4).
///
/// An entered weight is named as entered, to one decimal ("입력한 체중 70.5
/// kg으로 계산했어요"); without one, the default the estimates fall back to
/// is named rounded ("체중이 입력되지 않아 65 kg으로 추정했어요").
String bodyWeightSentence(double weightKg, {required bool assumed}) => assumed
    ? '체중이 입력되지 않아 ${weightKg.round()} kg으로 추정했어요'
    : '입력한 체중 ${HoldMetrics.oneDecimal(weightKg)} kg으로 계산했어요';

/// [bodyWeightSentence] once, in grey 12/16, heard as it reads.
class BodyWeightNote extends StatelessWidget {
  const BodyWeightNote({
    super.key,
    required this.weightKg,
    required this.assumed,
  });

  /// The weight the estimates use: the entered one, or the default.
  final double weightKg;

  /// Whether [weightKg] is the default because none was entered.
  final bool assumed;

  @override
  Widget build(BuildContext context) => Text(
    bodyWeightSentence(weightKg, assumed: assumed),
    style: Theme.of(context).textTheme.logNote
        .copyWith(color: AppColors.textSecondary),
  );
}

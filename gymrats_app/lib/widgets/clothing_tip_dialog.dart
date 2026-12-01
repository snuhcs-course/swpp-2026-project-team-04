import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Tells a new player, once before the first online battle, to wear
/// clothes that do not hang loose: loose clothes move the hips and knees the
/// pose estimator sees, so reps may not count. A clothes icon on a faint
/// box, the title, the reason and a lime 확인 button, in the same look as
/// the 무리하지 마세요 dialog ([SafeWarningDialog]).
///
/// Pops when 확인 or back is pressed; a tap outside does nothing.
class ClothingTipDialog extends StatelessWidget {
  const ClothingTipDialog({super.key});

  static const title = '늘어지지 않는 옷을 입어 주세요';

  /// Line breaks are written in: Korean would otherwise break inside a word.
  static const message = '헐렁하거나 늘어지는 옷은 자세 인식이 흔들려\n횟수가 제대로 세지지 않을 수 있어요.';

  /// The ink edge of 확인, as on [SafeWarningDialog].
  static const _edge = 2.0;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Dialog(
      backgroundColor: AppColors.card,
      insetPadding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.s32,
        vertical: AppSpacing.s24,
      ),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(AppRadius.sheet)),
        side: BorderSide(color: AppColors.border),
      ),
      child: ConstrainedBox(
        // Phone sized, like the other dialogs.
        constraints: const BoxConstraints(maxWidth: 360),
        // Scrolls rather than overflow on a short screen.
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.s24,
            AppSpacing.s24,
            AppSpacing.s24,
            AppSpacing.s16,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const DecoratedBox(
                decoration: BoxDecoration(
                  color: AppColors.cardHigh,
                  borderRadius: BorderRadius.all(
                    Radius.circular(AppRadius.small),
                  ),
                ),
                child: Padding(
                  padding: EdgeInsets.all(AppSpacing.s12),
                  child: Icon(
                    Icons.checkroom,
                    color: AppColors.ink,
                    size: 40,
                    semanticLabel: '옷',
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.s20),
              Text(
                title,
                textAlign: TextAlign.center,
                style: text.headlineSmall,
              ),
              const SizedBox(height: AppSpacing.s8),
              _KeepLines(
                child: Text(
                  message,
                  textAlign: TextAlign.center,
                  style: text.bodyLarge?.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.s24),
              FilledButton(
                onPressed: () => Navigator.pop(context),
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(54),
                  // Lime with an ink edge, as the design (palette B).
                  shape: const RoundedRectangleBorder(
                    borderRadius: BorderRadius.all(
                      Radius.circular(AppRadius.card),
                    ),
                    side: BorderSide(color: AppColors.ink, width: _edge),
                  ),
                  textStyle: text.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                child: const Text('확인'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Keeps [child]'s lines as they are written at the system's own text size,
/// shrinking them a little where a line is a few points too wide for the
/// dialog. With a larger text size the lines wrap as usual.
class _KeepLines extends StatelessWidget {
  const _KeepLines({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.textScalerOf(context).scale(1) > 1) return child;
    return FittedBox(fit: BoxFit.scaleDown, child: child);
  }
}

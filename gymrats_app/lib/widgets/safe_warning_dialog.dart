import 'dart:async';

import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import 'safe_warning_picture.dart';

/// Reminds the player not to overdo it, once a match is found and before
/// the pose setup: the player's character sweating at its exercise
/// ([SafeWarningPicture]), then 무리는 금물! and a lime 알겠어요 button
/// (A25, design `SfF` and `SfFoff`).
///
/// Pops true on 알겠어요. With [autoClose] (online matches) it also closes
/// by itself and pops true, because the server cancels a match whose
/// players are not ready in time. Back pops false, so the screen below can
/// ask whether to leave; a tap outside does nothing. Under the button a
/// line says what happens next; online it counts the seconds left (the
/// button shows no count).
class SafeWarningDialog extends StatefulWidget {
  const SafeWarningDialog({super.key, this.autoClose, this.characterId});

  /// How long it stays open at most, in whole seconds; null waits for
  /// 알겠어요.
  final Duration? autoClose;

  /// The player's character, drawn in the picture; null draws the default.
  final String? characterId;

  @override
  State<SafeWarningDialog> createState() => _SafeWarningDialogState();
}

class _SafeWarningDialogState extends State<SafeWarningDialog> {
  /// The ink edge of 알겠어요.
  static const _edge = 2.0;

  Timer? _tick;

  /// Seconds left on the countdown; null without [SafeWarningDialog.autoClose].
  int? _secondsLeft;

  /// Set once it has popped, so 알겠어요 and the countdown never pop twice.
  bool _closed = false;

  @override
  void initState() {
    super.initState();
    final autoClose = widget.autoClose;
    if (autoClose == null) return;
    _secondsLeft = autoClose.inSeconds;
    _tick = Timer.periodic(const Duration(seconds: 1), (_) {
      final left = _secondsLeft! - 1;
      if (left <= 0) {
        _close(confirmed: true);
      } else {
        setState(() => _secondsLeft = left);
      }
    });
  }

  void _close({required bool confirmed}) {
    if (_closed) return;
    _closed = true;
    _tick?.cancel();
    Navigator.pop(context, confirmed);
  }

  @override
  void dispose() {
    _tick?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final left = _secondsLeft;
    return PopScope<Object?>(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _close(confirmed: false);
      },
      child: Dialog(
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
          // Phone sized, like the exit dialog.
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
                SafeWarningPicture(characterId: widget.characterId),
                const SizedBox(height: AppSpacing.s20),
                Text(
                  '무리는 금물!',
                  textAlign: TextAlign.center,
                  style: text.headlineSmall,
                ),
                const SizedBox(height: AppSpacing.s8),
                // Line breaks are written in: Korean would otherwise break
                // inside a word.
                _KeepLines(
                  child: Text(
                    '숨이 차거나 아프면\n바로 멈춰요.',
                    textAlign: TextAlign.center,
                    style: text.bodyLarge?.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.s24),
                FilledButton(
                  onPressed: () => _close(confirmed: true),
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
                  child: const Text('알겠어요'),
                ),
                const SizedBox(height: AppSpacing.s12),
                _KeepLines(
                  child: Text(
                    left == null
                        ? '알겠어요를 누르면 자세 세팅을 시작해요'
                        : '$left초 뒤 자동으로 닫혀요',
                    textAlign: TextAlign.center,
                    style: text.bodyMedium?.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Keeps [child]'s lines as they are written at the system's own text size,
/// shrinking them a little where a line is a few points too wide for the
/// dialog: Korean would otherwise break inside a word and leave one
/// syllable alone. With a larger text size the lines wrap as usual, so the
/// letters keep the size the user asked for.
class _KeepLines extends StatelessWidget {
  const _KeepLines({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.textScalerOf(context).scale(1) > 1) return child;
    return FittedBox(fit: BoxFit.scaleDown, child: child);
  }
}

/// The route [showSafeWarning] pushes, for a screen that must be able to
/// close the warning itself: push it on the root navigator, as showDialog
/// does.
DialogRoute<bool> safeWarningRoute(
  BuildContext context, {
  Duration? autoClose,
  String? characterId,
}) => DialogRoute<bool>(
  context: context,
  barrierDismissible: false,
  barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
  themes: InheritedTheme.capture(
    from: context,
    to: Navigator.of(context, rootNavigator: true).context,
  ),
  builder: (_) =>
      SafeWarningDialog(autoClose: autoClose, characterId: characterId),
);

/// Shows [SafeWarningDialog] with [characterId]'s picture. True once it is
/// seen (알겠어요, or the countdown ran out), false when back closed it, and
/// null when something else removed it, such as a logout closing every
/// screen.
Future<bool?> showSafeWarning(
  BuildContext context, {
  Duration? autoClose,
  String? characterId,
}) => Navigator.of(context, rootNavigator: true).push(
  safeWarningRoute(context, autoClose: autoClose, characterId: characterId),
);

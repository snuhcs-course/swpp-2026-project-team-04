import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import 'accent_button.dart';
import 'grid_background.dart';

/// An online search or battle that ended without a result: a title, one
/// sentence in the user's words, and 다시 매칭 (when [onRematch] is given)
/// over 홈으로 돌아가기. The battle's cancel and the lobby's lost search
/// look the same (2026-11-29).
class BattleEndedView extends StatelessWidget {
  const BattleEndedView({
    super.key,
    required this.title,
    required this.message,
    required this.onHome,
    this.onRematch,
  });

  final String title;
  final String message;
  final VoidCallback onHome;
  final VoidCallback? onRematch;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Scaffold(
      body: GridBackground(
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(AppSpacing.s24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    title,
                    textAlign: TextAlign.center,
                    style: text.headlineMedium,
                  ),
                  const SizedBox(height: AppSpacing.s12),
                  Text(
                    message,
                    textAlign: TextAlign.center,
                    style: text.bodyLarge?.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.s24),
                  if (onRematch case final rematch?) ...[
                    AccentButton(title: '다시 매칭', onPressed: rematch),
                    const SizedBox(height: AppSpacing.s8),
                    TextButton(
                      onPressed: onHome,
                      child: const Text('홈으로 돌아가기'),
                    ),
                  ] else
                    AccentButton(title: '홈으로 돌아가기', onPressed: onHome),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Design Documentation 2.5.9: screens and widgets use only the names from
/// app_theme.dart. Checks the files listed in [_checked]; the older screens
/// join the list as they move onto the tokens (2.5, Iteration 2).
const _checked = [
  'lib/screens/login_screen.dart',
  'lib/screens/signup_screen.dart',
  'lib/screens/ai_setup_screen.dart',
  'lib/screens/arcade_boss_screen.dart',
  'lib/screens/arcade_flow.dart',
  'lib/screens/arcade_result_screen.dart',
  'lib/screens/arcade_screen.dart',
  'lib/screens/character_select_screen.dart',
  'lib/screens/coach_screen.dart',
  'lib/screens/feedback_screen.dart',
  'lib/screens/feedback_stats_screen.dart',
  'lib/screens/help_screen.dart',
  'lib/screens/body_settings_screen.dart',
  'lib/screens/history_screen.dart',
  'lib/screens/hold_report_screen.dart',
  'lib/screens/hold_stage_art.dart',
  'lib/screens/hold_stage_brief.dart',
  'lib/screens/hold_stage_play.dart',
  'lib/screens/hold_stage_result.dart',
  'lib/screens/hold_stage_screen.dart',
  'lib/screens/home_screen.dart',
  'lib/screens/home_shell_screen.dart',
  'lib/screens/match_feedback_screen.dart',
  'lib/screens/play_screen.dart',
  'lib/screens/result_screen.dart',
  'lib/screens/settings_screen.dart',
  'lib/screens/social_signup_screen.dart',
  'lib/screens/weekly_rankings_screen.dart',
  'lib/widgets/arcade_hold_music.dart',
  'lib/widgets/arcade_map.dart',
  'lib/widgets/arcade_parts.dart',
  'lib/widgets/arcade_play_card.dart',
  'lib/widgets/arcade_stage_sheet.dart',
  'lib/widgets/archive_cards.dart',
  'lib/widgets/archive_chart.dart',
  'lib/widgets/archive_match_row.dart',
  'lib/widgets/auth_cast.dart',
  'lib/widgets/auth_form.dart',
  'lib/widgets/battle_arena.dart',
  'lib/widgets/battle_art_path.dart',
  'lib/widgets/battle_banner.dart',
  'lib/widgets/battle_camera_area.dart',
  'lib/widgets/battle_camera_view.dart',
  'lib/widgets/battle_fighter.dart',
  'lib/widgets/battle_fx_motion.dart',
  'lib/widgets/battle_mode_card.dart',
  'lib/widgets/battle_online_events.dart',
  'lib/widgets/battle_reject_sign.dart',
  'lib/widgets/battle_result_button.dart',
  'lib/widgets/battle_stage.dart',
  'lib/widgets/battle_stage_events.dart',
  'lib/widgets/battle_stage_hud.dart',
  'lib/widgets/battle_stage_model.dart',
  'lib/widgets/body_weight_note.dart',
  'lib/widgets/character_draw_patch.dart',
  'lib/widgets/character_figure.dart',
  'lib/widgets/character_idle_rig.dart',
  'lib/widgets/character_idle_rig_data.dart',
  'lib/widgets/character_motion.dart',
  'lib/widgets/character_motion_data.dart',
  'lib/widgets/clothing_tip_dialog.dart',
  'lib/widgets/coach_graphics.dart',
  'lib/widgets/coach_parts.dart',
  'lib/widgets/coach_stage.dart',
  'lib/widgets/exercise_sheet.dart',
  'lib/widgets/feedback_charts.dart',
  'lib/widgets/feedback_parts.dart',
  'lib/widgets/feedback_stats_cards.dart',
  'lib/widgets/feedback_stats_chart.dart',
  'lib/widgets/feedback_stats_filters.dart',
  'lib/widgets/feedback_stats_slots.dart',
  'lib/widgets/feedback_stats_words.dart',
  'lib/widgets/form_fault_clip.dart',
  'lib/widgets/friend_battle_card.dart',
  'lib/widgets/friend_invite_parts.dart',
  'lib/widgets/friend_wait_view.dart',
  'lib/widgets/help_pictures.dart',
  'lib/widgets/help_rules.dart',
  'lib/widgets/hold_me_drawing_data.dart',
  'lib/widgets/hold_me_figure.dart',
  'lib/widgets/hold_me_rig.dart',
  'lib/widgets/hold_me_rig_data.dart',
  'lib/widgets/hold_me_scene.dart',
  'lib/widgets/lobby_character.dart',
  'lib/widgets/lobby_menu_item.dart',
  'lib/widgets/lobby_parts.dart',
  'lib/widgets/match_record_card.dart',
  'lib/widgets/pose_silhouette_squat.dart',
  'lib/widgets/report_charts.dart',
  'lib/widgets/report_figures.dart',
  'lib/widgets/report_parts.dart',
  'lib/widgets/result_cards.dart',
  'lib/widgets/result_report.dart',
  'lib/widgets/safe_warning_dialog.dart',
  'lib/widgets/safe_warning_picture.dart',
  'lib/widgets/tutorial_archive.dart',
  'lib/widgets/tutorial_draft.dart',
  'lib/widgets/tutorial_figure_painters.dart',
  'lib/widgets/tutorial_game_shot.dart',
  'lib/widgets/tutorial_modes.dart',
  'lib/widgets/tutorial_person.dart',
  'lib/widgets/tutorial_setup_scenes.dart',
  'lib/widgets/tutorial_welcome.dart',
  'lib/widgets/victory_defeat.dart',
  'lib/widgets/victory_ladder.dart',
  'lib/widgets/victory_motion.dart',
  'lib/widgets/victory_overlay.dart',
  'lib/widgets/victory_rig_data.dart',
  'lib/widgets/victory_scene.dart',
  'lib/widgets/weekly_rankings_banner.dart',
  'lib/widgets/weekly_rankings_empty_card.dart',
  'lib/widgets/weekly_rankings_my_card.dart',
  'lib/widgets/weekly_rankings_row.dart',
  'lib/widgets/weekly_rankings_rules_sheet.dart',
  'lib/widgets/weekly_rankings_tabs.dart',
];

/// Pattern and what it catches.
final _rules = <RegExp, String>{
  RegExp(r'Color\(0x'): 'a raw color',
  RegExp(r'(?<!App)\bColors\.(?!transparent)'): 'a Colors.* value',
  RegExp(r'fontSize\s*:'): 'a font size',
  // A number other than 0 among the arguments of EdgeInsets.
  RegExp(
    r'EdgeInsets\.\w+\([^()]*?(?<![\w.])(?!0\b)\d+(\.\d+)?(?![\w.])[^()]*\)',
  ): 'a bare padding number',
  RegExp(r'SizedBox\(\s*(height|width)\s*:\s*\d'): 'a bare gap',
  RegExp(r'Radius\.circular\(\s*\d'): 'a bare radius',
  RegExp(r'BorderRadius\.circular\(\s*\d'): 'a bare radius',
};

void main() {
  for (final path in _checked) {
    test('$path uses only design tokens', () {
      final source = File(path).readAsStringSync();
      final problems = <String>[];
      for (final MapEntry(key: pattern, value: what) in _rules.entries) {
        for (final match in pattern.allMatches(source)) {
          final line =
              '\n'.allMatches(source.substring(0, match.start)).length + 1;
          problems.add('$path:$line has $what: ${match[0]}');
        }
      }
      expect(problems, isEmpty, reason: problems.join('\n'));
    });
  }

  test('the checker catches raw values', () {
    const bad = '''
      Color(0xFF000000); Colors.white; fontSize: 12;
      EdgeInsets.all(16); SizedBox(height: 8); Radius.circular(12);
    ''';
    final caught = _rules.keys.where((p) => p.hasMatch(bad)).length;
    expect(caught, 6);
    const good = '''
      Colors.transparent; EdgeInsets.all(AppSpacing.s16);
      EdgeInsets.fromLTRB(AppSpacing.s20, 0, AppSpacing.s20, AppSpacing.s24);
      SizedBox(height: AppSpacing.s8); Radius.circular(AppRadius.small);
    ''';
    expect(_rules.keys.where((p) => p.hasMatch(good)), isEmpty);
  });
}

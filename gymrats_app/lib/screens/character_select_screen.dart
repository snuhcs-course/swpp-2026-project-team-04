import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/character_rig.dart';
import '../theme/app_theme.dart';
import '../viewmodels/character_select_viewmodel.dart';
import '../viewmodels/character_viewmodel.dart';
import '../widgets/character_figure.dart';

/// 캐릭터 선택 (A18 spec 3, design `Ui12CharFinal`; its cards `Ui12CharSel`
/// v c, spec 12.1), as a hero select: the picked character large on a grey
/// grid crossed by two lime bands, its number and name at the top right, and
/// under a line the five characters as face cards and "이 캐릭터로 하기",
/// which saves the pick and goes back.
/// Back goes back without saving. Opened from home's 캐릭터 row and 환경설정.
///
/// The cells and the button keep to the bottom; the character and the bands
/// fit the height left (the design is 360 x 780).
class CharacterSelectScreen extends StatefulWidget {
  const CharacterSelectScreen({super.key, this.createViewModel});

  /// Defaults to one on the app's [CharacterViewModel].
  final CharacterSelectViewModel Function()? createViewModel;

  @override
  State<CharacterSelectScreen> createState() => _CharacterSelectScreenState();
}

class _CharacterSelectScreenState extends State<CharacterSelectScreen> {
  late final CharacterSelectViewModel _viewModel;

  @override
  void initState() {
    super.initState();
    _viewModel =
        widget.createViewModel?.call() ??
        CharacterSelectViewModel(account: context.read<CharacterViewModel>());
  }

  @override
  void dispose() {
    _viewModel.dispose();
    super.dispose();
  }

  /// Saves the pick and goes back, once: a second tap while saving, or a
  /// tap before the account's saved character is read, does nothing, and a
  /// page that was left meanwhile (system back) is not left twice.
  Future<void> _confirm() async {
    if (_viewModel.saving || !_viewModel.ready) return;
    await _viewModel.confirm();
    if (!mounted || ModalRoute.of(context)?.isCurrent != true) return;
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: CustomPaint(
        painter: const CharacterSelectGridPainter(),
        child: ListenableBuilder(
          listenable: _viewModel,
          builder: (context, _) {
            final options = _viewModel.options;
            final picked = _viewModel.selectedArt;
            final index = options.indexWhere((art) => art.id == picked.id);
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: _Stage(
                    art: picked,
                    number: index + 1,
                    count: options.length,
                  ),
                ),
                SafeArea(
                  top: false,
                  child: _Bottom(
                    options: options,
                    selected: _viewModel.selected,
                    onSelect: _viewModel.select,
                    ready: _viewModel.ready,
                    onConfirm: _confirm,
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

/// The stage above the line: the two lime bands, the back button and
/// "02 / CHARACTER", the number and the name, and the picked character
/// idling large over its shadow. Its bands reach up behind the status bar.
class _Stage extends StatelessWidget {
  const _Stage({required this.art, required this.number, required this.count});

  final CharacterArt art;

  /// 1 to [count], in the cells' order.
  final int number;
  final int count;

  /// The design's stage: 588 high from the screen's top to the line, the
  /// header 28 from the top (under a 20 high status bar).
  static const designHeight = 588.0;
  static const _designStatusBar = 20.0;

  /// The character's scale and its feet over the line in the design: the
  /// line moved up 8 for the taller cards (spec 12.1), the character and
  /// its shadow did not, so the feet stay at 566.
  static const figureScale = 2.45;
  static const _feetOverLine = 22.0;

  /// The shadow under the feet: 196 x 20, ink at 16%.
  static const _shadowSize = Size(196, 20);
  static const _shadowAlpha = 0.16;

  /// The name block's top under the header's top, and its bottom: the
  /// character's box keeps below it.
  static const _nameTop = 76.0;
  static const _nameBottom = 170.0;

  /// How large the character is in a stage [height] high (inside the safe
  /// area): the design's 2.45 at the design's height, smaller when less is
  /// left under the name block, never larger.
  static double scaleFor(double height) {
    const designInside = designHeight - _designStatusBar;
    final fit = (height - _nameBottom) / (designInside - _nameBottom);
    return figureScale * fit.clamp(0.0, 1.0);
  }

  @override
  Widget build(BuildContext context) {
    final rig = CharacterRig.standard;
    final top = MediaQuery.paddingOf(context).top;
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final height = constraints.maxHeight;
        final scale = scaleFor(height - top);
        final share = scale / figureScale;
        final feet = Offset(width / 2, height - _feetOverLine * share);
        final shadow = Size(
          _shadowSize.width * share,
          _shadowSize.height * share,
        );
        return Stack(
          clipBehavior: Clip.hardEdge,
          children: [
            Positioned.fill(
              child: CustomPaint(painter: CharacterSelectBandsPainter()),
            ),
            Positioned(
              left: feet.dx - shadow.width / 2,
              top: feet.dy - shadow.height / 2,
              width: shadow.width,
              height: shadow.height,
              child: DecoratedBox(
                decoration: ShapeDecoration(
                  color: AppColors.ink.withValues(alpha: _shadowAlpha),
                  shape: const OvalBorder(),
                ),
              ),
            ),
            Positioned(
              left: feet.dx - rig.anchorX * scale,
              top: feet.dy - rig.anchorY * scale,
              child: ExcludeSemantics(
                child: CharacterIdleFigure(
                  key: ValueKey(art.id),
                  characterId: art.id,
                  scale: scale,
                ),
              ),
            ),
            Positioned(
              left: 0,
              right: 0,
              top: top,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.s20,
                  AppSpacing.s8,
                  AppSpacing.s20,
                  0,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const _Header(),
                    _NameBlock(name: art.name, number: number, count: count),
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

/// The grey grid behind the screen, as the design draws it: 24 apart, the
/// gray line color at 7% (the app's shared grid is 28 at 6%).
class CharacterSelectGridPainter extends CustomPainter {
  const CharacterSelectGridPainter();

  static const spacing = 24.0;
  static const alpha = 0.07;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = AppColors.line.withValues(alpha: alpha)
      ..strokeWidth = 1;
    for (var x = 0.0; x <= size.width; x += spacing) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
    }
    for (var y = 0.0; y <= size.height; y += spacing) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }
  }

  @override
  bool shouldRepaint(CharacterSelectGridPainter oldDelegate) => false;
}

/// The two lime bands across the stage (the design's OW3 ground): from 52%
/// of its height at the left to 30% at the right in lime, and from 84% to
/// 66% in the deeper lime, both down to the line.
class CharacterSelectBandsPainter extends CustomPainter {
  /// Each band's top at the left and at the right, as shares of the height,
  /// and its color.
  static const bands = [
    (0.52, 0.30, AppColors.accent),
    (0.84, 0.66, AppColors.accentDeep),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    for (final (left, right, color) in bands) {
      canvas.drawPath(
        Path()
          ..moveTo(0, size.height * left)
          ..lineTo(size.width, size.height * right)
          ..lineTo(size.width, size.height)
          ..lineTo(0, size.height)
          ..close(),
        Paint()..color = color,
      );
    }
  }

  @override
  bool shouldRepaint(CharacterSelectBandsPainter oldDelegate) => false;
}

/// The back button (a white rounded square) and "02 / CHARACTER".
class _Header extends StatelessWidget {
  const _Header();

  static const _buttonSize = 44.0;
  static const _arrowSize = 24.0;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        IconButton(
          onPressed: () => Navigator.maybePop(context),
          tooltip: '뒤로',
          icon: const Icon(Icons.chevron_left_rounded, size: _arrowSize),
          style: IconButton.styleFrom(
            fixedSize: const Size.square(_buttonSize),
            minimumSize: const Size.square(_buttonSize),
            padding: EdgeInsets.zero,
            backgroundColor: AppColors.card,
            foregroundColor: AppColors.ink,
            shape: const RoundedRectangleBorder(
              borderRadius: BorderRadius.all(Radius.circular(AppRadius.small)),
              side: BorderSide(color: AppColors.border),
            ),
          ),
        ),
        const SizedBox(width: AppSpacing.s12),
        Expanded(
          // The page's heading for a screen reader, as the old title was.
          child: Semantics(
            header: true,
            label: '캐릭터 선택',
            excludeSemantics: true,
            child: Text(
              '02 / CHARACTER',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.characterPageTag,
            ),
          ),
        ),
      ],
    );
  }
}

/// At the top right: a lime diamond and "01 / 05", the name in Do Hyeon 50
/// leaning, and a short ink line. The name stays on one line, shrunk to fit
/// when it is too wide; it and the number keep the design's size at any
/// system text size, as the old name band did (user, 2026-11-14).
class _NameBlock extends StatelessWidget {
  const _NameBlock({
    required this.name,
    required this.number,
    required this.count,
  });

  final String name;
  final int number;
  final int count;

  /// Under the header (44 high, its top 28): the design's 104.
  static const _gap = _Stage._nameTop - 44;
  static const _diamond = 12.0;
  static const _diamondEdge = 2.0;
  static const _rowGap = 6.0;
  static const _underline = Size(46, 4);
  static const _lean = -10.0;

  /// The block's right edge is 22 from the screen's, 2 inside the header's.
  static const _rightInset = 2.0;

  static String twoDigits(int value) => value.toString().padLeft(2, '0');

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return MediaQuery.withNoTextScaling(
      child: Padding(
        padding: const EdgeInsets.only(top: _gap, right: _rightInset),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                Transform.rotate(
                  angle: math.pi / 4,
                  child: Container(
                    width: _diamond,
                    height: _diamond,
                    decoration: BoxDecoration(
                      color: AppColors.accent,
                      border: Border.all(
                        color: AppColors.ink,
                        width: _diamondEdge,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.s8),
                Text(
                  '${twoDigits(number)} / ${twoDigits(count)}',
                  style: text.characterNumber,
                ),
              ],
            ),
            const SizedBox(height: _rowGap),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerRight,
              child: Transform(
                alignment: Alignment.bottomRight,
                transform: Matrix4.skewX(_lean * math.pi / 180),
                child: Padding(
                  padding: const EdgeInsets.only(right: AppSpacing.s4),
                  child: Text(
                    name,
                    maxLines: 1,
                    softWrap: false,
                    style: text.characterBigName,
                  ),
                ),
              ),
            ),
            const SizedBox(height: _rowGap),
            Container(
              width: _underline.width,
              height: _underline.height,
              decoration: const ShapeDecoration(
                color: AppColors.ink,
                shape: StadiumBorder(),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Under the stage: the line, the five face cards (the picked one lime and
/// raised, its name in a lime tag under it), and the button.
class _Bottom extends StatelessWidget {
  const _Bottom({
    required this.options,
    required this.selected,
    required this.onSelect,
    required this.ready,
    required this.onConfirm,
  });

  final List<CharacterArt> options;
  final String selected;
  final ValueChanged<String> onSelect;
  final bool ready;
  final VoidCallback onConfirm;

  static const _line = 1.5;
  static const _lineAlpha = 0.22;

  /// From the line's top to the cards: the design's 598 - 588.
  static const _rowGap = 10.0;

  /// From the tag to the button: 710 - 700. The design moves the button to
  /// 712; it stays at 710, enough under the tag (user, 2026-12-01).
  static const _buttonGap = 10.0;

  /// Under the button: the design's 18.
  static const _end = 18.0;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          height: _line,
          color: AppColors.ink.withValues(alpha: _lineAlpha),
        ),
        const SizedBox(height: _rowGap - _line),
        SizedBox(
          height: _Cell.height,
          child: Semantics(
            container: true,
            label: '캐릭터',
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final (i, art) in options.indexed) ...[
                  if (i > 0) const SizedBox(width: _Cell.gap),
                  _Cell(
                    art: art,
                    picked: art.id == selected,
                    onTap: () => onSelect(art.id),
                  ),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: _NameTag.gap),
        SizedBox(
          height: _NameTag.height,
          // Until the saved character is read, the tag's row says so: the
          // pick it would name is not known yet.
          child: !ready
              ? Center(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      '저장된 캐릭터를 불러오는 중…',
                      style: Theme.of(context).textTheme.characterCaption,
                    ),
                  ),
                )
              : LayoutBuilder(
                  builder: (context, constraints) {
                    final index = options.indexWhere((a) => a.id == selected);
                    if (index < 0) return const SizedBox.shrink();
                    const width = _Cell.width;
                    final row =
                        options.length * width +
                        (options.length - 1) * _Cell.gap;
                    final left = (constraints.maxWidth - row) / 2;
                    return CustomSingleChildLayout(
                      delegate: NameTagLayout(
                        centerX: left + index * (width + _Cell.gap) + width / 2,
                      ),
                      child: _NameTag(name: options[index].name),
                    );
                  },
                ),
        ),
        const SizedBox(height: _buttonGap),
        Center(
          // Not pressable until the saved character is read (home
          // normally opens only after that).
          child: IgnorePointer(
            ignoring: !ready,
            child: _ConfirmButton(onPressed: onConfirm),
          ),
        ),
        const SizedBox(height: _end),
      ],
    );
  }
}

/// One character's cell: its face, cropped, on white; the picked one lime
/// with a thicker edge, raised.
class _Cell extends StatelessWidget {
  const _Cell({required this.art, required this.picked, required this.onTap});

  final CharacterArt art;
  final bool picked;
  final VoidCallback onTap;

  /// A card 60 wide and 76 high, 5 apart (spec 12.1): the face, and under
  /// it the shoulders and the gloves.
  static const width = 60.0;
  static const height = 76.0;
  static const size = Size(width, height);
  static const gap = 5.0;
  static const _corner = 10.0;
  static const _edge = 2.0;
  static const _pickedEdge = 3.0;
  static const _raise = 4.0;

  /// Where the face goes inside the edge.
  static const _faceAt = Offset(28, 31);

  @override
  Widget build(BuildContext context) {
    final rig = CharacterRig.standard;
    final faces = CharacterSelectFaces.faces;
    final (face, crop) = faces[art.id] ?? faces[CharacterRig.defaultId]!;
    final edge = picked ? _pickedEdge : _edge;
    final scale = crop * CharacterSelectFaces.share;
    final shape = RoundedRectangleBorder(
      borderRadius: const BorderRadius.all(Radius.circular(_corner)),
      side: BorderSide(color: AppColors.ink, width: edge),
    );
    return SizedBox(
      width: width,
      child: Column(
        children: [
          Transform.translate(
            offset: Offset(0, picked ? -_raise : 0),
            child: Semantics(
              button: true,
              selected: picked,
              label: '${art.name}, ${art.species}',
              onTap: onTap,
              excludeSemantics: true,
              child: Material(
                color: picked ? AppColors.accent : AppColors.card,
                shape: shape,
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: onTap,
                  child: SizedBox.fromSize(
                    size: size,
                    child: Stack(
                      clipBehavior: Clip.hardEdge,
                      children: [
                        Positioned(
                          left: edge + _faceAt.dx - face.dx,
                          top: edge + _faceAt.dy - face.dy,
                          width: rig.boxWidth,
                          height: rig.boxHeight,
                          child: Transform(
                            origin: face,
                            transform: Matrix4.diagonal3Values(scale, scale, 1),
                            child: CharacterFigure(characterId: art.id),
                          ),
                        ),
                        // The edge over the face.
                        Positioned.fill(
                          child: IgnorePointer(
                            child: DecoratedBox(
                              decoration: ShapeDecoration(shape: shape),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Lays the picked cell's name tag out under the middle of its cell
/// ([centerX]), moved in just enough to stay inside the row's box: a long
/// name under the first or the last cell of a narrow phone is not cut.
class NameTagLayout extends SingleChildLayoutDelegate {
  NameTagLayout({required this.centerX});

  final double centerX;

  @override
  BoxConstraints getConstraintsForChild(BoxConstraints constraints) =>
      constraints.loosen();

  @override
  Offset getPositionForChild(Size size, Size childSize) {
    final room = math.max(0.0, size.width - childSize.width);
    return Offset((centerX - childSize.width / 2).clamp(0.0, room), 0);
  }

  @override
  bool shouldRelayout(NameTagLayout oldDelegate) =>
      oldDelegate.centerX != centerX;
}

/// The picked character's name in a lime tag with an ink edge, Do Hyeon 13
/// at the design's size at any system text size.
class _NameTag extends StatelessWidget {
  const _NameTag({required this.name});

  final String name;

  static const gap = 6.0;
  static const height = 20.0;
  static const _edge = 1.5;
  static const _corner = 5.0;
  static const _side = 6.0;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: Container(
        height: height,
        padding: const EdgeInsets.symmetric(horizontal: _side),
        decoration: BoxDecoration(
          color: AppColors.accent,
          border: Border.all(color: AppColors.ink, width: _edge),
          borderRadius: const BorderRadius.all(Radius.circular(_corner)),
        ),
        // As wide as the name, centred in the tag's height.
        child: Center(
          widthFactor: 1,
          child: Text(
            name,
            maxLines: 1,
            textScaler: TextScaler.noScaling,
            style: Theme.of(context).textTheme.characterTagName,
          ),
        ),
      ),
    );
  }
}

/// Where each character's face is in its 140 x 160 box, and how much the
/// design crops it (its `F`): a card shows the face at [share] of that.
abstract final class CharacterSelectFaces {
  static const faces = {
    'mouse': (Offset(74, 60), 0.9),
    'kangaroo': (Offset(82, 60), 0.95),
    'bear': (Offset(84, 62), 0.88),
    'penguin': (Offset(84, 58), 0.9),
    'seal': (Offset(78, 66), 0.92),
  };

  /// The first design's 0.66 on its 56 wide cell, grown with the 60 wide
  /// card and zoomed 1.16 (spec 12.1, `Ui12CharSel` v c).
  static const share = 0.66 * (60 / 56) * 1.16;
}

/// "이 캐릭터로 하기" with an arrow, on a lime pill with an ink edge and an
/// ink shadow under it (the design's button; the screen's one main button).
class _ConfirmButton extends StatelessWidget {
  const _ConfirmButton({required this.onPressed});

  final VoidCallback onPressed;

  static const size = Size(232, 52);
  static const _edge = 2.5;
  static const _shadow = 4.0;
  static const _arrow = 22.0;

  @override
  Widget build(BuildContext context) {
    const shape = StadiumBorder(
      side: BorderSide(color: AppColors.ink, width: _edge),
    );
    return Semantics(
      button: true,
      child: Container(
        width: size.width,
        height: size.height,
        decoration: const ShapeDecoration(
          shape: StadiumBorder(),
          shadows: [
            BoxShadow(color: AppColors.ink, offset: Offset(0, _shadow)),
          ],
        ),
        child: Material(
          color: AppColors.accent,
          shape: shape,
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onPressed,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s16),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      '이 캐릭터로 하기',
                      style: Theme.of(context).textTheme.characterButton,
                    ),
                    const SizedBox(width: AppSpacing.s8),
                    const Icon(
                      Icons.arrow_forward_rounded,
                      size: _arrow,
                      color: AppColors.ink,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

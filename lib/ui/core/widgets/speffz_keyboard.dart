import 'package:flutter/material.dart';

import '../../../domain/cube/cube_state.dart';
import '../../../domain/cube/speffz.dart';
import '../theme/app_theme.dart';

/// Ergonomic A–X Speffz keypad grouped by face (U, L, F, R, B, D).
class SpeffzKeyboard extends StatelessWidget {
  const SpeffzKeyboard({
    super.key,
    required this.onLetterTap,
    this.onBackspace,
    this.onClear,
    this.disabledLetters = const {},
    this.highlightedCorrect,
    this.highlightedWrong,
    this.showFaceColors = true,
    this.compact = false,
  });

  final ValueChanged<String> onLetterTap;
  final VoidCallback? onBackspace;
  final VoidCallback? onClear;
  final Set<String> disabledLetters;
  final String? highlightedCorrect;
  final String? highlightedWrong;
  final bool showFaceColors;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    const faces = [
      CubeFace.u,
      CubeFace.l,
      CubeFace.f,
      CubeFace.r,
      CubeFace.b,
      CubeFace.d,
    ];
    final keyHeight = compact ? 40.0 : 48.0;
    final scheme = Theme.of(context).colorScheme;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var rowIdx = 0; rowIdx < 3; rowIdx++) ...[
          if (rowIdx > 0) SizedBox(height: compact ? 4 : 6),
          Row(
            children: [
              Expanded(
                child: _FaceGroup(
                  face: faces[rowIdx * 2],
                  keyHeight: keyHeight,
                  onLetterTap: onLetterTap,
                  disabledLetters: disabledLetters,
                  highlightedCorrect: highlightedCorrect,
                  highlightedWrong: highlightedWrong,
                  showFaceColors: showFaceColors,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _FaceGroup(
                  face: faces[rowIdx * 2 + 1],
                  keyHeight: keyHeight,
                  onLetterTap: onLetterTap,
                  disabledLetters: disabledLetters,
                  highlightedCorrect: highlightedCorrect,
                  highlightedWrong: highlightedWrong,
                  showFaceColors: showFaceColors,
                ),
              ),
            ],
          ),
        ],
        if (onBackspace != null || onClear != null) ...[
          SizedBox(height: compact ? 6 : 8),
          Row(
            children: [
              if (onClear != null)
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: onClear,
                    style: OutlinedButton.styleFrom(
                      minimumSize: Size(48, compact ? 42 : 48),
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                    ),
                    icon: const Icon(Icons.delete_outline_rounded, size: 17),
                    label: const Text('Wyczyść'),
                  ),
                ),
              if (onClear != null && onBackspace != null)
                const SizedBox(width: 8),
              if (onBackspace != null)
                Expanded(
                  child: FilledButton.tonalIcon(
                    onPressed: onBackspace,
                    style: FilledButton.styleFrom(
                      minimumSize: Size(48, compact ? 42 : 48),
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      backgroundColor: scheme.surfaceContainerHigh,
                    ),
                    icon: const Icon(Icons.backspace_outlined, size: 17),
                    label: const Text('Cofnij'),
                  ),
                ),
            ],
          ),
        ],
      ],
    );
  }
}

class _FaceGroup extends StatelessWidget {
  const _FaceGroup({
    required this.face,
    required this.keyHeight,
    required this.onLetterTap,
    required this.disabledLetters,
    required this.highlightedCorrect,
    required this.highlightedWrong,
    required this.showFaceColors,
  });

  final CubeFace face;
  final double keyHeight;
  final ValueChanged<String> onLetterTap;
  final Set<String> disabledLetters;
  final String? highlightedCorrect;
  final String? highlightedWrong;
  final bool showFaceColors;

  @override
  Widget build(BuildContext context) {
    final letters = Speffz.lettersByFace[face]!;
    final scheme = Theme.of(context).colorScheme;
    final accent = CubePalette.faceAccent(face);

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (showFaceColors)
          Padding(
            padding: const EdgeInsets.only(bottom: 3, left: 2, right: 2),
            child: Row(
              children: [
                Text(
                  face.code,
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w900,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(width: 4),
                Expanded(
                  child: Container(
                    height: 3,
                    decoration: BoxDecoration(
                      color: accent,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
              ],
            ),
          ),
        Row(
          children: [
            for (var i = 0; i < letters.length; i++) ...[
              if (i > 0) const SizedBox(width: 4),
              Expanded(
                child: _buildKey(context, letters[i], scheme),
              ),
            ],
          ],
        ),
      ],
    );
  }

  Widget _buildKey(BuildContext context, String letter, ColorScheme scheme) {
    final isDisabled = disabledLetters.contains(letter);
    final isCorrect = highlightedCorrect == letter;
    final isWrong = highlightedWrong == letter;

    Color bg = scheme.surfaceContainerHigh;
    Color fg = scheme.onSurface;
    if (isCorrect) {
      bg = const Color(0xFF15803D);
      fg = Colors.white;
    } else if (isWrong) {
      bg = const Color(0xFFB91C1C);
      fg = Colors.white;
    } else if (isDisabled) {
      bg = scheme.surfaceContainer;
      fg = scheme.onSurfaceVariant.withValues(alpha: 0.4);
    }

    return Semantics(
      button: true,
      enabled: !isDisabled,
      excludeSemantics: true,
      label:
          'Litera $letter${isCorrect ? ", poprawna odpowiedź" : ""}${isWrong ? ", błędna odpowiedź" : ""}${isDisabled ? ", bufor wyłączony" : ""}',
      child: Material(
        color: bg,
        borderRadius: BorderRadius.circular(10),
        child: InkWell(
          onTap: isDisabled ? null : () => onLetterTap(letter),
          borderRadius: BorderRadius.circular(10),
          child: SizedBox(
            height: keyHeight,
            child: Center(
              child: Text(
                letter,
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: fg,
                    ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

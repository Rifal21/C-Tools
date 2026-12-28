import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/engine.dart';
import '../core/motion.dart';
import '../core/pro.dart';
import '../core/store.dart';
import '../core/theme.dart';

/// [lift] raises the message above a button fixed to the bottom of the screen.
void toast(BuildContext context, String message, {double lift = 0}) => ScaffoldMessenger.of(context)
  ..hideCurrentSnackBar()
  ..showSnackBar(SnackBar(content: Text(message), margin: EdgeInsets.fromLTRB(16, 0, 16, 12 + lift)));

/// Keeps the clock and status icons readable while coloured content scrolls beneath them.
class StatusStrip extends StatelessWidget {
  const StatusStrip({super.key, required this.color, required this.child});

  final Color color;
  final Widget child;

  @override
  Widget build(BuildContext context) => Stack(
    children: [
      Positioned.fill(child: child),
      Positioned(
        left: 0,
        right: 0,
        top: 0,
        height: MediaQuery.paddingOf(context).top,
        child: ColoredBox(color: color),
      ),
    ],
  );
}

/// Marks work that Pro does straight away and everyone else gets after an ad. Owners never see it.
class ProBadge extends ConsumerWidget {
  const ProBadge({super.key, this.padding = EdgeInsets.zero});

  final EdgeInsets padding;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!ref.watch(flagsProvider).ads || ref.watch(proProvider.select((p) => p.active))) return const SizedBox.shrink();
    return Padding(
      padding: padding,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
        decoration: BoxDecoration(
          color: Hue.ink,
          borderRadius: BorderRadius.circular(8),
          // Keeps its edge on dark cards, where ink would melt into the background.
          border: Border.all(color: Hue.sun, width: 1.5),
        ),
        child: capText(
          const Text(
            'PRO',
            style: TextStyle(fontFamily: 'Gabarito', fontWeight: FontWeight.w800, fontSize: 12, height: 1.3, letterSpacing: 0.4, color: Hue.sun),
          ),
          max: 1.3,
        ),
      ),
    );
  }
}

/// The one main action on a screen.
class BigButton extends StatelessWidget {
  const BigButton({
    super.key,
    required this.label,
    required this.onTap,
    this.icon,
    this.color,
    this.textColor,
    this.busy = false,
    this.badge,
  });

  /// Follows the label, such as a [ProBadge].
  final Widget? badge;
  final String label;
  final VoidCallback? onTap;
  final IconData? icon;
  final Color? color, textColor;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final off = onTap == null && !busy;
    final back = off ? context.tone.line : color ?? scheme.primary;
    final front = off ? context.tone.muted : textColor ?? (color == null ? scheme.onPrimary : Hue.ink);
    return Squish(
      onTap: busy ? null : onTap,
      color: back,
      radius: 20,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 58),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (busy)
                SizedBox.square(dimension: 20, child: CircularProgressIndicator(strokeWidth: 3, color: front))
              else if (icon != null)
                Icon(icon, color: front, size: 22),
              if (busy || icon != null) const SizedBox(width: 10),
              Flexible(
                child: capText(
                  Text(
                    label,
                    textAlign: TextAlign.center,
                    style: context.type.titleMedium!.copyWith(color: front),
                  ),
                  max: 1.5,
                ),
              ),
              ?badge,
            ],
          ),
        ),
      ),
    );
  }
}

/// A choice among a few. The chosen one is filled with the tool's colour and carries a tick,
/// so the state never depends on colour alone.
class Choice extends StatelessWidget {
  const Choice({super.key, required this.label, required this.selected, required this.onTap, required this.color, this.hint, this.pro = false});

  /// Wears the [ProBadge].
  final bool pro;
  final String label;
  final String? hint;
  final bool selected;
  final VoidCallback onTap;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final tone = context.tone;
    final front = selected ? Hue.ink : tone.text;
    return Squish(
      onTap: onTap,
      selected: selected,
      color: selected ? color : tone.card,
      radius: 14,
      border: BorderSide(color: selected ? color : tone.line, width: 1.5),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 10),
          child: Row(
            mainAxisSize: hint == null ? MainAxisSize.min : MainAxisSize.max,
            children: [
              AnimatedSize(
                duration: const Duration(milliseconds: 180),
                child: selected
                    ? const Padding(
                        padding: EdgeInsets.only(right: 7),
                        child: Icon(Icons.check_rounded, size: 19, color: Hue.ink),
                      )
                    : const SizedBox.shrink(),
              ),
              Flexible(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(label, style: context.type.labelLarge!.copyWith(color: front, height: 1.25)),
                    if (hint != null)
                      Text(hint!, style: context.type.bodySmall!.copyWith(color: selected ? Hue.ink : tone.muted)),
                  ],
                ),
              ),
              if (pro) const ProBadge(padding: EdgeInsets.only(left: 9)),
            ],
          ),
        ),
      ),
    );
  }
}

class OptionGroup extends StatelessWidget {
  const OptionGroup({super.key, required this.label, required this.child});

  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 22),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(header: true, child: Text(label, style: context.type.titleSmall)),
        const SizedBox(height: 10),
        child,
      ],
    ),
  );
}

class RoundIcon extends StatelessWidget {
  const RoundIcon({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
    this.color,
    this.iconColor,
    this.size = 48,
  });

  final IconData icon;
  final String label;
  final VoidCallback? onTap;
  final Color? color, iconColor;
  final double size;

  @override
  Widget build(BuildContext context) => Tooltip(
    message: label,
    excludeFromSemantics: true,
    child: Squish(
      onTap: onTap,
      label: label,
      color: color ?? Colors.transparent,
      radius: size / 2,
      child: SizedBox.square(
        dimension: size,
        child: Icon(
          icon,
          color: onTap == null ? context.tone.muted.withValues(alpha: 0.5) : iconColor ?? context.tone.text,
          size: 23,
        ),
      ),
    ),
  );
}

/// A note the reader should act on or know about. Not used for decoration.
class Notice extends StatelessWidget {
  const Notice(this.text, {super.key, this.icon = Icons.info_outline_rounded, this.action});

  final String text;
  final IconData icon;
  final Widget? action;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.fromLTRB(14, 13, 16, 13),
    decoration: BoxDecoration(color: context.tone.card, borderRadius: BorderRadius.circular(16)),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 21, color: context.tone.text),
        const SizedBox(width: 11),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(text, style: context.type.bodyMedium),
              if (action != null) Padding(padding: const EdgeInsets.only(top: 8), child: action),
            ],
          ),
        ),
      ],
    ),
  );
}

/// Native thumbnail of a PDF page or picture, with loading and failure states.
class Preview extends ConsumerStatefulWidget {
  const Preview(this.path, {super.key, this.page = 0, this.width = 240, this.fit = BoxFit.cover, this.turns = 0});

  final String path;
  final int page, width;
  final BoxFit fit;

  /// Quarter turns, for previews of a rotation that has not been applied yet.
  final int turns;

  @override
  ConsumerState<Preview> createState() => _PreviewState();
}

class _PreviewState extends ConsumerState<Preview> {
  // Lazy, so sound files never ask for a picture.
  late Future<String> _file = _load();

  Future<String> _load() => ref.read(engineProvider).thumbnail(widget.path, page: widget.page, width: widget.width);

  @override
  void didUpdateWidget(Preview old) {
    super.didUpdateWidget(old);
    if (old.path != widget.path || old.page != widget.page || old.width != widget.width) _file = _load();
  }

  @override
  Widget build(BuildContext context) => switch (widget.path.split('.').last) {
    'm4a' => const _Sign(Icons.graphic_eq_rounded, Hue.aqua),
    'txt' => const _Sign(Icons.notes_rounded, Hue.leaf),
    'docx' => const _Sign(Icons.description_rounded, Hue.sky),
    'xlsx' => const _Sign(Icons.table_chart_rounded, Hue.leaf),
    _ => _picture(),
  };

  Widget _picture() => FutureBuilder(
    future: _file,
    builder: (context, snap) {
      if (snap.hasError) {
        if (snap.error case EngineError(code: 'E_PASSWORD_REQUIRED')) return const _Sign(Icons.lock_rounded, Hue.tomato);
        return ColoredBox(
          color: context.tone.line,
          child: Center(child: Icon(Icons.broken_image_outlined, color: context.tone.muted)),
        );
      }
      if (!snap.hasData) return ColoredBox(color: context.tone.line);
      final image = Image.file(
        File(snap.data!),
        fit: widget.fit,
        gaplessPlayback: true,
        errorBuilder: (_, _, _) => ColoredBox(color: context.tone.line),
      );
      return widget.turns % 4 == 0 ? image : RotatedBox(quarterTurns: widget.turns, child: image);
    },
  );
}

/// Stands in for files that have no picture of their own.
class _Sign extends StatelessWidget {
  const _Sign(this.icon, this.color);

  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: color,
    child: Center(child: Icon(icon, color: Hue.ink, size: 30)),
  );
}

Future<bool> confirm(
  BuildContext context, {
  required String title,
  required String body,
  required String yes,
  required String no,
}) async =>
    await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(body),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: Text(no)),
          FilledButton(
            style: FilledButton.styleFrom(
              minimumSize: const Size(48, 48),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            ),
            onPressed: () => Navigator.pop(context, true),
            child: Text(yes),
          ),
        ],
      ),
    ) ??
    false;

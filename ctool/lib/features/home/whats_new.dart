import 'package:flutter/material.dart';

import '../../core/release_notes.dart';
import '../../core/theme.dart';
import '../../l10n/app_localizations.dart';
import '../../widgets/common.dart';

/// What changed, as a sheet: after an update, or before downloading one. [action] is the main button, when there is one.
Future<void> showNotes(BuildContext context, {required String title, required List<NoteLine> notes, Widget? action}) =>
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (context) {
        final l = L10n.of(context);
        return ConstrainedBox(
          constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.85),
          child: SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(title, style: context.type.headlineMedium),
                  const SizedBox(height: 12),
                  Flexible(child: SingleChildScrollView(child: NotesList(notes))),
                  const SizedBox(height: 16),
                  action ?? BigButton(label: l.newOk, color: Hue.leaf, onTap: () => Navigator.pop(context)),
                ],
              ),
            ),
          ),
        );
      },
    );

class NotesList extends StatelessWidget {
  const NotesList(this.notes, {super.key});

  final List<NoteLine> notes;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      for (final (i, n) in notes.indexed)
        if (n.heading)
          Padding(
            padding: EdgeInsets.only(top: i == 0 ? 0 : 14, bottom: 6),
            child: Text(n.text, style: context.type.titleMedium),
          )
        else if (n.bullet)
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 7, right: 10),
                  child: Container(
                    width: 6,
                    height: 6,
                    decoration: const BoxDecoration(color: Hue.leaf, shape: BoxShape.circle),
                  ),
                ),
                Expanded(child: Text(n.text, style: context.type.bodyMedium)),
              ],
            ),
          )
        else
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Text(n.text, style: context.type.bodyMedium),
          ),
    ],
  );
}

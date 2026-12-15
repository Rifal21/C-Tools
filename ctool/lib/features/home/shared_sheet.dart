import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/engine.dart';
import '../../core/store.dart';
import '../../core/theme.dart';
import '../../l10n/app_localizations.dart';
import '../../registry/tool.dart';
import '../../registry/tools.dart';
import '../../widgets/common.dart';
import '../viewer/viewer_screen.dart';
import 'tool_tile.dart';

/// FR-C03: files arrived through "Share" or "Open with"; offer only the tools that take them.
Future<Tool?> showSharedSheet(BuildContext context, List<PickedFile> files) =>
    showModalBottomSheet<Tool>(context: context, isScrollControlled: true, builder: (context) => _SharedSheet(files));

class _SharedSheet extends ConsumerWidget {
  const _SharedSheet(this.files);

  final List<PickedFile> files;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = L10n.of(context);
    final tools = visibleTools(
      ref.watch(flagsProvider),
    ).where((t) => t.source == ToolSource.files && t.accepts(files.map((f) => f.kind))).toList();
    final single = files.length == 1 && files.single.error == null ? files.single : null;
    // The built-in viewer shows pages and pictures, not moving video.
    final viewable = single != null && single.kind != FileKind.video;
    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.7,
      maxChildSize: 0.94,
      builder: (context, scroll) => ListView(
        controller: scroll,
        padding: EdgeInsets.fromLTRB(16, 0, 16, 16 + MediaQuery.paddingOf(context).bottom),
        children: [
          Text(l.sharedTitle, style: context.type.headlineMedium),
          const SizedBox(height: 4),
          Text(
            single?.name ?? l.filesCount(files.length),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: context.type.bodyMedium!.copyWith(color: context.tone.muted),
          ),
          const SizedBox(height: 16),
          if (viewable)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: BigButton(
                label: l.preview,
                icon: Icons.visibility_rounded,
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute<void>(
                    builder: (_) => ViewerScreen(path: single.path, name: single.name, pages: single.pages),
                  ),
                ),
              ),
            ),
          if (tools.isEmpty) Notice(l.sharedNone),
          for (final t in tools) ToolRow(t, onTap: (context) => Navigator.pop(context, t)),
        ],
      ),
    );
  }
}

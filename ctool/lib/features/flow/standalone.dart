import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/engine.dart';
import '../../core/store.dart';
import '../../l10n/app_localizations.dart';
import '../../registry/tool.dart';
import '../../widgets/common.dart';
import 'result_view.dart';

/// For tools with their own screen: runs one job, records it, and shows the usual result page.
Future<void> runStandalone(
  BuildContext context,
  WidgetRef ref, {
  required Tool tool,
  required String job,
  required Map<String, Object?> options,
}) async {
  final l = L10n.of(context);
  final private = ref.read(settingsProvider).keep == Keep.private;
  final history = ref.read(historyProvider.notifier);
  try {
    final done = await ref.read(engineProvider).run(tool: job, inputs: const [], options: options, notice: tool.busy(l), l10n: l);
    if (!context.mounted) return;
    if (!private) {
      await ref.read(settingsProvider.notifier).used(tool.id);
      await history.add(tool.id, const [], done);
    }
    if (!context.mounted) return;
    await Navigator.push(
      context,
      MaterialPageRoute<void>(
        builder: (context) => Scaffold(
          body: ResultView(
            tool: tool,
            outputs: done.outputs,
            dir: done.dir,
            inputSize: 0,
            private: private,
            celebrate: true,
            onDelete: () async {
              await history.remove(done.id, done.dir);
              if (context.mounted) Navigator.pop(context);
            },
          ),
        ),
      ),
    );
    if (private) await history.remove(done.id, done.dir);
  } on EngineError catch (e) {
    if (context.mounted) toast(context, e.message(l));
  }
}

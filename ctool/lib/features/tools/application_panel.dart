import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';

import '../../core/engine.dart';
import '../../core/format.dart';
import '../../core/motion.dart';
import '../../core/theme.dart';
import '../../l10n/app_localizations.dart';
import '../../registry/tool.dart';
import '../../widgets/common.dart';
import '../flow/flow_controller.dart';

/// One place in the bundle, such as "CV", and what was put there.
class ApplicationSlot {
  ApplicationSlot(this.id, this.name);

  final String id;

  /// Only for slots the user named; the rest follow the app's language.
  final String? name;
  final files = <PickedFile>[];
}

class ApplicationSession extends ChangeNotifier {
  final slots = [
    for (final id in const ['letter', 'cv', 'diploma', 'grades', 'id', 'photo', 'police', 'certs']) ApplicationSlot(id, null),
  ];

  /// Files that arrive from another tool or from sharing go where their name suggests.
  static String guess(String name) {
    final n = name.toLowerCase();
    bool has(List<String> words) => words.any(n.contains);
    if (RegExp(r'(^|[^a-z])cv([^a-z]|$)').hasMatch(n) || has(['riwayat hidup', 'resume', 'curriculum'])) return 'cv';
    if (has(['lamaran', 'cover letter'])) return 'letter';
    if (has(['transkrip', 'nilai', 'transcript'])) return 'grades';
    if (has(['ijazah', 'diploma', 'skl'])) return 'diploma';
    if (has(['ktp', 'id card'])) return 'id';
    if (has(['pas foto', 'pasfoto', 'pas_foto'])) return 'photo';
    if (has(['skck'])) return 'police';
    if (has(['sertifikat', 'certificate', 'piagam'])) return 'certs';
    return 'other';
  }
}

class ApplicationPanel extends StatefulWidget {
  const ApplicationPanel({super.key, required this.flow});

  final FlowController flow;

  @override
  State<ApplicationPanel> createState() => _ApplicationPanelState();
}

class _ApplicationPanelState extends State<ApplicationPanel> {
  late ApplicationSession _s;

  FlowController get _flow => widget.flow;

  @override
  void initState() {
    super.initState();
    _attach();
  }

  void _attach() {
    if (_flow.session case final ApplicationSession s) {
      _s = s;
      return;
    }
    _s = ApplicationSession();
    _flow.session = _s;
    if (_flow.files.isNotEmpty) {
      for (final f in _flow.files) {
        final id = ApplicationSession.guess(f.name);
        final slot = _s.slots.where((s) => s.id == id).firstOrNull ?? ApplicationSlot('other', baseName(f.name));
        if (!_s.slots.contains(slot)) _s.slots.add(slot);
        slot.files.add(f);
      }
      WidgetsBinding.instance.addPostFrameCallback((_) => _sync());
    }
  }

  String _name(ApplicationSlot s, L10n l) =>
      s.name ??
      switch (s.id) {
        'letter' => l.apLetter,
        'cv' => l.apCv,
        'diploma' => l.apDiploma,
        'grades' => l.apGrades,
        'id' => l.apId,
        'photo' => l.apPhoto,
        'police' => l.apPolice,
        'certs' => l.apCerts,
        _ => l.apOther,
      };

  /// Slots in order become the job's flat file list plus how many belong to each name.
  void _sync() {
    if (!mounted) return;
    final l = L10n.of(context);
    final used = _s.slots.where((s) => s.files.isNotEmpty).toList();
    _flow.options['groups'] = [
      for (final s in used) {'name': cleanName(_name(s, l)), 'count': s.files.length},
    ];
    _flow.setFiles([for (final s in used) ...s.files]);
  }

  Future<void> _fill(ApplicationSlot slot) async {
    final room = _flow.maxFiles - _flow.files.length;
    final l = L10n.of(context);
    final picked = await _flow.collect!();
    if (picked.isEmpty || !mounted) return;
    slot.files.addAll(picked.take(room));
    _sync();
    if (picked.length > room) toast(context, l.maxFiles(_flow.maxFiles), lift: 84);
  }

  Future<void> _addSlot() async {
    final l = L10n.of(context);
    final name = await showDialog<String>(
      context: context,
      builder: (_) => _NameDialog(title: l.apAdd, label: l.apName),
    );
    if (name == null || !mounted) return;
    final slot = ApplicationSlot('other', name);
    setState(() => _s.slots.add(slot));
    await _fill(slot);
  }

  @override
  Widget build(BuildContext context) {
    final l = L10n.of(context);
    // "Another application" clears the session; start over with it.
    if (!identical(_flow.session, _s)) _attach();
    final color = _flow.tool.color;
    final o = _flow.options;
    void move(int from, int to) => setState(() {
      _s.slots.insert(to, _s.slots.removeAt(from));
      _sync();
    });
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 640),
        child: CustomScrollView(
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 10),
              sliver: SliverToBoxAdapter(child: Text(l.apHint, style: context.type.bodySmall)),
            ),
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              sliver: SliverReorderableList(
                itemCount: _s.slots.length,
                onReorderItem: move,
                proxyDecorator: (child, _, _) => Material(color: Colors.transparent, child: child),
                itemBuilder: (context, i) {
                  final s = _s.slots[i];
                  return ReorderableDelayedDragStartListener(
                    key: ObjectKey(s),
                    index: i,
                    child: Semantics(
                      customSemanticsActions: {
                        if (i > 0) CustomSemanticsAction(label: l.orgLeft): () => move(i, i - 1),
                        if (i < _s.slots.length - 1) CustomSemanticsAction(label: l.orgRight): () => move(i, i + 1),
                      },
                      child: _slot(s, _name(s, l), l, color),
                    ),
                  );
                },
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 26),
              sliver: SliverToBoxAdapter(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    TextButton.icon(onPressed: _addSlot, icon: const Icon(Icons.add_rounded), label: Text(l.apAdd)),
                    OptionGroup(
                      label: l.apOutput,
                      child: Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          for (final (v, label) in [('one', l.apOne), ('each', l.apEach)])
                            Choice(label: label, selected: o['output'] == v, color: color, onTap: () => _flow.set('output', v)),
                        ],
                      ),
                    ),
                    OptionGroup(
                      label: l.apLimit,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              for (final kb in const [200, 300, 500, 1024, 2048, 5120, 0])
                                Choice(
                                  label: kb == 0
                                      ? l.ppNoLimit
                                      : formatBytes(kb * 1024, Localizations.localeOf(context).languageCode),
                                  selected: o['target_kb'] == kb.toDouble(),
                                  color: color,
                                  onTap: () => _flow.set('target_kb', kb.toDouble()),
                                ),
                            ],
                          ),
                          if (o['output'] == 'each')
                            Padding(
                              padding: const EdgeInsets.only(top: 8),
                              child: Text(l.apEachHint, style: context.type.bodySmall),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _slot(ApplicationSlot s, String name, L10n l, Color color) {
    final filled = s.files.isNotEmpty;
    final locale = Localizations.localeOf(context).languageCode;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Squish(
        color: context.tone.card,
        radius: 18,
        onTap: () => _fill(s),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 8, 6, 8),
          child: Column(
            children: [
              Row(
                children: [
                  AnimatedContainer(
                    duration: Duration(milliseconds: calm(context) ? 0 : 260),
                    width: 30,
                    height: 30,
                    decoration: BoxDecoration(
                      color: filled ? color : Colors.transparent,
                      shape: BoxShape.circle,
                      border: Border.all(color: filled ? color : context.tone.line, width: 2),
                    ),
                    child: filled ? const Icon(Icons.check_rounded, size: 20, color: Hue.ink) : null,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(name, style: context.type.titleSmall),
                        if (!filled) Text(l.apEmpty, style: context.type.bodySmall),
                      ],
                    ),
                  ),
                  RoundIcon(icon: Icons.add_rounded, label: l.apPick(name), onTap: () => _fill(s)),
                ],
              ),
              for (final f in s.files)
                Row(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: SizedBox(width: 34, height: 42, child: Preview(f.path, width: 120)),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        f.kind == FileKind.pdf
                            ? '${f.name}, ${l.pagesCount(f.pages ?? 0)}'
                            : '${f.name}, ${formatBytes(f.size, locale)}',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: context.type.bodySmall,
                      ),
                    ),
                    RoundIcon(
                      icon: Icons.close_rounded,
                      label: l.removeFile(f.name),
                      onTap: () {
                        s.files.remove(f);
                        _sync();
                      },
                    ),
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NameDialog extends StatefulWidget {
  const _NameDialog({required this.title, required this.label});

  final String title, label;

  @override
  State<_NameDialog> createState() => _NameDialogState();
}

class _NameDialogState extends State<_NameDialog> {
  final _text = TextEditingController();

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  void _done() {
    final name = cleanName(_text.text);
    if (name.isNotEmpty) Navigator.pop(context, name);
  }

  @override
  Widget build(BuildContext context) {
    final l = L10n.of(context);
    return AlertDialog(
      title: Text(widget.title),
      content: TextField(
        controller: _text,
        autofocus: true,
        maxLength: 40,
        textCapitalization: TextCapitalization.sentences,
        onSubmitted: (_) => _done(),
        decoration: InputDecoration(labelText: widget.label, counterText: ''),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: Text(l.cancel)),
        FilledButton(
          style: FilledButton.styleFrom(
            minimumSize: const Size(48, 48),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          ),
          onPressed: _done,
          child: Text(l.addMore),
        ),
      ],
    );
  }
}

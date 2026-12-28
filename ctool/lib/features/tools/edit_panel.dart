import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart' show DateFormat;

import '../../core/engine.dart';
import '../../core/motion.dart';
import '../../core/store.dart';
import '../../core/theme.dart';
import '../../l10n/app_localizations.dart';
import '../../widgets/common.dart';
import '../flow/flow_controller.dart';
import 'bg_editor.dart';

/// A fill-in field that came with the PDF.
class PdfField {
  const PdfField({
    required this.name,
    required this.label,
    required this.type,
    required this.page,
    this.value,
    this.options = const [],
    this.multiline = false,
    this.max,
  });

  factory PdfField.fromMap(Map<Object?, Object?> m) => PdfField(
    name: '${m['name']}',
    label: '${m['label']}',
    type: '${m['type']}',
    page: (m['page'] as num?)?.toInt() ?? 1,
    value: m['value'],
    options: [for (final o in (m['options'] as List? ?? const [])) '$o'],
    multiline: m['multiline'] == true,
    max: (m['max'] as num?)?.toInt(),
  );

  final String name, label, type;
  final int page;
  final Object? value;
  final List<String> options;
  final bool multiline;
  final int? max;
}

/// Ink that reads as filled in by hand on most forms.
const _blue = Color(0xFF0B3FA8);

/// DOC-14. Text, ticks, crosses, a white cover and a highlighter on the page, and the PDF's own form fields.
class EditPanel extends ConsumerStatefulWidget {
  const EditPanel({super.key, required this.flow});

  final FlowController flow;

  @override
  ConsumerState<EditPanel> createState() => _EditPanelState();
}

class _EditPanelState extends ConsumerState<EditPanel> {
  late final Engine _engine = ref.read(engineProvider);
  int _page = 1;
  int? _active;
  double _pageRatio = 1.414;
  double _pinchStart = 0;
  List<PdfField> _fields = const [];

  FlowController get _flow => widget.flow;
  List<Map<String, Object?>> get _marks => _flow.options['marks']! as List<Map<String, Object?>>;
  Map<String, Object?> get _values => _flow.options['fields']! as Map<String, Object?>;
  String get _path => _flow.files.single.path;
  int get _count => _flow.files.single.pages ?? 1;

  @override
  void initState() {
    super.initState();
    _measure();
    _engine.pdfFieldsRaw(_path).then((f) {
      if (mounted) setState(() => _fields = [for (final m in f) PdfField.fromMap(m)]);
    }, onError: (_) {});
  }

  Future<void> _measure() async {
    final page = _page;
    try {
      final image = await loadImage(await _engine.thumbnail(_path, page: page - 1, width: 1000));
      final ratio = image.height / image.width;
      image.dispose();
      if (mounted && page == _page) setState(() => _pageRatio = ratio);
    } on EngineError catch (e) {
      if (mounted) toast(context, e.message(L10n.of(context)));
    } catch (_) {
      // The page keeps the usual A4 shape; editing still works.
    }
  }

  void _go(int page) {
    setState(() {
      _page = page;
      _active = null;
    });
    _measure();
  }

  void _put(Map<String, Object?> mark) {
    _active = _marks.length;
    _flow.set('marks', [
      ..._marks,
      {'page': _page, ...mark},
    ]);
  }

  void _update(int i, Map<String, Object?> changes) => _flow.set('marks', [..._marks]..[i] = {..._marks[i], ...changes});

  void _remove(int i) {
    _active = null;
    _flow.set('marks', [..._marks]..removeAt(i));
  }

  Future<String?> _ask(String initial) => showDialog<String>(
    context: context,
    builder: (_) => _TextDialog(initial: initial),
  );

  Future<void> _addText([String? preset]) async {
    final text = preset ?? await _ask('');
    if (text == null || text.trim().isEmpty) return;
    final last = _marks.lastWhere((m) => m['kind'] == 'text', orElse: () => const {});
    _put({
      'kind': 'text',
      'text': text,
      'x': 0.1,
      'y': 0.45,
      // The look of the last text, so a form is filled in one style.
      'size': last['size'] ?? 0.022,
      'color': last['color'] ?? _blue.toARGB32() & 0xFFFFFF,
      'font': last['font'] ?? 'sans',
      'bold': last['bold'] ?? false,
    });
  }

  void _addSign(String kind) => _put({'kind': kind, 'x': 0.45, 'y': 0.4, 'w': 0.045, 'color': _blue.toARGB32() & 0xFFFFFF});

  void _addBox(String kind) => _put({'kind': kind, 'x': 0.2, 'y': 0.3, 'w': 0.4, 'h': kind == 'cover' ? 0.035 : 0.022});

  Future<void> _openForm() async {
    await Navigator.push(
      context,
      MaterialPageRoute<void>(
        builder: (_) => _FormPage(fields: _fields, flow: _flow),
      ),
    );
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final l = L10n.of(context);
    final locale = Localizations.localeOf(context).languageCode;
    final active = _active != null && _active! < _marks.length ? _marks[_active!] : null;
    final filled = _values.length;
    return Column(
      children: [
        // One short line: the page itself needs the room more than an explanation does.
        if (_fields.isNotEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 10, 14, 0),
            child: Squish(
              color: _flow.tool.color,
              radius: 16,
              onTap: _openForm,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(14, 10, 10, 10),
                child: Row(
                  children: [
                    const Icon(Icons.edit_note_rounded, color: Hue.ink),
                    const SizedBox(width: 10),
                    Expanded(
                      child: capText(
                        Text(
                          filled == 0 ? l.edFormFound(_fields.length) : l.edFormFilled(filled),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: context.type.labelLarge!.copyWith(color: Hue.ink),
                        ),
                        max: 1.3,
                      ),
                    ),
                    const Icon(Icons.chevron_right_rounded, color: Hue.ink),
                  ],
                ),
              ),
            ),
          ),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 6),
            child: Center(
              child: AspectRatio(
                aspectRatio: 1 / _pageRatio,
                child: LayoutBuilder(
                  builder: (context, box) => GestureDetector(
                    onTap: () => setState(() => _active = null),
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        ColoredBox(
                          color: Colors.white,
                          child: Preview(_path, page: _page - 1, width: 1000, fit: BoxFit.fill),
                        ),
                        for (final (i, m) in _marks.indexed)
                          if (m['page'] == _page) _mark(i, m, box.biggest, l),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        if (_count > 1)
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              RoundIcon(icon: Icons.chevron_left_rounded, label: l.sgPrev, onTap: _page > 1 ? () => _go(_page - 1) : null),
              Text(l.sgPageOf(_count, _page), style: context.type.labelLarge),
              RoundIcon(icon: Icons.chevron_right_rounded, label: l.sgNext, onTap: _page < _count ? () => _go(_page + 1) : null),
            ],
          ),
        // The same row, so the page never changes size under a finger that is placing something.
        SizedBox(
          height: 76,
          child: AnimatedSwitcher(
            duration: Duration(milliseconds: calm(context) ? 0 : 180),
            child: active != null && active['kind'] == 'text'
                ? _TextStyleBar(
                    key: const ValueKey('style'),
                    mark: active,
                    color: _flow.tool.color,
                    onChange: (c) => _update(_active!, c),
                    onEdit: () async {
                      final text = await _ask('${active['text']}');
                      if (text != null && text.trim().isNotEmpty && mounted) _update(_active!, {'text': text});
                    },
                    onDone: () => setState(() => _active = null),
                  )
                : ListView(
                    key: const ValueKey('tools'),
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                    children: [
                      _tool(l.edText, Icons.title_rounded, () => _addText()),
                      _tool(l.edDate, Icons.today_rounded, () => _addText(DateFormat.yMMMMd(locale).format(DateTime.now()))),
                      _tool(l.edCheck, Icons.check_rounded, () => _addSign('check')),
                      _tool(l.edCross, Icons.close_rounded, () => _addSign('cross')),
                      _tool(l.edCover, Icons.rectangle_outlined, () => _addBox('cover')),
                      _tool(l.edHighlight, Icons.border_color_rounded, () => _addBox('highlight')),
                    ],
                  ),
          ),
        ),
        if (!largeText(context))
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
            child: Text(l.edNote, textAlign: TextAlign.center, style: context.type.bodySmall),
          ),
      ],
    );
  }

  Widget _tool(String label, IconData icon, VoidCallback onTap) => Padding(
    padding: const EdgeInsets.only(right: 8),
    child: Squish(
      color: _flow.tool.color,
      radius: 16,
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14),
        child: Row(
          children: [
            Icon(icon, color: Hue.ink, size: 22),
            const SizedBox(width: 7),
            capText(Text(label, style: context.type.labelLarge!.copyWith(color: Hue.ink)), max: 1.3),
          ],
        ),
      ),
    ),
  );

  /// The preview draws with the same font and proportions as the PDF, so what is seen is what is written.
  TextStyle _textStyle(Map<String, Object?> m, double pageWidth) => TextStyle(
    // Nothing from the app's theme, such as its letter spacing, may widen the preview past the PDF.
    inherit: false,
    letterSpacing: 0,
    fontFamily: m['font'] == 'serif' ? 'serif' : 'PlusJakartaSans',
    fontWeight: m['bold'] == true ? FontWeight.w700 : FontWeight.w400,
    fontSize: (m['size']! as num).toDouble() * pageWidth,
    height: 1.25,
    color: Color(0xFF000000 | ((m['color'] as num?)?.toInt() ?? 0)),
  );

  Size _sizeOf(Map<String, Object?> m, Size area) => switch (m['kind']) {
    'text' => (TextPainter(
      text: TextSpan(text: '${m['text']}', style: _textStyle(m, area.width)),
      textDirection: TextDirection.ltr,
      textScaler: TextScaler.noScaling,
    )..layout()).size,
    'check' || 'cross' => Size.square((m['w']! as num).toDouble() * area.width),
    _ => Size((m['w']! as num).toDouble() * area.width, (m['h']! as num).toDouble() * area.height),
  };

  void _move(int i, Map<String, Object?> m, Size area, Offset delta) {
    final size = _sizeOf(m, area);
    _update(i, {
      'x': ((m['x']! as num).toDouble() + delta.dx / area.width).clamp(0.0, (1 - size.width / area.width).clamp(0.0, 1.0)),
      'y': ((m['y']! as num).toDouble() + delta.dy / area.height).clamp(0.0, (1 - size.height / area.height).clamp(0.0, 1.0)),
    });
  }

  void _grow(int i, Map<String, Object?> m, Size area, {Offset delta = Offset.zero, double factor = 1}) {
    switch (m['kind']) {
      case 'text':
        final size = (m['size']! as num).toDouble();
        final next = factor != 1 ? size * factor : size + delta.dy / area.width * 0.5;
        _update(i, {'size': next.clamp(0.008, 0.12)});
      case 'check' || 'cross':
        final w = (m['w']! as num).toDouble();
        _update(i, {'w': (factor != 1 ? w * factor : w + delta.dx / area.width).clamp(0.015, 0.2)});
      default:
        _update(i, {
          'w': (factor != 1 ? (m['w']! as num) * factor : (m['w']! as num) + delta.dx / area.width).clamp(0.02, 1.0),
          'h': (factor != 1 ? (m['h']! as num) * factor : (m['h']! as num) + delta.dy / area.height).clamp(0.008, 1.0),
        });
    }
  }

  Widget _mark(int i, Map<String, Object?> m, Size area, L10n l) {
    final size = _sizeOf(m, area);
    final on = _active == i;
    // Room around the mark for the handles, so they never sit on top of it.
    const knob = 88.0;
    final kind = m['kind'];
    // Handles go round the other side near an edge of the page, where they would be cut off.
    final left = (m['x']! as num).toDouble() * area.width;
    final top = (m['y']! as num).toDouble() * area.height;
    final atRight = left + size.width + knob / 2 > area.width;
    final atTop = top < knob / 2;
    final atBottom = top + size.height + knob / 2 > area.height;
    final color = Color(0xFF000000 | ((m['color'] as num?)?.toInt() ?? 0));
    final Widget body = switch (kind) {
      'text' => Text(
        '${m['text']}',
        textScaler: TextScaler.noScaling,
        softWrap: false,
        overflow: TextOverflow.visible,
        style: _textStyle(m, area.width),
      ),
      'check' => Icon(Icons.check_rounded, color: color, size: size.width),
      'cross' => Icon(Icons.close_rounded, color: color, size: size.width),
      'highlight' => const ColoredBox(color: Color(0x61FFD42E)),
      _ => const ColoredBox(color: Colors.white),
    };
    return Positioned(
      left: (m['x']! as num).toDouble() * area.width - knob / 2,
      top: (m['y']! as num).toDouble() * area.height - knob / 2,
      width: size.width + knob,
      height: size.height + knob,
      child: Semantics(
        container: true,
        label: switch (kind) {
          'text' => '${l.edText}: ${m['text']}',
          'check' => l.edCheck,
          'cross' => l.edCross,
          'cover' => l.edCover,
          _ => l.edHighlight,
        },
        customSemanticsActions: {
          CustomSemanticsAction(label: l.sgBigger): () => _grow(i, m, area, factor: 1.15),
          CustomSemanticsAction(label: l.sgSmaller): () => _grow(i, m, area, factor: 1 / 1.15),
          CustomSemanticsAction(label: l.sgRemove): () => _remove(i),
        },
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            // The whole area, margin included, takes the finger: a tick is smaller than a fingertip.
            Positioned.fill(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => setState(() => _active = i),
                onScaleStart: (_) {
                  setState(() => _active = i);
                  _pinchStart = 1;
                },
                onScaleUpdate: (d) {
                  final now = _marks[i];
                  if (d.pointerCount > 1) {
                    _grow(i, now, area, factor: d.scale / _pinchStart);
                    _pinchStart = d.scale;
                  } else {
                    _move(i, now, area, d.focalPointDelta);
                  }
                },
                child: Padding(
                  padding: const EdgeInsets.all(knob / 2),
                  child: DecoratedBox(
                    position: DecorationPosition.foreground,
                    decoration: BoxDecoration(
                      border: Border.all(
                        color: on ? const Color(0xFF0B5ED7) : (kind == 'cover' ? const Color(0x33000000) : Colors.transparent),
                        width: on ? 2 : 1,
                      ),
                    ),
                    child: body,
                  ),
                ),
              ),
            ),
            if (on) ...[
              Positioned(
                left: atRight ? 0 : null,
                right: atRight ? null : 0,
                top: atTop ? null : 0,
                bottom: atTop ? 0 : null,
                child: _knob(Icons.close_rounded, l.sgRemove, onTap: () => _remove(i)),
              ),
              Positioned(
                left: atRight ? 0 : null,
                right: atRight ? null : 0,
                top: atBottom ? 0 : null,
                bottom: atBottom ? null : 0,
                child: _knob(
                  Icons.open_in_full_rounded,
                  l.sgBigger,
                  // A handle moved to the other side grows the mark when pulled the other way.
                  onDrag: (d) => _grow(i, _marks[i], area, delta: Offset(atRight ? -d.dx : d.dx, atBottom ? -d.dy : d.dy)),
                  onTap: () => _grow(i, _marks[i], area, factor: 1.15),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _knob(IconData icon, String label, {required VoidCallback onTap, void Function(Offset delta)? onDrag}) => Semantics(
    button: true,
    label: label,
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      onPanUpdate: onDrag == null ? null : (d) => onDrag(d.delta),
      child: SizedBox.square(
        dimension: 44,
        child: Center(
          child: Container(
            width: 28,
            height: 28,
            decoration: const BoxDecoration(color: Color(0xFF0B5ED7), shape: BoxShape.circle),
            child: Icon(icon, size: 16, color: Colors.white),
          ),
        ),
      ),
    ),
  );
}

/// Colour, weight and typeface of the chosen text.
class _TextStyleBar extends StatelessWidget {
  const _TextStyleBar({
    super.key,
    required this.mark,
    required this.color,
    required this.onChange,
    required this.onEdit,
    required this.onDone,
  });

  final Map<String, Object?> mark;
  final Color color;
  final ValueChanged<Map<String, Object?>> onChange;
  final VoidCallback onEdit, onDone;

  @override
  Widget build(BuildContext context) {
    final l = L10n.of(context);
    final ink = (mark['color'] as num?)?.toInt() ?? 0;
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
      child: Row(
        spacing: 8,
        children: [
          RoundIcon(icon: Icons.check_circle_rounded, label: l.edFormDone, onTap: onDone),
          Choice(label: l.edEdit, selected: false, color: color, onTap: onEdit),
          for (final (c, label) in [(0x14183A, l.sgBlack), (0x0B3FA8, l.sgBlue)])
            Choice(label: label, selected: ink == c, color: color, onTap: () => onChange({'color': c})),
          Choice(label: l.edBold, selected: mark['bold'] == true, color: color, onTap: () => onChange({'bold': mark['bold'] != true})),
          for (final (f, label) in [('sans', l.edSans), ('serif', l.edSerif)])
            Choice(label: label, selected: (mark['font'] ?? 'sans') == f, color: color, onTap: () => onChange({'font': f})),
        ],
      ),
    );
  }
}

/// The PDF's own fields as an ordinary form, page by page.
class _FormPage extends StatefulWidget {
  const _FormPage({required this.fields, required this.flow});

  final List<PdfField> fields;
  final FlowController flow;

  @override
  State<_FormPage> createState() => _FormPageState();
}

class _FormPageState extends State<_FormPage> {
  Map<String, Object?> get _values => widget.flow.options['fields']! as Map<String, Object?>;

  void _set(String name, Object? value) {
    widget.flow.set('fields', {..._values, name: value});
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final l = L10n.of(context);
    final tool = widget.flow.tool;
    final pages = widget.fields.map((f) => f.page).toSet().toList()..sort();
    return Scaffold(
      appBar: AppBar(title: Text(l.edFormTitle)),
      body: SafeArea(
        top: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          children: [
            for (final p in pages)
              OptionGroup(
                label: l.edFormPage(p),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (final f in widget.fields.where((f) => f.page == p))
                      Padding(padding: const EdgeInsets.only(bottom: 10), child: _field(f, tool.color)),
                  ],
                ),
              ),
            const SizedBox(height: 8),
            SwitchListTile(
              value: widget.flow.options['flatten'] == true,
              onChanged: (v) {
                widget.flow.set('flatten', v);
                setState(() {});
              },
              contentPadding: const EdgeInsets.symmetric(horizontal: 4),
              title: Text(l.edFlatten, style: context.type.titleSmall),
              subtitle: Text(l.edFlattenHint, style: context.type.bodySmall),
            ),
            const SizedBox(height: 12),
            BigButton(label: l.edFormDone, color: tool.color, onTap: () => Navigator.pop(context)),
          ],
        ),
      ),
    );
  }

  Widget _field(PdfField f, Color color) {
    final value = _values.containsKey(f.name) ? _values[f.name] : f.value;
    return switch (f.type) {
      'check' => CheckboxListTile(
        value: value == true,
        onChanged: (v) => _set(f.name, v == true),
        contentPadding: EdgeInsets.zero,
        controlAffinity: ListTileControlAffinity.leading,
        title: Text(f.label, style: context.type.bodyLarge),
      ),
      'choice' => Wrap(
        spacing: 8,
        runSpacing: 8,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Text(f.label, style: context.type.titleSmall),
          for (final o in f.options) Choice(label: o, selected: value == o, color: color, onTap: () => _set(f.name, o)),
        ],
      ),
      _ => TextFormField(
        initialValue: value is String ? value : '',
        maxLength: f.max,
        minLines: f.multiline ? 2 : 1,
        maxLines: f.multiline ? 6 : 1,
        textCapitalization: TextCapitalization.sentences,
        onChanged: (v) => _set(f.name, v),
        decoration: InputDecoration(labelText: f.label),
      ),
    };
  }
}

/// Owns its field, which must live until the closing animation is over.
class _TextDialog extends StatefulWidget {
  const _TextDialog({required this.initial});

  final String initial;

  @override
  State<_TextDialog> createState() => _TextDialogState();
}

class _TextDialogState extends State<_TextDialog> {
  late final _text = TextEditingController(text: widget.initial);

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = L10n.of(context);
    return AlertDialog(
      title: Text(l.edText),
      content: TextField(
        controller: _text,
        autofocus: true,
        minLines: 1,
        maxLines: 6,
        textCapitalization: TextCapitalization.sentences,
        decoration: InputDecoration(hintText: l.edTextHint),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: Text(l.cancel)),
        FilledButton(onPressed: () => Navigator.pop(context, _text.text), child: Text(l.edPut)),
      ],
    );
  }
}

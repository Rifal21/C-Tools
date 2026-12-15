import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/engine.dart';
import '../../core/format.dart';
import '../../core/motion.dart';
import '../../core/store.dart';
import '../../core/theme.dart';
import '../../l10n/app_localizations.dart';
import '../../registry/tool.dart';
import '../../registry/tools.dart';
import '../../widgets/c_ring.dart';
import '../../widgets/common.dart';
import '../flow/flow_screen.dart';
import '../flow/result_view.dart';
import '../tools/panels.dart';
import 'qr_content.dart';

/// UTL-01. Scanning opens straight away; making a code is one tap across.
class QrScreen extends ConsumerStatefulWidget {
  const QrScreen({super.key, this.entry = 'home'});

  final String entry;

  @override
  ConsumerState<QrScreen> createState() => _QrScreenState();
}

class _QrScreenState extends ConsumerState<QrScreen> {
  bool _make = false;
  Tool get _tool => toolById('util.qr')!;

  @override
  void initState() {
    super.initState();
    ref.read(analyticsProvider).log('tool_view', {'tool_id': 'util.qr', 'entry': widget.entry});
  }

  @override
  Widget build(BuildContext context) {
    final l = L10n.of(context);
    final dark = Theme.of(context).brightness == Brightness.dark;
    return AnnotatedRegion(
      value: SystemUiOverlayStyle.dark.copyWith(
        statusBarColor: Colors.transparent,
        systemNavigationBarColor: Colors.transparent,
        systemNavigationBarIconBrightness: dark ? Brightness.light : Brightness.dark,
      ),
      child: Scaffold(
        body: Column(
          children: [
            FlowBar(tool: _tool, title: _tool.title(l)),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 4),
              child: Row(
                children: [
                  for (final (on, label) in [(false, l.qrScanTab), (true, l.qrMakeTab)]) ...[
                    Choice(label: label, selected: _make == on, color: _tool.color, onTap: () => setState(() => _make = on)),
                    const SizedBox(width: 8),
                  ],
                ],
              ),
            ),
            Expanded(
              child: _make ? _Maker(tool: _tool) : _Scanner(tool: _tool),
            ),
          ],
        ),
      ),
    );
  }
}

class _Scanner extends ConsumerStatefulWidget {
  const _Scanner({required this.tool});

  final Tool tool;

  @override
  ConsumerState<_Scanner> createState() => _ScannerState();
}

class _ScannerState extends ConsumerState<_Scanner> with WidgetsBindingObserver, SingleTickerProviderStateMixin {
  late final Engine _engine;
  late final AnimationController _sweep;
  StreamSubscription<Object?>? _codes;
  Map<Object?, Object?>? _camera;
  EngineError? _error;
  QrContent? _found;
  bool _opening = false;
  bool _torch = false;

  @override
  void initState() {
    super.initState();
    _engine = ref.read(engineProvider);
    _sweep = AnimationController(vsync: this, duration: const Duration(milliseconds: 1900));
    WidgetsBinding.instance.addObserver(this);
    _codes = _engine.events.where((e) => e['type'] == 'qr').listen((e) {
      if (_found == null) _show(e['text']! as String, e['format']! as String);
    });
    _start();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _codes?.cancel();
    _engine.qrStop();
    _sweep.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // The permission dialog also pauses the app; that is not a reason to stop.
    if (state == AppLifecycleState.paused && _camera != null) {
      _engine.qrStop();
      setState(() => _camera = null);
    } else if (state == AppLifecycleState.resumed && _camera == null && _found == null && _error == null) {
      _start();
    }
  }

  Future<void> _start() async {
    if (_opening) return;
    setState(() {
      _opening = true;
      _error = null;
      _found = null;
      _torch = false;
    });
    try {
      final camera = await _engine.qrStart();
      if (!mounted) return;
      setState(() => _camera = camera);
      if (!calm(context)) unawaited(_sweep.repeat(reverse: true));
    } on EngineError catch (e) {
      if (mounted) setState(() => _error = e);
    } finally {
      if (mounted) setState(() => _opening = false);
    }
  }

  void _show(String text, String format) {
    HapticFeedback.mediumImpact();
    _engine.qrStop();
    _sweep.stop();
    ref.read(analyticsProvider).log('process_success', {'tool_id': 'util.qr', 'mode': 'scan'});
    unawaited(ref.read(settingsProvider.notifier).used('util.qr'));
    setState(() {
      _camera = null;
      _found = QrContent.parse(text, format: format);
    });
  }

  Future<void> _fromPhoto() async {
    final l = L10n.of(context);
    try {
      final picked = await _engine.pickImages(multiple: false);
      if (picked.isEmpty || picked.single.error != null) return;
      final code = await _engine.qrImage(picked.single.path);
      if (!mounted) return;
      code == null ? toast(context, l.qrNone) : _show(code.text, code.format);
    } on EngineError catch (e) {
      if (mounted) toast(context, e.message(l));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = L10n.of(context);
    if (_found case final c?) return _Found(content: c, tool: widget.tool, onAgain: _start);
    final camera = _camera;
    return Padding(
      padding: EdgeInsets.fromLTRB(16, 10, 16, 16 + MediaQuery.paddingOf(context).bottom),
      child: Column(
        children: [
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(28),
              child: ColoredBox(
                color: Hue.ink,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    if (camera != null) ...[
                      _Texture(camera),
                      ExcludeSemantics(child: CustomPaint(painter: _AimPainter(_sweep, widget.tool.color))),
                      Align(
                        alignment: Alignment.topCenter,
                        child: Padding(
                          padding: const EdgeInsets.all(18),
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              color: Hue.ink.withValues(alpha: 0.78),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                              child: Text(
                                l.qrAim,
                                textAlign: TextAlign.center,
                                style: context.type.labelLarge!.copyWith(color: Colors.white),
                              ),
                            ),
                          ),
                        ),
                      ),
                      if (camera['torch'] == true)
                        Positioned(
                          right: 14,
                          bottom: 14,
                          child: RoundIcon(
                            icon: _torch ? Icons.flashlight_off_rounded : Icons.flashlight_on_rounded,
                            label: _torch ? l.qrTorchOff : l.qrTorchOn,
                            color: _torch ? Hue.sun : Colors.white,
                            iconColor: Hue.ink,
                            size: 54,
                            onTap: () {
                              setState(() => _torch = !_torch);
                              _engine.qrTorch(_torch);
                            },
                          ),
                        ),
                    ] else
                      Center(
                        child: SingleChildScrollView(
                          padding: const EdgeInsets.all(26),
                          child: _error == null
                              ? CRing(size: 72, color: Colors.white, track: Colors.white24)
                              : Column(
                                  children: [
                                    Text(
                                      _error!.message(l),
                                      textAlign: TextAlign.center,
                                      style: context.type.titleMedium!.copyWith(color: Colors.white),
                                    ),
                                    const SizedBox(height: 8),
                                    Text(
                                      l.qrAllowBody,
                                      textAlign: TextAlign.center,
                                      style: context.type.bodyMedium!.copyWith(color: const Color(0xFFD5DBF2)),
                                    ),
                                    const SizedBox(height: 20),
                                    BigButton(label: l.qrAllow, color: widget.tool.color, onTap: _start),
                                  ],
                                ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 14),
          BigButton(
            label: l.qrFromPhoto,
            icon: Icons.photo_library_rounded,
            color: context.tone.card,
            textColor: context.tone.text,
            onTap: _fromPhoto,
          ),
        ],
      ),
    );
  }
}

/// Fills the window with the camera picture, turned upright when Android leaves that to us.
class _Texture extends StatelessWidget {
  const _Texture(this.camera);

  final Map<Object?, Object?> camera;

  @override
  Widget build(BuildContext context) {
    var w = (camera['width']! as int).toDouble();
    var h = (camera['height']! as int).toDouble();
    if (camera['turned'] == true) (w, h) = (h, w);
    return FittedBox(
      fit: BoxFit.cover,
      clipBehavior: Clip.hardEdge,
      child: RotatedBox(
        quarterTurns: (camera['rotation']! as int) ~/ 90,
        child: SizedBox(
          width: w,
          height: h,
          child: Texture(textureId: camera['texture']! as int),
        ),
      ),
    );
  }
}

class _AimPainter extends CustomPainter {
  _AimPainter(this.sweep, this.color) : super(repaint: sweep);

  final Animation<double> sweep;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final side = math.min(size.width, size.height) * 0.66;
    final r = Rect.fromCenter(center: size.center(Offset.zero), width: side, height: side);
    final corner = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 7
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..color = Colors.white;
    final arm = side * 0.17;
    for (final (o, x, y) in [(r.topLeft, 1, 1), (r.topRight, -1, 1), (r.bottomLeft, 1, -1), (r.bottomRight, -1, -1)]) {
      canvas.drawPath(
        Path()
          ..moveTo(o.dx + x * arm, o.dy)
          ..lineTo(o.dx, o.dy)
          ..lineTo(o.dx, o.dy + y * arm),
        corner,
      );
    }
    final y = r.top + 14 + (side - 28) * Curves.easeInOut.transform(sweep.value);
    canvas.drawLine(
      Offset(r.left + 12, y),
      Offset(r.right - 12, y),
      Paint()
        ..strokeWidth = 5
        ..strokeCap = StrokeCap.round
        ..color = color,
    );
  }

  @override
  bool shouldRepaint(_AimPainter old) => old.color != color;
}

class _Found extends ConsumerWidget {
  const _Found({required this.content, required this.tool, required this.onAgain});

  final QrContent content;
  final Tool tool;
  final VoidCallback onAgain;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = L10n.of(context);
    final engine = ref.read(engineProvider);
    final (kind, icon) = switch (content.kind) {
      QrKind.url => (l.qrKindUrl, Icons.link_rounded),
      QrKind.wifi => (l.qrKindWifi, Icons.wifi_rounded),
      QrKind.whatsapp => (l.qrKindWhatsapp, Icons.chat_rounded),
      QrKind.phone => (l.qrKindPhone, Icons.call_rounded),
      QrKind.email => (l.qrKindEmail, Icons.mail_rounded),
      QrKind.contact => (l.qrKindContact, Icons.person_rounded),
      QrKind.qris => (l.qrKindQris, Icons.payments_rounded),
      QrKind.product => (l.qrKindProduct, Icons.inventory_2_rounded),
      QrKind.text => (l.qrKindText, Icons.notes_rounded),
    };
    Future<void> copy(String text) async {
      await Clipboard.setData(ClipboardData(text: text));
      if (context.mounted) toast(context, l.qrCopied);
    }

    return ListView(
      padding: EdgeInsets.fromLTRB(16, 12, 16, 24 + MediaQuery.paddingOf(context).bottom),
      children: [
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(color: context.tone.card, borderRadius: BorderRadius.circular(26)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(color: tool.color, borderRadius: BorderRadius.circular(13)),
                    child: Icon(icon, color: Hue.ink),
                  ),
                  const SizedBox(width: 12),
                  Expanded(child: Text(kind, style: context.type.titleMedium)),
                ],
              ),
              const SizedBox(height: 16),
              SelectableText(
                content.title ?? content.raw,
                style: (content.title ?? content.raw).length < 60 ? context.type.headlineMedium : context.type.bodyLarge,
              ),
              if (content.secret != null) ...[
                const SizedBox(height: 6),
                SelectableText('${l.qrWifiPassword}: ${content.secret}', style: context.type.bodyLarge),
              ] else if (content.kind == QrKind.wifi) ...[
                const SizedBox(height: 6),
                Text(l.qrWifiOpen, style: context.type.bodyLarge),
              ],
              if ((content.detail ?? '').isNotEmpty) ...[
                const SizedBox(height: 6),
                SelectableText(content.detail!, style: context.type.bodyMedium!.copyWith(color: context.tone.muted)),
              ],
            ],
          ),
        ),
        if (content.kind == QrKind.url || content.kind == QrKind.qris) ...[
          const SizedBox(height: 12),
          Notice(content.kind == QrKind.url ? l.qrLinkCare : l.qrQrisNote, icon: Icons.shield_outlined),
        ],
        const SizedBox(height: 16),
        if (content.link != null) ...[
          BigButton(
            label: switch (content.kind) {
              QrKind.url => l.qrOpenLink,
              QrKind.phone || QrKind.contact => l.qrCall,
              QrKind.whatsapp => l.qrChat,
              QrKind.email => l.qrMail,
              _ => l.qrOpenLink,
            },
            color: tool.color,
            onTap: () async {
              if (!await engine.openLink(content.link!) && context.mounted) toast(context, l.noApp);
            },
          ),
          const SizedBox(height: 10),
        ],
        Row(
          children: [
            Expanded(
              child: BigButton(
                label: content.secret != null ? l.qrCopyPassword : l.qrCopy,
                icon: Icons.copy_rounded,
                color: context.tone.card,
                textColor: context.tone.text,
                onTap: () => copy(content.secret ?? content.raw),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: BigButton(
                label: l.share,
                icon: Icons.share_rounded,
                color: context.tone.card,
                textColor: context.tone.text,
                onTap: () => engine.shareText(content.raw),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        BigButton(label: l.qrAgain, icon: Icons.qr_code_scanner_rounded, onTap: onAgain),
      ],
    );
  }
}

enum _Type { link, whatsapp, wifi, contact, text }

class _Maker extends ConsumerStatefulWidget {
  const _Maker({required this.tool});

  final Tool tool;

  @override
  ConsumerState<_Maker> createState() => _MakerState();
}

class _MakerState extends ConsumerState<_Maker> {
  _Type _type = _Type.link;
  final _fields = List.generate(3, (_) => TextEditingController());
  Color _color = Hue.ink;
  (int, Uint8List)? _matrix;
  String? _error;
  bool _busy = false;
  int _turn = 0;

  /// All dark enough to scan on white.
  static const _colors = [Hue.ink, Color(0xFF000000), Color(0xFF0B3FA8), Color(0xFF9C1411), Color(0xFF0B6B41)];

  @override
  void dispose() {
    for (final f in _fields) {
      f.dispose();
    }
    super.dispose();
  }

  String? get _content {
    final [a, b, c] = [for (final f in _fields) f.text];
    return switch (_type) {
      _Type.link => QrContent.makeLink(a),
      _Type.whatsapp => QrContent.makeWhatsapp(a, b),
      _Type.wifi => QrContent.makeWifi(a, b),
      _Type.contact => QrContent.makeContact(a, b, c),
      _Type.text => a.trim().isEmpty ? null : a,
    };
  }

  Future<void> _refresh() async {
    final turn = ++_turn;
    final text = _content;
    if (text == null) return _set(null, null);
    final l = L10n.of(context);
    try {
      final m = await ref.read(engineProvider).qrMatrix(text);
      // A slower answer for older text must not replace a newer one.
      if (mounted && turn == _turn) _set(m, null);
    } on EngineError catch (e) {
      if (mounted && turn == _turn) _set(null, e.message(l));
    }
  }

  void _set((int, Uint8List)? matrix, String? error) => setState(() {
    _matrix = matrix;
    _error = error;
  });

  Future<void> _save() async {
    final l = L10n.of(context);
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() => _busy = true);
    final private = ref.read(settingsProvider).keep == Keep.private;
    try {
      final done = await ref
          .read(engineProvider)
          .run(
            tool: widget.tool.id,
            inputs: const [],
            options: {
              'text': _content,
              'color': _color.toARGB32(),
              'name': defaultOutputName(inputs: const [], tool: 'QR', now: DateTime.now()),
            },
            notice: widget.tool.busy(l),
            l10n: l,
          );
      if (!mounted) return;
      if (!private) {
        await ref.read(settingsProvider.notifier).used(widget.tool.id);
        await ref.read(historyProvider.notifier).add(widget.tool.id, const [], done);
      }
      if (!mounted) return;
      await Navigator.push(
        context,
        MaterialPageRoute<void>(
          builder: (context) => Scaffold(
            body: ResultView(
              tool: widget.tool,
              outputs: done.outputs,
              dir: done.dir,
              inputSize: 0,
              private: private,
              celebrate: true,
              onDelete: () async {
                await ref.read(historyProvider.notifier).remove(done.id, done.dir);
                if (context.mounted) Navigator.pop(context);
              },
            ),
          ),
        ),
      );
      if (private) await ref.read(historyProvider.notifier).remove(done.id, done.dir);
    } on EngineError catch (e) {
      if (mounted) toast(context, e.message(l));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = L10n.of(context);
    final labels = switch (_type) {
      _Type.link => [(l.qrFieldLink, 'contoh.id', TextInputType.url)],
      _Type.whatsapp => [(l.qrFieldWa, l.qrFieldWaHint, TextInputType.phone), (l.qrFieldMessage, '', TextInputType.multiline)],
      _Type.wifi => [(l.qrWifiName, '', TextInputType.text), (l.qrWifiPassword, '', TextInputType.visiblePassword)],
      _Type.contact => [
        (l.qrFieldName, '', TextInputType.name),
        (l.qrFieldPhone, '', TextInputType.phone),
        (l.qrFieldEmail, '', TextInputType.emailAddress),
      ],
      _Type.text => [(l.qrFieldText, '', TextInputType.multiline)],
    };
    return ListView(
      padding: EdgeInsets.fromLTRB(16, 10, 16, 24 + MediaQuery.paddingOf(context).bottom),
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final (type, label) in [
              (_Type.link, l.qrKindUrl),
              (_Type.whatsapp, l.qrKindWhatsapp),
              (_Type.wifi, l.qrKindWifi),
              (_Type.contact, l.qrKindContact),
              (_Type.text, l.qrKindText),
            ])
              Choice(
                label: label,
                selected: _type == type,
                color: widget.tool.color,
                onTap: () {
                  for (final f in _fields) {
                    f.clear();
                  }
                  _type = type;
                  _refresh();
                },
              ),
          ],
        ),
        const SizedBox(height: 16),
        for (final (i, (label, hint, keyboard)) in labels.indexed)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: TextField(
              key: ValueKey('$_type$i'),
              controller: _fields[i],
              keyboardType: keyboard,
              minLines: 1,
              maxLines: keyboard == TextInputType.multiline ? 4 : 1,
              autocorrect: false,
              enableSuggestions: keyboard != TextInputType.visiblePassword,
              decoration: InputDecoration(labelText: label, hintText: hint.isEmpty ? null : hint),
              onChanged: (_) => _refresh(),
            ),
          ),
        const SizedBox(height: 6),
        Center(
          child: Container(
            width: 250,
            height: 250,
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(26)),
            child: _matrix == null
                ? Center(
                    child: Text(
                      _error ?? l.qrFill,
                      textAlign: TextAlign.center,
                      style: context.type.bodyMedium!.copyWith(color: Tone.light.muted),
                    ),
                  )
                : Semantics(
                    image: true,
                    label: l.toolQr,
                    child: CustomPaint(painter: _CodePainter(_matrix!, _color)),
                  ),
          ),
        ),
        OptionGroup(
          label: l.qrColor,
          child: Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final (c, name) in [
                (_colors[0], 'C-Tool'),
                (_colors[1], l.colorBlack),
                (_colors[2], l.colorBlue),
                (_colors[3], l.colorRed),
                (_colors[4], l.colorGreen),
              ])
                Swatch(
                  label: l.bgColor(name),
                  selected: _color == c,
                  onTap: () => setState(() => _color = c),
                  child: ColoredBox(color: c),
                ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        BigButton(label: l.qrSave, color: widget.tool.color, busy: _busy, onTap: _matrix == null ? null : _save),
      ],
    );
  }
}

class _CodePainter extends CustomPainter {
  _CodePainter(this.matrix, this.color);

  final (int, Uint8List) matrix;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final (n, data) = matrix;
    final cell = size.width / n;
    final paint = Paint()
      ..color = color
      ..isAntiAlias = false;
    for (var y = 0; y < n; y++) {
      for (var x = 0; x < n; x++) {
        // A hair of overlap hides the seams between neighbouring squares.
        if (data[y * n + x] == 1) canvas.drawRect(Rect.fromLTWH(x * cell, y * cell, cell + 0.4, cell + 0.4), paint);
      }
    }
  }

  @override
  bool shouldRepaint(_CodePainter old) => old.matrix != matrix || old.color != color;
}

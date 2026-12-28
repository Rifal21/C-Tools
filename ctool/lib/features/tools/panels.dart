import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/format.dart';
import '../../core/theme.dart';
import '../../l10n/app_localizations.dart';
import '../../registry/tool.dart';
import '../../widgets/common.dart';
import '../flow/flow_controller.dart';
import 'application_panel.dart';
import 'bg_editor.dart';
import 'card_panel.dart';
import 'collage_panel.dart';
import 'organize_panel.dart';
import 'page_picker.dart';
import 'passport_panel.dart';
import 'protect_panel.dart';
import 'resize_panel.dart';
import 'edit_panel.dart';
import 'sign_panel.dart';
import 'stamp_panel.dart';
import 'trim_panel.dart';

/// Tools whose setup needs the whole screen. The rest get [OptionsPanel] under the file list.
Widget? fullScreenPanel(FlowController flow) => switch (flow.tool.id) {
  'doc.organize_pdf' => OrganizePanel(flow: flow),
  'img.remove_bg' => BgEditor(flow: flow),
  'img.resize' => ResizePanel(flow: flow),
  'img.passport' => PassportPanel(flow: flow),
  'img.protect' => ProtectPanel(flow: flow),
  'doc.sign_pdf' => SignPanel(flow: flow),
  'doc.edit_pdf' => EditPanel(flow: flow),
  'job.application' => ApplicationPanel(flow: flow),
  'doc.stamp_pdf' => StampPanel(flow: flow),
  'img.card' => CardPanel(flow: flow),
  // One photo is not a collage yet; the plain list says what is missing.
  'img.collage' when flow.files.length >= 2 => CollagePanel(flow: flow),
  'med.trim_video' => TrimPanel(flow: flow),
  _ => null,
};

class OptionsPanel extends StatelessWidget {
  const OptionsPanel({super.key, required this.flow});

  final FlowController flow;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      switch (flow.tool.id) {
        'doc.compress_pdf' => _CompressPdf(flow),
        'img.compress' => _CompressImage(flow),
        'doc.split_pdf' => _Split(flow),
        'doc.merge_pdf' => _OutputName(flow),
        'med.compress_video' => _CompressVideo(flow),
        'doc.lock_pdf' => _Lock(flow),
        'med.video_to_audio' => Padding(padding: const EdgeInsets.only(top: 14), child: Notice(L10n.of(context).toolAudioNote)),
        _ => const SizedBox.shrink(),
      },
      for (final o in flow.tool.options)
        if (o.visible?.call(flow.options) ?? true) _ChoiceRow(flow: flow, option: o),
      if (flow.tool.id == 'doc.pdf_to_image') _PagesToExport(flow),
      if (flow.tool.id == 'img.convert' && const {'jpg', 'bmp', 'heic'}.contains(flow.options['format'])) _Flatten(flow),
    ],
  );
}

class _ChoiceRow extends StatelessWidget {
  const _ChoiceRow({required this.flow, required this.option});

  final FlowController flow;
  final ChoiceOption option;

  @override
  Widget build(BuildContext context) {
    final l = L10n.of(context);
    return OptionGroup(
      label: option.label(l),
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final (value, label) in option.values)
            Choice(
              label: label(l),
              selected: flow.options[option.key] == value,
              pro: option.key == 'dpi' && value == '300',
              color: flow.tool.color,
              onTap: () => flow.set(option.key, value),
            ),
        ],
      ),
    );
  }
}

class _OutputName extends StatefulWidget {
  const _OutputName(this.flow);

  final FlowController flow;

  @override
  State<_OutputName> createState() => _OutputNameState();
}

class _OutputNameState extends State<_OutputName> {
  late final _text = TextEditingController(text: widget.flow.customName);

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = L10n.of(context);
    final auto = defaultOutputName(inputs: const ['', ''], tool: widget.flow.tool.title(l), now: DateTime.now());
    return OptionGroup(
      label: l.optName,
      child: TextField(
        controller: _text,
        onChanged: (v) => widget.flow.customName = v,
        maxLength: 100,
        decoration: InputDecoration(hintText: auto, suffixText: '.pdf', counterText: ''),
      ),
    );
  }
}

/// "At most ___", with the limits people usually meet one tap away.
class TargetField extends StatefulWidget {
  const TargetField({super.key, required this.flow, required this.presets, this.mega = false});

  final FlowController flow;
  final List<int> presets;

  /// Counts in MB instead of KB.
  final bool mega;

  @override
  State<TargetField> createState() => _TargetFieldState();
}

class _TargetFieldState extends State<TargetField> {
  String get _key => widget.mega ? 'target_mb' : 'target_kb';
  late final _text = TextEditingController(text: _format(widget.flow.options[_key] as double?));

  static String _format(double? v) => v == null ? '' : (v == v.roundToDouble() ? '${v.round()}' : '$v');

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = L10n.of(context);
    final locale = Localizations.localeOf(context).languageCode;
    final flow = widget.flow;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextField(
          controller: _text,
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(6)],
          style: context.type.headlineMedium,
          decoration: InputDecoration(
            labelText: l.targetMax,
            suffixText: widget.mega ? 'MB' : 'KB',
            suffixStyle: context.type.titleLarge,
            errorText: (flow.options[_key] as double? ?? 0) > 0 ? null : l.targetInvalid,
          ),
          onChanged: (v) => flow.set(_key, double.tryParse(v)),
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final kb in widget.presets)
              Choice(
                label: widget.mega ? '$kb MB' : formatBytes(kb * 1024, locale),
                selected: flow.options[_key] == kb.toDouble(),
                color: flow.tool.color,
                onTap: () {
                  _text.text = '$kb';
                  flow.set(_key, kb.toDouble());
                },
              ),
          ],
        ),
      ],
    );
  }
}

class _CompressPdf extends StatelessWidget {
  const _CompressPdf(this.flow);

  final FlowController flow;

  @override
  Widget build(BuildContext context) {
    final l = L10n.of(context);
    final mode = flow.options['mode'];
    final raster = flow.options['rasterize'] == true;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 12),
        for (final (value, label, hint) in [
          ('target', l.modeTarget, l.modeTargetHint),
          ('light', l.modeLight, l.modeLightHint),
          ('medium', l.modeMedium, l.modeMediumHint),
          ('strong', l.modeStrong, l.modeStrongHint),
        ]) ...[
          Choice(label: label, hint: hint, selected: mode == value, color: flow.tool.color, onTap: () => flow.set('mode', value)),
          AnimatedSize(
            duration: const Duration(milliseconds: 240),
            curve: Curves.easeOutCubic,
            alignment: Alignment.topCenter,
            child: value == 'target' && mode == 'target'
                ? Padding(
                    padding: const EdgeInsets.only(top: 14, bottom: 8),
                    child: TargetField(flow: flow, presets: const [100, 200, 300, 500, 1024, 2048]),
                  )
                : const SizedBox(width: double.infinity),
          ),
          const SizedBox(height: 8),
        ],
        const SizedBox(height: 6),
        Material(
          color: context.tone.card,
          borderRadius: BorderRadius.circular(16),
          clipBehavior: Clip.antiAlias,
          child: SwitchListTile(
            value: raster,
            onChanged: (v) => flow.set('rasterize', v),
            contentPadding: const EdgeInsets.fromLTRB(16, 6, 12, 6),
            title: Text(l.rasterize, style: context.type.titleSmall),
            subtitle: Text(l.rasterizeHint, style: context.type.bodySmall),
          ),
        ),
      ],
    );
  }
}

class _Lock extends StatefulWidget {
  const _Lock(this.flow);

  final FlowController flow;

  @override
  State<_Lock> createState() => _LockState();
}

class _LockState extends State<_Lock> {
  final _fields = [TextEditingController(), TextEditingController()];
  bool _hidden = true;

  @override
  void initState() {
    super.initState();
    _fields[0].text = widget.flow.options['password']! as String;
    _fields[1].text = widget.flow.options['password2']! as String;
  }

  @override
  void dispose() {
    for (final f in _fields) {
      f.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = L10n.of(context);
    final flow = widget.flow;
    final lock = flow.options['mode'] == 'lock';
    final opened = flow.files.firstOrNull?.path.endsWith('/unlocked.pdf') ?? false;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 14),
        // Taking a password off only makes sense for a file that had one.
        if (opened) ...[
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final (m, label) in [('unlock', l.lkModeUnlock), ('lock', l.lkModeLock)])
                Choice(
                  label: label,
                  selected: flow.options['mode'] == m,
                  color: flow.tool.color,
                  onTap: () => flow.set('mode', m),
                ),
            ],
          ),
          const SizedBox(height: 14),
        ],
        if (lock) ...[
          for (final (i, label) in [(0, l.lkNew), (1, l.lkAgain)]) ...[
            TextField(
              controller: _fields[i],
              obscureText: _hidden,
              enableSuggestions: false,
              autocorrect: false,
              keyboardType: TextInputType.visiblePassword,
              maxLength: 60,
              onChanged: (v) => flow.set(i == 0 ? 'password' : 'password2', v),
              decoration: InputDecoration(
                labelText: label,
                counterText: '',
                suffixIcon: i == 1
                    ? null
                    : IconButton(
                        tooltip: l.preview,
                        icon: Icon(_hidden ? Icons.visibility_rounded : Icons.visibility_off_rounded),
                        onPressed: () => setState(() => _hidden = !_hidden),
                      ),
              ),
            ),
            const SizedBox(height: 10),
          ],
          Notice(l.lkWarn, icon: Icons.warning_amber_rounded),
        ] else
          Notice(l.lkUnlockNote),
      ],
    );
  }
}

class _CompressVideo extends StatelessWidget {
  const _CompressVideo(this.flow);

  final FlowController flow;

  @override
  Widget build(BuildContext context) {
    final l = L10n.of(context);
    final mode = flow.options['mode'];
    final file = flow.files.firstOrNull;
    final short = file?.width == null ? 0 : math.min(file!.width!, file.height!);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 12),
        for (final (value, label, hint) in [
          ('target', l.modeTarget, l.videoTargetHint),
          // Offering a size above the original would promise sharpness that is not there.
          if (short > 720) ('1080', l.video1080, l.video1080Hint),
          if (short > 480) ('720', l.video720, l.video720Hint),
          ('480', l.video480, l.video480Hint),
        ]) ...[
          Choice(
            label: label,
            hint: hint,
            pro: value == '1080',
            selected: mode == value,
            color: flow.tool.color,
            onTap: () => flow.set('mode', value),
          ),
          if (value == 'target')
            AnimatedSize(
              duration: const Duration(milliseconds: 240),
              curve: Curves.easeOutCubic,
              alignment: Alignment.topCenter,
              child: mode == 'target'
                  ? Padding(
                      padding: const EdgeInsets.only(top: 14, bottom: 8),
                      child: TargetField(flow: flow, mega: true, presets: const [8, 16, 25, 50, 100]),
                    )
                  : const SizedBox(width: double.infinity),
            ),
          const SizedBox(height: 8),
        ],
      ],
    );
  }
}

class _CompressImage extends StatelessWidget {
  const _CompressImage(this.flow);

  final FlowController flow;

  @override
  Widget build(BuildContext context) {
    final l = L10n.of(context);
    final target = flow.options['mode'] == 'target';
    final quality = flow.options['quality']! as int;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 14),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            Choice(label: l.modeTarget, selected: target, color: flow.tool.color, onTap: () => flow.set('mode', 'target')),
            Choice(label: l.modeQuality, selected: !target, color: flow.tool.color, onTap: () => flow.set('mode', 'quality')),
          ],
        ),
        const SizedBox(height: 18),
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 200),
          child: target
              ? TargetField(flow: flow, presets: const [50, 100, 200, 300, 500, 1024])
              : Column(
                  key: const ValueKey('quality'),
                  children: [
                    Row(
                      children: [
                        Expanded(child: Text(l.optQuality, style: context.type.titleSmall)),
                        Text('$quality%', style: context.type.headlineMedium),
                      ],
                    ),
                    Slider(
                      value: quality.toDouble(),
                      min: 10,
                      max: 95,
                      divisions: 17,
                      label: '$quality%',
                      semanticFormatterCallback: (v) => '${l.optQuality} ${v.round()}%',
                      onChanged: (v) => flow.set('quality', v.round()),
                    ),
                  ],
                ),
        ),
      ],
    );
  }
}

class _Split extends StatefulWidget {
  const _Split(this.flow);

  final FlowController flow;

  @override
  State<_Split> createState() => _SplitState();
}

class _SplitState extends State<_Split> {
  late final _text = TextEditingController(text: widget.flow.options['ranges_text']! as String);

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = L10n.of(context);
    final flow = widget.flow;
    final mode = flow.options['mode'];
    final count = flow.files.firstOrNull?.pages ?? 0;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 12),
        for (final (value, label, hint) in [
          ('ranges', l.splitRanges, l.rangesHelp),
          ('pick', l.splitPick, l.splitPickHint),
          ('each', l.splitEach, l.splitEachHint(count)),
        ]) ...[
          Choice(label: label, hint: hint, selected: mode == value, color: flow.tool.color, onTap: () => flow.set('mode', value)),
          AnimatedSize(
            duration: const Duration(milliseconds: 240),
            curve: Curves.easeOutCubic,
            alignment: Alignment.topCenter,
            child: value != mode || value == 'each'
                ? const SizedBox(width: double.infinity)
                : Padding(
                    padding: const EdgeInsets.only(top: 14, bottom: 8),
                    child: value == 'ranges'
                        ? TextField(
                            controller: _text,
                            keyboardType: TextInputType.datetime,
                            inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[\d,;\- ]'))],
                            style: context.type.titleLarge,
                            decoration: InputDecoration(labelText: l.rangesLabel, hintText: '1-3, 5'),
                            onChanged: (v) => flow.set('ranges_text', v),
                          )
                        : PagePickButton(flow: flow),
                  ),
          ),
          const SizedBox(height: 8),
        ],
      ],
    );
  }
}

class _PagesToExport extends StatelessWidget {
  const _PagesToExport(this.flow);

  final FlowController flow;

  @override
  Widget build(BuildContext context) {
    final l = L10n.of(context);
    final some = flow.options['pages_mode'] == 'some';
    return OptionGroup(
      label: l.optPages,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              Choice(label: l.optAllPages, selected: !some, color: flow.tool.color, onTap: () => flow.set('pages_mode', 'all')),
              Choice(label: l.optSomePages, selected: some, color: flow.tool.color, onTap: () => flow.set('pages_mode', 'some')),
            ],
          ),
          if (some)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: PagePickButton(flow: flow),
            ),
        ],
      ),
    );
  }
}

/// Plain colours with names, so a choice is never announced as "button".
List<(Color, String)> namedColors(L10n l) => [
  (Colors.white, l.colorWhite),
  (Colors.black, l.colorBlack),
  (const Color(0xFFDB1514), l.colorRed),
  (const Color(0xFF0B5ED7), l.colorBlue),
  (const Color(0xFFFFC52E), l.colorYellow),
  (const Color(0xFF2FB872), l.colorGreen),
  (const Color(0xFFFF94CB), l.colorPink),
  (const Color(0xFFD9DCE6), l.colorGrey),
];

class Swatch extends StatelessWidget {
  const Swatch({super.key, required this.label, required this.selected, required this.onTap, required this.child});

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final Widget child;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    selected: selected,
    label: label,
    excludeSemantics: true,
    onTap: onTap,
    child: Tooltip(
      message: label,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          width: 56,
          height: 56,
          padding: EdgeInsets.all(selected ? 5 : 2),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: selected ? context.tone.text : context.tone.line, width: selected ? 3 : 1.5),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(selected ? 10 : 14),
            child: SizedBox.expand(child: child),
          ),
        ),
      ),
    ),
  );
}

class _Flatten extends StatelessWidget {
  const _Flatten(this.flow);

  final FlowController flow;

  @override
  Widget build(BuildContext context) {
    final l = L10n.of(context);
    return OptionGroup(
      label: l.optBackground,
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final (color, name) in namedColors(l))
            Swatch(
              label: l.bgColor(name),
              selected: flow.options['background'] == color.toARGB32(),
              onTap: () => flow.set('background', color.toARGB32()),
              child: ColoredBox(color: color),
            ),
        ],
      ),
    );
  }
}

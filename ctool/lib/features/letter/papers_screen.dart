import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart' show DateFormat;

import '../../core/engine.dart';
import '../../core/format.dart';
import '../../core/motion.dart';
import '../../core/store.dart';
import '../../core/theme.dart';
import '../../l10n/app_localizations.dart';
import '../../registry/tool.dart';
import '../../registry/tools.dart';
import '../../widgets/common.dart';
import '../flow/flow_screen.dart';
import '../flow/standalone.dart';
import 'letter_screen.dart' show FormInput;
import 'papers.dart';

/// Leave letters, statements, powers of attorney, resignations and cover pages, from one remembered form.
class PapersScreen extends ConsumerStatefulWidget {
  const PapersScreen({super.key, this.entry = 'home'});

  final String entry;

  @override
  ConsumerState<PapersScreen> createState() => _PapersScreenState();
}

class _PapersScreenState extends ConsumerState<PapersScreen> {
  late final Papers _p;
  String _kind = 'leave';
  final _body = TextEditingController();
  String? _editedKind;
  bool _busy = false;
  String? _signature;
  List<String> _signatures = const [];
  int _linesVersion = 0;
  Timer? _save;

  Tool get _tool => toolById('doc.letters')!;

  static Map<String, Object?>? _json(String? raw) {
    if (raw == null || raw.isEmpty) return null;
    try {
      return jsonDecode(raw) as Map<String, Object?>;
    } on FormatException catch (_) {
      return null;
    }
  }

  @override
  void initState() {
    super.initState();
    final values = ref.read(settingsProvider).values;
    _p = Papers(_json(values['papers_form']))..borrow(_json(values['letter_profile']));
    if (Papers.kinds.contains(_p['kind'])) _kind = _p['kind'];
    // Leave starts today unless picked again; yesterday's choice would only mislead.
    final start = _p.date('lv_start');
    final today = DateUtils.dateOnly(DateTime.now());
    if (start != null && start.isBefore(today)) _p['lv_start'] = '';
    // A logo picked long ago may have been cleared from the phone since.
    if (_p['cv_logo'].isNotEmpty && !File(_p['cv_logo']).existsSync()) _p['cv_logo'] = '';
    ref.read(analyticsProvider).log('tool_view', {'tool_id': _tool.id, 'entry': widget.entry});
    _loadSignatures();
  }

  Future<void> _loadSignatures() async {
    final s = await ref.read(engineProvider).signatures();
    if (mounted) setState(() => _signatures = s.files);
  }

  late final SettingsNotifier _settings = ref.read(settingsProvider.notifier);
  void _store() => _settings.set({'papers_form': jsonEncode(_p.toJson())});

  @override
  void dispose() {
    if (_save?.isActive ?? false) {
      _save!.cancel();
      _store();
    }
    _body.dispose();
    super.dispose();
  }

  void _changed([VoidCallback? edit]) {
    setState(() => edit?.call());
    _save?.cancel();
    _save = Timer(const Duration(milliseconds: 700), _store);
  }


  String _label(L10n l, String key) => switch (key) {
    'name' => l.ltName,
    'lv_child' => l.srLvChildName,
    'lv_place' => l.srLvPlace,
    'lv_other' => l.srLvOtherHint,
    'st_lines' => l.srStLines,
    'px_name' => '${l.srPxWho}: ${l.ltName.toLowerCase()}',
    'px_for' => l.srPxFor,
    'rs_company' => l.srRsCompany,
    'rs_position' => l.srRsPosition,
    'cv_title' => l.srCvTitle,
    'cv_by' => l.srCvBy,
    _ => key,
  };

  Future<void> _make() async {
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() => _busy = true);
    _p['kind'] = _kind;
    _store();
    final options = _p.options(
      _kind,
      today: DateTime.now(),
      text: _editedKind == _kind ? _body.text : null,
      signature: _signature,
      logo: _p['cv_logo'],
    );
    options['name'] = cleanName(options['name']! as String);
    await runStandalone(context, ref, tool: _tool, job: 'doc.letters', options: options);
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final l = L10n.of(context);
    final dark = Theme.of(context).brightness == Brightness.dark;
    final missing = _p.missing(_kind);
    final english = Localizations.localeOf(context).languageCode == 'en';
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
            Expanded(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 640),
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(16, 14, 16, 26),
                    keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                    children: [
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          for (final (k, label) in [
                            ('leave', l.srLeave),
                            ('statement', l.srStatement),
                            ('proxy', l.srProxy),
                            ('resign', l.srResign),
                            ('cover', l.srCover),
                          ])
                            Choice(
                              label: label,
                              selected: _kind == k,
                              color: _tool.color,
                              onTap: () => _changed(() => _kind = k),
                            ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Text(switch (_kind) {
                        'leave' => l.srLeaveHint,
                        'statement' => l.srStatementHint,
                        'proxy' => l.srProxyHint,
                        'resign' => l.srResignHint,
                        _ => l.srCoverHint,
                      }, style: context.type.bodyMedium),
                      if (english) ...[const SizedBox(height: 4), Text(l.srIndonesian, style: context.type.bodySmall)],
                      const SizedBox(height: 6),
                      ...switch (_kind) {
                        'leave' => _leave(l),
                        'statement' => _statement(l),
                        'proxy' => _proxy(l),
                        'resign' => _resign(l),
                        _ => _cover(l),
                      },
                      if (_kind != 'cover') _sign(l),
                      const SizedBox(height: 20),
                      Text(l.ltSaved, style: context.type.bodySmall),
                    ],
                  ),
                ),
              ),
            ),
            Container(
              color: context.tone.card,
              padding: EdgeInsets.fromLTRB(16, 12, 16, 12 + MediaQuery.paddingOf(context).bottom),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (missing.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Text(
                        l.ltNeed(missing.map((k) => _label(l, k)).join(', ')),
                        textAlign: TextAlign.center,
                        style: context.type.labelMedium,
                      ),
                    ),
                  BigButton(label: l.srMake, color: _tool.color, busy: _busy, onTap: missing.isEmpty ? _make : null),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _field(String key, String label, {TextInputType? type, String? hint, int lines = 1, Key? id}) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: FormInput(
      key: id ?? ValueKey(key),
      value: _p.f[key] ?? '',
      label: label,
      hint: hint,
      type: type,
      lines: lines,
      onChanged: (v) => _changed(() => _p[key] = v),
    ),
  );

  Widget _choices(String key, String initial, List<(String, String)> values) => Wrap(
    spacing: 8,
    runSpacing: 8,
    children: [
      for (final (v, label) in values)
        Choice(
          label: label,
          selected: (_p[key].isEmpty ? initial : _p[key]) == v,
          color: _tool.color,
          onTap: () => _changed(() => _p[key] = v),
        ),
    ],
  );

  /// Who signs: name and, depending on the paper, the details that identify them.
  Widget _self(L10n l, {bool nik = false, bool birth = false, bool address = false, bool phone = false}) => OptionGroup(
    label: l.ltSelf,
    child: Column(
      children: [
        _field('name', l.ltName, type: TextInputType.name),
        if (nik) _field('nik', l.srNik, type: TextInputType.number),
        if (birth) _field('birth', l.ltBirth, hint: 'Bandung, 17 Agustus 2002'),
        if (address) _field('address', l.ltAddress, type: TextInputType.streetAddress, lines: 2),
        if (phone) _field('phone', l.ltPhone, type: TextInputType.phone),
        _field('city', l.ltCity),
      ],
    ),
  );

  Widget _date(L10n l, String key, String label, {DateTime? fallback}) {
    final value = _p.date(key) ?? fallback;
    final locale = Localizations.localeOf(context).languageCode;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: BigButton(
        label: '$label: ${value == null ? l.srPickDate : DateFormat.yMMMMd(locale).format(value)}',
        icon: Icons.event_rounded,
        color: context.tone.card,
        textColor: context.tone.text,
        onTap: () async {
          final now = DateTime.now();
          final picked = await showDatePicker(
            context: context,
            initialDate: value ?? now,
            firstDate: DateTime(now.year - 1),
            lastDate: DateTime(now.year + 2),
          );
          if (picked != null) _changed(() => _p[key] = DateFormat('yyyy-MM-dd').format(picked));
        },
      ),
    );
  }

  List<Widget> _leave(L10n l) => [
    OptionGroup(label: l.srLvWho, child: _choices('lv_who', 'self', [('self', l.srLvSelf), ('child', l.srLvChild)])),
    if (_p.forChild)
      OptionGroup(
        label: l.srLvChild,
        child: Column(
          children: [
            _field('lv_child', l.srLvChildName, type: TextInputType.name),
            _field('lv_class', l.srLvClass),
          ],
        ),
      ),
    _self(l),
    OptionGroup(
      label: l.srLvTo,
      child: Column(
        children: [
          _field('lv_to', l.srLvTo, hint: l.srLvToHint),
          _field('lv_place', l.srLvPlace),
          if (!_p.forChild) _field('lv_class', l.srLvClass),
        ],
      ),
    ),
    OptionGroup(
      label: l.srLvReason,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _choices('lv_reason', 'sick', [('sick', l.srLvSick), ('family', l.srLvFamily), ('other', l.srLvOther)]),
          if (_p['lv_reason'] == 'other') ...[const SizedBox(height: 10), _field('lv_other', l.srLvOtherHint, lines: 2)],
        ],
      ),
    ),
    OptionGroup(
      label: l.srLvDays,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // The start defaults to today and is not remembered, since leave is rarely planned twice alike.
          _date(l, 'lv_start', l.srLvStart, fallback: DateTime.now()),
          _choices('lv_days', '1', [
            for (final d in [1, 2, 3, 5, 7]) ('$d', l.srDays(d)),
          ]),
        ],
      ),
    ),
    _text(l),
  ];

  List<Widget> _statement(L10n l) => [
    _self(l, nik: true, birth: true, address: true, phone: true),
    OptionGroup(
      label: l.srStLines,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _field('st_lines', l.srStLines, hint: l.srStLinesHint, lines: 5, id: ValueKey('st_lines$_linesVersion')),
          Text(l.srStQuick, style: context.type.labelMedium),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final s in Papers.statements)
                Choice(
                  label: s.replaceFirst('Saya ', '').replaceFirst(RegExp(r'[.]$'), ''),
                  selected: _p.statementLines.contains(s),
                  color: _tool.color,
                  onTap: () => _changed(() {
                    final lines = _p.statementLines;
                    lines.contains(s) ? lines.remove(s) : lines.add(s);
                    _p['st_lines'] = lines.join('\n');
                    _linesVersion++;
                  }),
                ),
            ],
          ),
        ],
      ),
    ),
    _stamp(l),
  ];

  List<Widget> _proxy(L10n l) => [
    _self(l, nik: true, address: true),
    OptionGroup(
      label: l.srPxWho,
      child: Column(
        children: [
          _field('px_name', l.ltName, type: TextInputType.name),
          _field('px_nik', l.srNik, type: TextInputType.number),
          _field('px_address', l.ltAddress, type: TextInputType.streetAddress, lines: 2),
        ],
      ),
    ),
    OptionGroup(
      label: l.srPxFor,
      child: _field('px_for', l.srPxFor, hint: l.srPxForHint, lines: 3),
    ),
    _stamp(l),
  ];

  List<Widget> _resign(L10n l) => [
    _self(l),
    OptionGroup(
      label: l.srResign,
      child: Column(
        children: [
          _field('rs_company', l.srRsCompany),
          _field('rs_city', l.srRsCity),
          _field('rs_position', l.srRsPosition),
          _date(l, 'rs_last', l.srRsLast),
          _field('rs_reason', l.srRsReason, lines: 2),
        ],
      ),
    ),
    _text(l),
  ];

  List<Widget> _cover(L10n l) => [
    OptionGroup(
      label: l.srCvKind,
      child: _choices('cv_kind', 'makalah', [
        ('makalah', l.srMakalah),
        ('laporan', l.srLaporan),
        ('proposal', l.srProposal),
        ('skripsi', l.srSkripsi),
        ('tugas', l.srTugas),
      ]),
    ),
    OptionGroup(
      label: l.srCvContent,
      child: Column(
        children: [
          _field('cv_title', l.srCvTitle, lines: 2),
          _field('cv_course', l.srCvCourse),
          _field('cv_lecturer', l.srCvLecturer, type: TextInputType.name),
          _field('cv_note', l.srCvNote, lines: 2),
          _field('cv_by', l.srCvBy, hint: l.srCvByHint, lines: 4),
        ],
      ),
    ),
    OptionGroup(
      label: l.srCvCampus,
      child: Column(
        children: [
          _field('cv_prodi', l.srCvProdi),
          _field('cv_faculty', l.srCvFaculty),
          _field('cv_school', l.srCvSchool),
          _field('cv_city', l.srCvCity),
          _field('cv_year', l.srCvYear, type: TextInputType.number, hint: '${DateTime.now().year}'),
        ],
      ),
    ),
    OptionGroup(
      label: l.srCvLogo,
      child: Row(
        children: [
          if (_p['cv_logo'].isNotEmpty) ...[
            Container(
              width: 64,
              height: 64,
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14)),
              child: Image.file(File(_p['cv_logo']), fit: BoxFit.contain),
            ),
            const SizedBox(width: 12),
          ],
          Expanded(
            child: BigButton(
              label: _p['cv_logo'].isEmpty ? l.srCvLogoAdd : l.srCvLogoRemove,
              icon: _p['cv_logo'].isEmpty ? Icons.add_photo_alternate_rounded : Icons.close_rounded,
              color: context.tone.card,
              textColor: context.tone.text,
              onTap: () async {
                if (_p['cv_logo'].isNotEmpty) return _changed(() => _p['cv_logo'] = '');
                try {
                  final picked = await ref.read(engineProvider).pickImages(multiple: false);
                  if (mounted && picked.isNotEmpty && picked.single.error == null) {
                    _changed(() => _p['cv_logo'] = picked.single.path);
                  }
                } on EngineError catch (e) {
                  if (mounted) toast(context, e.message(l));
                }
              },
            ),
          ),
        ],
      ),
    ),
  ];

  Widget _stamp(L10n l) => OptionGroup(
    label: l.srStamp,
    child: SwitchListTile(
      contentPadding: EdgeInsets.zero,
      value: _p.stamp,
      activeThumbColor: _tool.color,
      title: Text(l.srStamp),
      subtitle: Text(l.srStampHint),
      onChanged: (on) => _changed(() => _p['stamp'] = on ? 'on' : 'off'),
    ),
  );

  /// The letter's own words, written for them and theirs to change.
  Widget _text(L10n l) => OptionGroup(
    label: l.ltText,
    child: _editedKind != _kind
        ? BigButton(
            label: l.ltText,
            icon: Icons.edit_rounded,
            color: context.tone.card,
            textColor: context.tone.text,
            onTap: () => setState(() {
              _body.text = _p.body(_kind, DateTime.now());
              _editedKind = _kind;
            }),
          )
        : Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextField(
                controller: _body,
                minLines: 6,
                maxLines: 18,
                decoration: InputDecoration(labelText: l.ltBody),
              ),
              TextButton.icon(
                onPressed: () => setState(() => _body.text = _p.body(_kind, DateTime.now())),
                icon: const Icon(Icons.refresh_rounded),
                label: Text(l.ltRewrite),
              ),
            ],
          ),
  );

  Widget _sign(L10n l) => OptionGroup(
    label: l.ltSign,
    child: _signatures.isEmpty
        ? Text(l.ltSignHint, style: context.type.bodySmall)
        : Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              Choice(
                label: l.ltSignNone,
                selected: _signature == null,
                color: _tool.color,
                onTap: () => setState(() => _signature = null),
              ),
              for (final (i, s) in _signatures.indexed)
                Squish(
                  color: Colors.white,
                  radius: 14,
                  selected: _signature == s,
                  label: l.sgAdd(i + 1),
                  border: BorderSide(color: _signature == s ? _tool.color : context.tone.line, width: _signature == s ? 4 : 1.5),
                  onTap: () => setState(() => _signature = s),
                  child: Padding(
                    padding: const EdgeInsets.all(8),
                    child: SizedBox(width: 96, height: 40, child: Image.file(File(s), fit: BoxFit.contain)),
                  ),
                ),
            ],
          ),
  );
}
